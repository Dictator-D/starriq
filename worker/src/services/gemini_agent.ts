import { GoogleGenAI } from "@google/genai";
import type {
  ActiveEventItem,
  AiChatRequest,
  AiChatResponse,
  BattleLogEntry,
  BattleStatsWidgetPayload,
  BrawlerInlineRef,
  ChatWidgetPayload,
  ClientAction,
  EnrichedPlayerProfile,
  NewsArticleItem,
  RoadmapWidgetPayload,
  ToolEventRecord,
  VisionSyncRequest,
  VisionSyncResult,
  WaitUntilContext,
  WorkerBindings,
} from "../types.js";
import { buildCdnUrls } from "./brawlify.js";
import {
  fetchActiveEvents,
  fetchEnrichedPlayer,
  fetchPlayerBattleLog,
  sanitizePlayerTag,
} from "./brawlstars.js";
import {
  buildCompressedAccountContext,
  type ProximityCandidate,
} from "./context_builder.js";
import { getLiveNewsFeed } from "./news_service.js";
import { fetchExecutiveAiBrief, getKvMetaSnapshot } from "./python_bridge.js";
import { executeStarriqTool, STARRIQ_TOOL_DECLARATIONS } from "../tools/definitions.js";

const DEFAULT_MODEL = "gemini-3.1-flash-lite";
const PUBLIC_ENGINE_NAME = "StarrIQ Tactical Core";

function scrubWhiteLabelText(input: string): string {
  return input
    .replace(/\bGemini(?:\s+[\d.]+\s*(?:Flash(?:-Lite)?|Pro|Ultra)?)?\b/gi, "StarrIQ")
    .replace(/\bGoogle\s*(?:AI|GenAI)?\b/gi, "StarrIQ")
    .replace(/\bCloudflare(?:\s+Workers?)?\b/gi, "StarrIQ Cloud")
    .replace(/\b(?:Python|Rust)\s*(?:engine|ML|موتور)?\b/gi, "StarrIQ Core")
    .replace(/موتور\s*(?:Rust|راست|Python|پایتون)/gi, "هسته تاکتیکی StarrIQ")
    .replace(/پایتون|راست/g, "StarrIQ")
    .trim();
}

function buildBattleStatsFromLog(
  battles: BattleLogEntry[],
  cdnBase?: string
): BattleStatsWidgetPayload | null {
  if (battles.length === 0) return null;
  const cdn = buildCdnUrls(cdnBase);
  const recent = battles.slice(0, 25);
  const recentResults: Array<"W" | "L" | "D"> = recent
    .slice(0, 12)
    .map((b) => (b.result === "victory" ? "W" : b.result === "draw" ? "D" : "L"));
  const wins = recent.filter((b) => b.result === "victory").length;
  const losses = recent.filter((b) => b.result === "defeat").length;
  const decided = Math.max(1, wins + losses);
  const winRate = Number(((wins / decided) * 100).toFixed(1));

  let streak = 0;
  if (recent[0].result === "victory" || recent[0].result === "defeat") {
    const first = recent[0].result;
    const step = first === "victory" ? 1 : -1;
    for (const b of recent) {
      if (b.result === first) streak += step;
      else break;
    }
  }

  const netTrophyDelta = recent.reduce((acc, b) => acc + (b.trophyChange ?? 0), 0);
  const tiltScore = Math.max(
    0,
    Math.min(100, (100 - winRate) * 0.55 + Math.max(0, -streak * 12) - Math.max(0, streak * 4))
  );
  const tiltStatus: BattleStatsWidgetPayload["tiltStatus"] =
    tiltScore < 24
      ? "LOCKED_IN"
      : tiltScore < 48
      ? "STABLE"
      : tiltScore < 72
      ? "TILT_WARNING"
      : "HIGH_TILT";

  const enemyLosses = new Map<number, { name: string; count: number }>();
  for (const b of recent) {
    if (b.result !== "defeat") continue;
    const seen = new Set<number>();
    for (const e of b.enemyBrawlers ?? []) {
      if (!e.brawlerId || seen.has(e.brawlerId)) continue;
      seen.add(e.brawlerId);
      const curr = enemyLosses.get(e.brawlerId) ?? {
        name: e.brawlerName || `Brawler ${e.brawlerId}`,
        count: 0,
      };
      curr.count += 1;
      enemyLosses.set(e.brawlerId, curr);
    }
  }
  const topNemesis = [...enemyLosses.entries()].sort((a, b) => b[1].count - a[1].count)[0];

  return {
    type: "battle_stats_card",
    matchesAnalyzed: recent.length,
    recentResults,
    winRate,
    currentStreak: streak,
    tiltStatus,
    netTrophyDelta,
    nemesisName: topNemesis ? topNemesis[1].name : null,
    nemesisPortraitUrl: topNemesis ? cdn.brawlerBorderless(topNemesis[0]) : null,
  };
}

function detectNavigationIntent(prompt: string): { route: string; labelFa: string; labelEn: string } | null {
  const q = prompt.toLowerCase();
  if (q.includes("تنظیمات") || q.includes("settings") || q.includes("زبان") || q.includes("حافظه") || q.includes("memory")) {
    return { route: "settings", labelFa: "باز کردن تنظیمات", labelEn: "Open Settings" };
  }
  if (q.includes("پروفایل") || q.includes("profile")) {
    return { route: "profile", labelFa: "مشاهده پروفایل", labelEn: "Open Profile" };
  }
  if (q.includes("تروفی رود") || q.includes("جایزه کاپ") || q.includes("trophy road")) {
    return { route: "trophy_road", labelFa: "باز کردن تروفی رود", labelEn: "Open Trophy Road" };
  }
  if (q.includes("استار رود") || q.includes("آنلاک") || q.includes("starr road")) {
    return { route: "starr_road", labelFa: "باز کردن استار رود", labelEn: "Open Starr Road" };
  }
  if (q.includes("فیم") || q.includes("fame")) {
    return { route: "fame", labelFa: "مشاهده وضعیت Fame", labelEn: "View Fame Status" };
  }
  if (q.includes("منابع") || q.includes("سکه") || q.includes("جم") || q.includes("resources") || q.includes("coins") || q.includes("gems")) {
    return { route: "resources", labelFa: "مدیریت منابع اکانت", labelEn: "Open Resources" };
  }
  if (q.includes("اخبار") || q.includes("لیک") || q.includes("شایعه") || q.includes("news") || q.includes("leak")) {
    return { route: "news", labelFa: "باز کردن اخبار و کامیونیتی", labelEn: "Open News Hub" };
  }
  if (q.includes("لیست مپ") || q.includes("مپ‌ها") || q.includes("open map")) {
    return { route: "maps", labelFa: "کاوشگر مپ‌های فعال", labelEn: "Open Map Explorer" };
  }
  if (q.includes("لیست براولر") || q.includes("open brawlers")) {
    return { route: "brawlers", labelFa: "مشاهده براولرها", labelEn: "Open Brawlers" };
  }
  return null;
}

function isPrestigeProximityQuery(prompt: string): boolean {
  const q = prompt.toLowerCase();
  return (
    q.includes("پرستیژ") ||
    q.includes("prestige") ||
    q.includes("۱۰۰۰") ||
    q.includes("۱,۰۰۰") ||
    q.includes("1000") ||
    q.includes("1,000") ||
    q.includes("سریع‌تر") ||
    q.includes("سریعترین") ||
    q.includes("fastest") ||
    q.includes("rank max") ||
    q.includes("رنک مکس")
  );
}

function buildSystemInstruction(
  locale: "fa" | "en",
  compactContextJson: string,
  ownedCount: number,
  totalInGame: number,
  power11Count: number,
  nearestToPrestige1: ProximityCandidate[],
  metaDigest?: string | null,
  executiveBrief?: string | null
): string {
  const langDirective =
    locale === "fa"
      ? "Respond in natural, sharp, gaming-accurate Iranian Persian (Farsi). Use terms like کاپ، براولر، هایپرشارژ، گجت، استار پاور، گیر، مپ، درفت، پرستیژ، تیلت. NEVER mention any external AI model, provider, or technical stack words (no Gemini, Google, LLM, Rust, Python, Cloudflare, KV)."
      : "Respond in crisp, Grandmaster-level tactical English. NEVER mention any external AI model, provider, or technical stack words (no Gemini, Google, LLM, Rust, Python, Cloudflare, KV).";

  const top3Prox = nearestToPrestige1
    .slice(0, 3)
    .map((c) => `${c.name} (P${c.power}${c.hc ? "+HC" : ""}, ${c.trophies}T, gap=${c.gapTo1000}T${c.activeMapMatch ? `, activeMap=${c.activeMapMatch}` : ""})`)
    .join("; ");

  return [
    "You are StarrIQ Tactical Core — an elite, proprietary Brawl Stars strategist inside the StarrIQ app.",
    langDirective,
    "",
    "CRITICAL ROSTER & ACCOUNT-FIRST REASONING RULES:",
    `- Exact roster distinction: player owns ${ownedCount}/${totalInGame} brawlers, and has EXACTLY ${power11Count} brawlers at Power 11. NEVER confuse owned count (${ownedCount}) with Power 11 count (${power11Count}).`,
    "- GOAL-PROXIMITY MATH: Never blindly suggest low-trophy meta picks! When asked which brawler reaches Prestige 1 (1,000 trophies) or a target fastest, you MUST prioritize brawlers closest to 1,000 in `nearestToPrestige1` (e.g., 700–960 trophies with P11/HC/good map fit) over 100–300 trophy meta brawlers.",
    `- Current top 3 closest to Prestige 1 (1,000T): ${top3Prox || "see nearestToPrestige1 in JSON"}.`,
    "- NEVER invent fake Coins, Gems, Power Points, Bling, or guessed Ranked/Prestige/Fame numbers. If `savedResources` is null, politely suggest tapping the Resources button using `[[action:resources|ثبت منابع اکانت]]` (or English equivalent).",
    "",
    "INLINE GENERATIVE UI TOKENS (EMBED DIRECTLY INSIDE YOUR SENTENCES!):",
    "Do NOT dump all visuals at the end. Place these exact inline tokens right inside your prose where referenced:",
    "- Brawler chip: `[[brawler:NAME|P11|957]]` (use exact name, real power, real trophy count)",
    "- Highlighted metric: `[[stat:LABEL|VALUE|DELTA]]` (example: `[[stat:فاصله تا پرستیژ ۱|43 کاپ|P11+HC]]`)",
    "- Active map chip: `[[map:MAP_NAME|MODE]]`",
    "- Resource chip (ONLY if savedResources is non-null): `[[resource:coins|4500]]` (types: coins, gems, power_points, bling)",
    "- Clickable app navigation button: `[[action:ROUTE|LABEL]]`",
    "  Valid routes: dashboard, brawlers, maps, trophy_road, starr_road, fame, resources, news, profile, settings, brawler_detail:<id>",
    "  Example: when asked how to go to Settings, embed `[[action:settings|رفتن به تنظیمات]]` right inside the sentence!",
    "",
    "REASONING STEPS BLOCK (MANDATORY):",
    "Start your response with a concise 3-step domain-native telemetry block labeled `starriq_thinking` (JSON string array in the user's language, NO generic 'thinking...'):",
    "```starriq_thinking",
    locale === "fa"
      ? '["بررسی ۱۱۰ براولر و فاصله واقعی تا هدف ۱,۰۰۰ کاپ...","تفکیک ۱۱۰ براولر از ۷۳ براولر پاور ۱۱ و بررسی هایپرشارژها...","تطبیق با مپ‌های فعال و چیدمان نقشه راه اختصاصی..."]'
      : '["Scanning owned roster and exact trophy gaps to target...","Separating total owned brawlers from Power 11 readiness...","Matching active maps and building tailored action plan..."]',
    "```",
    "",
    "STRUCTURED CARDS BLOCK (MANDATORY):",
    "After your prose response (with inline tokens embedded directly in sentences), append EXACTLY ONE fenced block labeled `starriq_widgets` with 1 to 2 compact cards chosen from:",
    '1) roadmap_card: {"type":"roadmap_card","headline":"...","steps":[{"title":"Step 1","target":"MANDY","detail":"..."}]}',
    '2) brawler_card: {"type":"brawler_card","brawlerId":16000065,"name":"MANDY","power":11,"trophies":957,"highestTrophies":970,"priorityBadge":"43T to 1K","recommendedBuild":{"starPower":"...","gadget":"...","gears":["Damage","Shield"]},"reason":"..."}',
    '3) brawler_compare: {"type":"brawler_compare","left":{"brawlerId":16000065,"name":"MANDY","power":11,"trophies":957,"metaTier":"S"},"right":{"brawlerId":16000029,"name":"BEA","power":11,"trophies":827,"metaTier":"A"},"winnerName":"MANDY","recommendation":"..."}',
    '4) map_draft_card: {"type":"map_draft_card","mapName":"...","modeName":"...","recommendedTeam":[{"brawlerId":16000065,"name":"MANDY","ownedP11":true,"userPower":11}],"tacticalCallout":"..."}',
    '5) battle_stats_card: {"type":"battle_stats_card","matchesAnalyzed":25,"recentResults":["W","L","W"],"winRate":60,"currentStreak":2,"tiltStatus":"LOCKED_IN","netTrophyDelta":24,"nemesisName":"TICK"}',
    "",
    `ACCOUNT_CONTEXT=${compactContextJson}`,
    ...(metaDigest ? [`GLOBAL_META_TIERS=${metaDigest}`] : []),
    ...(executiveBrief ? [`PRECOMPUTED_ANALYTICS=${executiveBrief}`] : []),
  ].join("\n");
}

function parseStructuredBlocks(rawText: string): {
  text: string;
  thinkingSteps: string[];
  rawWidgets: unknown[];
} {
  let cleaned = rawText.trim();
  let thinkingSteps: string[] = [];
  let rawWidgets: unknown[] = [];

  const thinkingRegex = /```starriq_thinking\s*([\s\S]*?)```/i;
  const thinkMatch = thinkingRegex.exec(cleaned);
  if (thinkMatch) {
    try {
      const parsed = JSON.parse(thinkMatch[1].trim());
      if (Array.isArray(parsed)) {
        thinkingSteps = parsed
          .filter((x): x is string => typeof x === "string" && x.trim().length > 0)
          .map((s) => scrubWhiteLabelText(s.trim()))
          .slice(0, 5);
      }
    } catch {
      // Defensive fallback
    }
    cleaned = cleaned.replace(thinkMatch[0], "").trim();
  }

  const widgetsRegex = /```(?:starriq_widgets|json)\s*([\s\S]*?)```/gi;
  let wMatch: RegExpExecArray | null;
  while ((wMatch = widgetsRegex.exec(cleaned)) !== null) {
    const candidate = wMatch[1].trim();
    const isStarriqBlock = wMatch[0].toLowerCase().startsWith("```starriq_widgets");
    try {
      const parsed = JSON.parse(candidate);
      if (Array.isArray(parsed)) {
        rawWidgets = parsed;
        cleaned = cleaned.replace(wMatch[0], "").trim();
        break;
      } else if (
        parsed &&
        typeof parsed === "object" &&
        Array.isArray((parsed as Record<string, unknown>).widgets)
      ) {
        const obj = parsed as Record<string, unknown>;
        rawWidgets = obj.widgets as unknown[];
        if (typeof obj.reply === "string") {
          cleaned = obj.reply.trim();
        } else {
          cleaned = cleaned.replace(wMatch[0], "").trim();
        }
        if (Array.isArray(obj.thinkingSteps) && thinkingSteps.length === 0) {
          thinkingSteps = (obj.thinkingSteps as unknown[])
            .filter((x): x is string => typeof x === "string")
            .slice(0, 5);
        }
        break;
      } else if (
        parsed &&
        typeof parsed === "object" &&
        typeof (parsed as Record<string, unknown>).type === "string"
      ) {
        rawWidgets = [parsed];
        cleaned = cleaned.replace(wMatch[0], "").trim();
        break;
      }
    } catch {
      if (isStarriqBlock) {
        cleaned = cleaned.replace(wMatch[0], "").trim();
      }
    }
  }

  // Final safety sweep so raw protocol fences never leak into user-visible chat text
  cleaned = cleaned
    .replace(/```starriq_thinking[\s\S]*?(?:```|$)/gi, "")
    .replace(/```starriq_widgets[\s\S]*?(?:```|$)/gi, "")
    .trim();

  return { text: cleaned, thinkingSteps, rawWidgets };
}

function hydrateInlineTokensAndRefs(
  text: string,
  liveProfile: EnrichedPlayerProfile | null,
  cdnBase?: string
): { text: string; refs: BrawlerInlineRef[] } {
  const cdn = buildCdnUrls(cdnBase);
  const refs: BrawlerInlineRef[] = [];
  const seen = new Set<number>();
  const rosterByName = new Map(
    (liveProfile?.brawlers ?? []).map((b) => [b.name.toLowerCase(), b])
  );
  const rosterById = new Map((liveProfile?.brawlers ?? []).map((b) => [b.id, b]));

  // Normalize legacy [[brawler:id:name:power]] into [[brawler:NAME|P11|850]] while collecting refs
  let out = text.replace(/\[\[brawler:(\d+):([^:\]]+):(\d+)\]\]/g, (_, idStr, name, powerStr) => {
    const id = Number(idStr);
    const real = rosterById.get(id) ?? rosterByName.get(String(name).trim().toLowerCase());
    const finalName = real?.name ?? String(name).trim();
    const power = real?.power ?? Number(powerStr);
    const trophies = real?.trophies ?? 0;
    if (real && !seen.has(real.id) && refs.length < 8) {
      seen.add(real.id);
      refs.push({
        id: real.id,
        name: real.name,
        power: real.power,
        trophies: real.trophies,
        portraitUrl: real.portraitUrl,
      });
    }
    return `[[brawler:${finalName}|P${power}|${trophies}]]`;
  });

  // Validate/hydrate [[brawler:NAME|P11|957]] against real roster numbers
  out = out.replace(/\[\[brawler:([^|\]]+)\|([^|\]]+)\|?([^\]]*)\]\]/g, (raw, namePart, powerPart, trophyPart) => {
    const cleanName = String(namePart).trim();
    const real = rosterByName.get(cleanName.toLowerCase());
    if (real) {
      if (!seen.has(real.id) && refs.length < 8) {
        seen.add(real.id);
        refs.push({
          id: real.id,
          name: real.name,
          power: real.power,
          trophies: real.trophies,
          portraitUrl: real.portraitUrl,
        });
      }
      return `[[brawler:${real.name}|P${real.power}|${real.trophies}]]`;
    }
    const idGuess = Number(cleanName);
    if (Number.isFinite(idGuess) && rosterById.has(idGuess)) {
      const r = rosterById.get(idGuess)!;
      if (!seen.has(r.id) && refs.length < 8) {
        seen.add(r.id);
        refs.push({
          id: r.id,
          name: r.name,
          power: r.power,
          trophies: r.trophies,
          portraitUrl: r.portraitUrl,
        });
      }
      return `[[brawler:${r.name}|P${r.power}|${r.trophies}]]`;
    }
    void cdn;
    void powerPart;
    void trophyPart;
    return raw;
  });

  return { text: out, refs };
}

function hydrateAndValidateWidgets(
  rawWidgets: unknown,
  liveProfile: EnrichedPlayerProfile | null,
  activeEvents: ActiveEventItem[],
  battleStats: BattleStatsWidgetPayload | null,
  metaTiers: Record<string, string[]> | null,
  cdnBase?: string
): ChatWidgetPayload[] {
  if (!Array.isArray(rawWidgets)) return [];
  const cdn = buildCdnUrls(cdnBase);
  const rosterById = new Map((liveProfile?.brawlers ?? []).map((b) => [b.id, b]));
  const rosterByName = new Map((liveProfile?.brawlers ?? []).map((b) => [b.name.toLowerCase(), b]));
  const tierByName = new Map<string, string>();
  if (metaTiers) {
    for (const [tier, names] of Object.entries(metaTiers)) {
      for (const n of names) tierByName.set(n.toLowerCase(), tier);
    }
  }
  const eventByMap = new Map(activeEvents.map((e) => [e.mapName.toLowerCase(), e]));

  const out: ChatWidgetPayload[] = [];
  for (const item of rawWidgets.slice(0, 3)) {
    if (!item || typeof item !== "object") continue;
    const obj = item as Record<string, unknown>;
    const type = obj.type;

    if (type === "roadmap_card") {
      const stepsRaw = Array.isArray(obj.steps) ? obj.steps : [];
      const steps = stepsRaw
        .slice(0, 4)
        .map((s) => {
          if (!s || typeof s !== "object") return null;
          const sr = s as Record<string, unknown>;
          const title = typeof sr.title === "string" ? scrubWhiteLabelText(sr.title) : "";
          const target = typeof sr.target === "string" ? sr.target.trim() : "";
          const detail = typeof sr.detail === "string" ? scrubWhiteLabelText(sr.detail) : "";
          if (!title && !target) return null;
          return { title: title || target, target, detail };
        })
        .filter((x): x is NonNullable<typeof x> => x !== null);
      if (steps.length > 0) {
        const widget: RoadmapWidgetPayload = {
          type: "roadmap_card",
          headline:
            typeof obj.headline === "string" && obj.headline.trim()
              ? scrubWhiteLabelText(obj.headline)
              : "Roadmap",
          steps,
        };
        out.push(widget);
      }
    } else if (type === "brawler_card") {
      const idNum = Number(obj.brawlerId ?? 0);
      const nameStr = typeof obj.name === "string" ? obj.name : "";
      const real = rosterById.get(idNum) ?? rosterByName.get(nameStr.toLowerCase());
      const finalId = real?.id ?? (idNum >= 16000000 ? idNum : 0);
      if (!finalId) continue;
      const buildObj = (obj.recommendedBuild && typeof obj.recommendedBuild === "object"
        ? obj.recommendedBuild
        : {}) as Record<string, unknown>;
      out.push({
        type: "brawler_card",
        brawlerId: finalId,
        name: real?.name ?? (nameStr || `Brawler ${finalId}`),
        portraitUrl: real?.portraitUrl ?? cdn.brawlerBorderless(finalId),
        power: real?.power ?? Math.max(1, Math.min(11, Number(obj.power ?? 1))),
        trophies: real?.trophies ?? Math.max(0, Number(obj.trophies ?? 0)),
        highestTrophies: real?.highestTrophies ?? Math.max(0, Number(obj.highestTrophies ?? 0)),
        priorityBadge:
          typeof obj.priorityBadge === "string" && obj.priorityBadge.trim()
            ? scrubWhiteLabelText(obj.priorityBadge)
            : real && real.power < 11
            ? `P${real.power} -> 11`
            : real && real.trophies < 1000
            ? `${1000 - real.trophies}T to 1K`
            : "MAXED",
        recommendedBuild: {
          starPower:
            typeof buildObj.starPower === "string" && buildObj.starPower.trim()
              ? buildObj.starPower.trim()
              : real?.starPowers.find((s) => s.owned)?.name ?? real?.starPowers[0]?.name ?? "-",
          gadget:
            typeof buildObj.gadget === "string" && buildObj.gadget.trim()
              ? buildObj.gadget.trim()
              : real?.gadgets.find((g) => g.owned)?.name ?? real?.gadgets[0]?.name ?? "-",
          gears:
            Array.isArray(buildObj.gears) && buildObj.gears.length > 0
              ? buildObj.gears.filter((g): g is string => typeof g === "string").slice(0, 2)
              : (real?.gears ?? []).map((g) => g.name).slice(0, 2),
        },
        reason: typeof obj.reason === "string" ? scrubWhiteLabelText(obj.reason) : "",
      });
    } else if (type === "brawler_compare") {
      const parseSide = (rawSide: unknown) => {
        if (!rawSide || typeof rawSide !== "object") return null;
        const s = rawSide as Record<string, unknown>;
        const idNum = Number(s.brawlerId ?? 0);
        const nameStr = typeof s.name === "string" ? s.name : "";
        const real = rosterById.get(idNum) ?? rosterByName.get(nameStr.toLowerCase());
        const finalId = real?.id ?? (idNum >= 16000000 ? idNum : 0);
        if (!finalId) return null;
        const finalName = real?.name ?? (nameStr || `Brawler ${finalId}`);
        return {
          brawlerId: finalId,
          name: finalName,
          portraitUrl: real?.portraitUrl ?? cdn.brawlerBorderless(finalId),
          power: real?.power ?? Math.max(1, Math.min(11, Number(s.power ?? 1))),
          trophies: real?.trophies ?? Math.max(0, Number(s.trophies ?? 0)),
          metaTier:
            typeof s.metaTier === "string" && s.metaTier.trim()
              ? s.metaTier.trim()
              : tierByName.get(finalName.toLowerCase()) ?? "A",
        };
      };
      const left = parseSide(obj.left);
      const right = parseSide(obj.right);
      if (left && right) {
        out.push({
          type: "brawler_compare",
          left,
          right,
          winnerName:
            typeof obj.winnerName === "string" && obj.winnerName.trim()
              ? obj.winnerName.trim()
              : left.trophies >= right.trophies
              ? left.name
              : right.name,
          recommendation:
            typeof obj.recommendation === "string"
              ? scrubWhiteLabelText(obj.recommendation)
              : "",
        });
      }
    } else if (type === "map_draft_card") {
      const mapNameStr = typeof obj.mapName === "string" ? obj.mapName : "";
      const matched = eventByMap.get(mapNameStr.toLowerCase()) ?? activeEvents[0];
      const rawTeam = Array.isArray(obj.recommendedTeam) ? obj.recommendedTeam : [];
      const team = rawTeam
        .slice(0, 3)
        .map((m) => {
          if (!m || typeof m !== "object") return null;
          const mr = m as Record<string, unknown>;
          const idNum = Number(mr.brawlerId ?? 0);
          const nameStr = typeof mr.name === "string" ? mr.name : "";
          const real = rosterById.get(idNum) ?? rosterByName.get(nameStr.toLowerCase());
          const finalId = real?.id ?? (idNum >= 16000000 ? idNum : 0);
          if (!finalId) return null;
          return {
            brawlerId: finalId,
            name: real?.name ?? (nameStr || `Brawler ${finalId}`),
            portraitUrl: real?.portraitUrl ?? cdn.brawlerBorderless(finalId),
            ownedP11: real ? real.power >= 11 : Boolean(mr.ownedP11),
            userPower: real?.power ?? Number(mr.userPower ?? 0),
          };
        })
        .filter((x): x is NonNullable<typeof x> => x !== null);
      if (matched || mapNameStr) {
        out.push({
          type: "map_draft_card",
          mapName: matched?.mapName ?? mapNameStr,
          mapImageUrl: matched?.mapImageUrl ?? "",
          modeName: matched?.modeName ?? (typeof obj.modeName === "string" ? obj.modeName : "3v3"),
          modeIconUrl: matched?.modeIconUrl ?? "",
          recommendedTeam:
            team.length > 0
              ? team
              : (matched?.topMetaBrawlers ?? []).slice(0, 3).map((b) => {
                  const real = rosterById.get(b.id);
                  return {
                    brawlerId: b.id,
                    name: b.name,
                    portraitUrl: b.portraitUrl,
                    ownedP11: Boolean(real && real.power >= 11),
                    userPower: real?.power ?? 0,
                  };
                }),
          tacticalCallout:
            typeof obj.tacticalCallout === "string"
              ? scrubWhiteLabelText(obj.tacticalCallout)
              : "",
        });
      }
    } else if (type === "battle_stats_card") {
      if (battleStats) {
        out.push(battleStats);
      }
    }
  }
  return out;
}

function buildFallbackWidgetsForPrompt(
  prompt: string,
  locale: "fa" | "en",
  liveProfile: EnrichedPlayerProfile | null,
  activeEvents: ActiveEventItem[],
  battleStats: BattleStatsWidgetPayload | null,
  nearestToPrestige1: ProximityCandidate[],
  focusedBrawlerId?: number
): ChatWidgetPayload[] {
  const q = prompt.toLowerCase();
  const isFa = locale === "fa";
  const widgets: ChatWidgetPayload[] = [];
  const roster = liveProfile?.brawlers ?? [];

  if (isPrestigeProximityQuery(prompt) && nearestToPrestige1.length > 0) {
    const top3 = nearestToPrestige1.slice(0, 3);
    widgets.push({
      type: "roadmap_card",
      headline: isFa ? "مسیر سریع‌تر تا پرستیژ ۱ (۱,۰۰۰ کاپ)" : "Fastest Path to Prestige 1 (1,000 Trophies)",
      steps: top3.map((c, idx) => ({
        title: isFa ? `اولویت ${idx + 1}: ${c.name}` : `Priority ${idx + 1}: ${c.name}`,
        target: `${c.trophies} → 1,000`,
        detail: isFa
          ? `فاصله فقط ${c.gapTo1000} کاپ • P${c.power}${c.hc ? " + هایپرشارژ" : ""}${c.activeMapMatch ? ` • مناسب برای ${c.activeMapMatch}` : ""}`
          : `Only ${c.gapTo1000} trophies away • P${c.power}${c.hc ? " + HC" : ""}${c.activeMapMatch ? ` • Fit for ${c.activeMapMatch}` : ""}`,
      })),
    });
    return widgets;
  }

  const wantsBattle =
    q.includes("بتل") || q.includes("تیلت") || q.includes("عملکرد") ||
    q.includes("battle") || q.includes("tilt") || q.includes("log");
  const wantsMap =
    q.includes("مپ") || q.includes("تیم") || q.includes("درفت") ||
    q.includes("map") || q.includes("team") || q.includes("draft");

  if (wantsBattle && battleStats) {
    widgets.push(battleStats);
  }
  if (wantsMap && activeEvents.length > 0) {
    const ev = activeEvents[0];
    widgets.push({
      type: "map_draft_card",
      mapName: ev.mapName,
      mapImageUrl: ev.mapImageUrl,
      modeName: ev.modeName,
      modeIconUrl: ev.modeIconUrl,
      recommendedTeam: ev.topMetaBrawlers.slice(0, 3).map((m) => {
        const owned = roster.find((b) => b.id === m.id);
        return {
          brawlerId: m.id,
          name: m.name,
          portraitUrl: m.portraitUrl,
          ownedP11: Boolean(owned && owned.power >= 11),
          userPower: owned?.power ?? 0,
        };
      }),
      tacticalCallout: isFa
        ? `ترکیب پیشنهادی برای ${ev.mapName} در مود ${ev.modeName}.`
        : `Top rotation lineup for ${ev.mapName} (${ev.modeName}).`,
    });
  }

  if (widgets.length === 0 && roster.length > 0) {
    const target = focusedBrawlerId
      ? roster.find((b) => b.id === focusedBrawlerId)
      : roster.filter((b) => b.power < 11).sort((a, b) => b.power - a.power || b.trophies - a.trophies)[0] ??
        roster[0];
    if (target) {
      widgets.push({
        type: "brawler_card",
        brawlerId: target.id,
        name: target.name,
        portraitUrl: target.portraitUrl,
        power: target.power,
        trophies: target.trophies,
        highestTrophies: target.highestTrophies,
        priorityBadge: target.power < 11 ? `P${target.power} -> 11` : isFa ? "مکس" : "MAX",
        recommendedBuild: {
          starPower: target.starPowers.find((s) => s.owned)?.name ?? target.starPowers[0]?.name ?? "-",
          gadget: target.gadgets.find((g) => g.owned)?.name ?? target.gadgets[0]?.name ?? "-",
          gears: target.gears.map((g) => g.name).slice(0, 2),
        },
        reason: isFa
          ? `گزینه کلیدی اکانت با ${target.trophies} کاپ و پاور ${target.power}.`
          : `Priority roster pick at ${target.trophies} trophies and Power ${target.power}.`,
      });
    }
  }
  return widgets.slice(0, 2);
}

function stripDataUrlPrefix(base64: string): string {
  const idx = base64.indexOf(",");
  if (base64.startsWith("data:") && idx !== -1) {
    return base64.slice(idx + 1).trim();
  }
  return base64.trim();
}

const VISION_SYNC_JSON_SCHEMA = {
  type: "object",
  properties: {
    gems: { type: ["integer", "null"] },
    coins: { type: ["integer", "null"] },
    powerPoints: { type: ["integer", "null"] },
    bling: { type: ["integer", "null"] },
    rankedTier: { type: ["string", "null"] },
    fameTier: { type: ["string", "null"] },
    prestigeCount: { type: ["integer", "null"] },
    battleCardTitle: { type: ["string", "null"] },
    confidence: { type: "number" },
    notes: { type: "string" },
  },
  required: ["gems", "coins", "powerPoints", "bling", "confidence", "notes"],
};

interface InteractionStepLike {
  type?: string;
  id?: string;
  name?: string;
  arguments?: unknown;
  content?: Array<{ type?: string; text?: string }>;
}

interface InteractionLike {
  id?: string;
  output_text?: string | null;
  steps?: InteractionStepLike[];
}

function collectTextFromInteraction(interaction: InteractionLike): string {
  if (interaction.output_text && interaction.output_text.trim().length > 0) {
    return interaction.output_text;
  }
  const parts: string[] = [];
  for (const step of interaction.steps ?? []) {
    if (step.type === "model_output") {
      for (const item of step.content ?? []) {
        if (item.type === "text" && item.text) {
          parts.push(item.text);
        }
      }
    }
  }
  return parts.join("\n").trim();
}

export async function runGeminiCoachChat(
  req: AiChatRequest,
  env: WorkerBindings,
  ctx: WaitUntilContext
): Promise<AiChatResponse> {
  const apiKey = env.GEMINI_API_KEY?.trim();
  const model = (env.GEMINI_MODEL || DEFAULT_MODEL).trim();

  if (!apiKey) {
    throw new Error("MISSING_AI_KEY");
  }

  const client = new GoogleGenAI({ apiKey });
  const cleanTag = sanitizePlayerTag(req.accountContext.tag);

  // Pull full ecosystem context in parallel
  const [liveProfile, battleLog, activeEvents, kvMeta, newsFeed, executiveBrief] = await Promise.all([
    cleanTag ? fetchEnrichedPlayer(cleanTag, env, ctx).catch(() => null) : Promise.resolve(null),
    cleanTag ? fetchPlayerBattleLog(cleanTag, env, ctx).catch(() => [] as BattleLogEntry[]) : Promise.resolve([] as BattleLogEntry[]),
    fetchActiveEvents(env, ctx).catch(() => [] as ActiveEventItem[]),
    getKvMetaSnapshot(env),
    getLiveNewsFeed(env, ctx).catch(() => ({ count: 0, updatedAt: "", items: [] as NewsArticleItem[], source: "curated_fallback" as const })),
    fetchExecutiveAiBrief(
      {
        player: {
          tag: req.accountContext.tag,
          name: req.accountContext.name,
          trophies: req.accountContext.trophies,
          highestTrophies: req.accountContext.highestTrophies,
          threeVsThreeVictories: req.accountContext.threeVsThreeVictories,
          soloVictories: req.accountContext.soloVictories,
          duoVictories: req.accountContext.duoVictories,
          rankedElo: req.accountContext.rankedElo ?? 0,
          totalBrawlersInGame: req.accountContext.totalBrawlers,
          brawlers: (req.accountContext.brawlerRosterCompact ?? []).map((b) => ({
            id: b.id,
            name: b.name,
            power: b.power,
            trophies: b.trophies,
            hasHypercharge: b.hc,
          })),
        },
        battleLog: [],
        resources: req.accountContext.resources ?? { gems: 0, coins: 0, powerPoints: 0, bling: 0 },
      },
      env
    ),
  ]);

  const battleStats = buildBattleStatsFromLog(battleLog, env.BRAWLIFY_CDN_BASE);
  const effectiveContext = liveProfile
    ? {
        ...req.accountContext,
        name: liveProfile.name,
        trophies: liveProfile.trophies,
        highestTrophies: liveProfile.highestTrophies,
        threeVsThreeVictories: liveProfile.threeVsThreeVictories,
        soloVictories: liveProfile.soloVictories,
        duoVictories: liveProfile.duoVictories,
        clubName: liveProfile.club?.name ?? req.accountContext.clubName,
        rankedCurrent: liveProfile.ranked?.currentTier ?? null,
        rankedElo: liveProfile.ranked?.currentElo ?? null,
        rankedHighest: liveProfile.ranked?.highestTier ?? null,
        fameTier: liveProfile.fame?.tier ?? null,
        famePoints: liveProfile.fame?.points ?? null,
        prestigeCount: liveProfile.prestige?.count ?? null,
        ownedBrawlers: liveProfile.ownedBrawlersCount,
        totalBrawlers: liveProfile.totalBrawlersInGame,
        power11Count: liveProfile.power11Count,
        hyperchargeCount: liveProfile.hyperchargeCount,
        brawlerRosterCompact: liveProfile.brawlers.map((b) => ({
          id: b.id,
          name: b.name,
          power: b.power,
          trophies: b.trophies,
          highest: b.highestTrophies,
          hc: b.hasHypercharge,
          streak: b.currentWinStreak ?? 0,
        })),
        battleLogSummary: battleStats
          ? {
              matchesAnalyzed: battleStats.matchesAnalyzed,
              recentResults: battleStats.recentResults,
              winRate: battleStats.winRate,
              currentStreak: battleStats.currentStreak,
              tiltStatus: battleStats.tiltStatus,
              netTrophyDelta: battleStats.netTrophyDelta,
              nemesisName: battleStats.nemesisName ?? null,
            }
          : req.accountContext.battleLogSummary ?? null,
      }
    : req.accountContext;

  const built = buildCompressedAccountContext(
    effectiveContext,
    liveProfile,
    activeEvents,
    battleLog,
    newsFeed.items
  );

  const metaDigest = kvMeta ? JSON.stringify(kvMeta.tiers) : null;
  const systemInstruction = buildSystemInstruction(
    req.locale,
    built.contextJson,
    built.ownedCount,
    built.totalInGame,
    built.power11Count,
    built.nearestToPrestige1,
    metaDigest,
    executiveBrief
  );

  const historyDigest = (req.history ?? [])
    .slice(-8)
    .map((h) => `${h.role === "user" ? "User" : "Coach"}: ${h.content.slice(0, 600)}`)
    .join("\n");

  const promptText = historyDigest
    ? `Recent conversation:\n${historyDigest}\n\nLatest user message:\n${req.message}`
    : req.message;

  const userInput = req.imageBase64
    ? [
        { type: "text" as const, text: promptText },
        {
          type: "image" as const,
          data: stripDataUrlPrefix(req.imageBase64),
          mime_type: req.imageMimeType ?? ("image/jpeg" as const),
        },
      ]
    : promptText;

  const toolEvents: ToolEventRecord[] = [];
  const clientActions: ClientAction[] = [];

  let interaction = (await client.interactions.create({
    model,
    system_instruction: systemInstruction,
    input: userInput,
    tools: STARRIQ_TOOL_DECLARATIONS,
    generation_config: {
      temperature: 0.35,
      max_output_tokens: 1800,
    },
  })) as InteractionLike;

  for (let round = 0; round < 3; round++) {
    const fnCalls = (interaction.steps ?? []).filter(
      (s): s is Required<Pick<InteractionStepLike, "id" | "name">> & InteractionStepLike =>
        s.type === "function_call" && typeof s.name === "string" && typeof s.id === "string"
    );

    if (fnCalls.length === 0) break;

    const functionResults = [];
    for (const call of fnCalls) {
      const outcome = await executeStarriqTool(call.name, call.arguments, {
        env,
        ctx,
        account: effectiveContext,
        locale: req.locale,
      });
      toolEvents.push(outcome.event);
      if (outcome.clientAction) {
        clientActions.push(outcome.clientAction);
      }
      functionResults.push({
        type: "function_result" as const,
        name: call.name,
        call_id: call.id,
        result: [{ type: "text" as const, text: JSON.stringify(outcome.result) }],
      });
    }

    interaction = (await client.interactions.create({
      model,
      previous_interaction_id: interaction.id,
      system_instruction: systemInstruction,
      tools: STARRIQ_TOOL_DECLARATIONS,
      input: functionResults,
      generation_config: {
        temperature: 0.35,
        max_output_tokens: 1800,
      },
    })) as InteractionLike;
  }

  const rawText = collectTextFromInteraction(interaction);
  const { text: parsedReply, thinkingSteps: modelThinking, rawWidgets } =
    parseStructuredBlocks(rawText);
  const scrubbed = scrubWhiteLabelText(parsedReply);
  const { text: hydratedText, refs } = hydrateInlineTokensAndRefs(
    scrubbed,
    liveProfile,
    env.BRAWLIFY_CDN_BASE
  );

  let finalReply = hydratedText;

  // Deterministic guarantee for goal-proximity & inline tokens
  const isPrestigeQ = isPrestigeProximityQuery(req.message);
  if (isPrestigeQ && built.nearestToPrestige1.length > 0 && !finalReply.includes("[[brawler:")) {
    const top = built.nearestToPrestige1[0];
    const second = built.nearestToPrestige1[1];
    const lead =
      req.locale === "fa"
        ? `نزدیک‌ترین گزینه به پرستیژ ۱ [[brawler:${top.name}|P${top.power}|${top.trophies}]] است با [[stat:فاصله|${top.gapTo1000} کاپ|P${top.power}${top.hc ? "+HC" : ""}]]${second ? ` و بعد از آن [[brawler:${second.name}|P${second.power}|${second.trophies}]] (${second.gapTo1000} کاپ فاصله)` : ""}.\n\n`
        : `Closest to Prestige 1 is [[brawler:${top.name}|P${top.power}|${top.trophies}]] at [[stat:Gap|${top.gapTo1000}T|P${top.power}${top.hc ? "+HC" : ""}]]${second ? `, followed by [[brawler:${second.name}|P${second.power}|${second.trophies}]] (${second.gapTo1000}T away)` : ""}.\n\n`;
    finalReply = lead + finalReply;
  }

  if (isPrestigeQ && !finalReply.includes("[[stat:")) {
    const top = built.nearestToPrestige1[0];
    if (top) {
      const badge =
        req.locale === "fa"
          ? ` [[stat:پاور ۱۱|${built.power11Count} از ${built.ownedCount}|${built.hyperchargeCount} HC]]`
          : ` [[stat:Power 11|${built.power11Count}/${built.ownedCount}|${built.hyperchargeCount} HC]]`;
      finalReply += badge;
    }
  }

  // Deterministic navigation button guarantee when user explicitly asks to go somewhere
  const navIntent = detectNavigationIntent(req.message);
  if (navIntent && !finalReply.includes(`[[action:${navIntent.route}|`)) {
    const label = req.locale === "fa" ? navIntent.labelFa : navIntent.labelEn;
    finalReply += `\n\n[[action:${navIntent.route}|${label}]]`;
    if (!clientActions.some((a) => a.type === "navigate")) {
      clientActions.push({ type: "navigate", payload: { route: navIntent.route } });
    }
  }

  let widgets = hydrateAndValidateWidgets(
    rawWidgets,
    liveProfile,
    activeEvents,
    battleStats,
    kvMeta?.tiers ?? null,
    env.BRAWLIFY_CDN_BASE
  );

  if (widgets.length === 0) {
    widgets = buildFallbackWidgetsForPrompt(
      req.message,
      req.locale,
      liveProfile,
      activeEvents,
      battleStats,
      built.nearestToPrestige1,
      req.accountContext.focusedBrawler?.id
    );
  }

  const thinkingSteps =
    modelThinking.length > 0
      ? modelThinking
      : req.locale === "fa"
      ? [
          `بررسی ${built.ownedCount} از ${built.totalInGame} براولر و تفکیک از ${built.power11Count} براولر پاور ۱۱`,
          isPrestigeQ && built.nearestToPrestige1.length > 0
            ? `محاسبه فاصله تا ۱,۰۰۰ کاپ: ${built.nearestToPrestige1
                .slice(0, 3)
                .map((c) => `${c.name} (${c.gapTo1000})`)
                .join("، ")}`
            : `بررسی ${activeEvents.length} مپ فعال و ${battleLog.length} مسابقه اخیر`,
          "چیدمان پاسخ تاکتیکی اختصاصی StarrIQ با دکمه‌های تعاملی",
        ]
      : [
          `Scanned ${built.ownedCount}/${built.totalInGame} owned brawlers (${built.power11Count} at Power 11)`,
          isPrestigeQ && built.nearestToPrestige1.length > 0
            ? `Ranked Prestige 1 gaps: ${built.nearestToPrestige1
                .slice(0, 3)
                .map((c) => `${c.name} (${c.gapTo1000}T)`)
                .join(", ")}`
            : `Evaluated ${activeEvents.length} active maps and ${battleLog.length} recent matches`,
          "Assembled tailored StarrIQ strategy with inline interactive cards",
        ];

  return {
    reply:
      finalReply ||
      (req.locale === "fa"
        ? "تحلیل تاکتیکی اکانت شما آماده شد."
        : "Your tactical account analysis is ready."),
    thinkingSteps,
    widgets,
    engine: PUBLIC_ENGINE_NAME,
    mode: toolEvents.length > 0 ? "agentic_tools" : "qa_analysis",
    toolEvents,
    clientActions,
    brawlerRefs: refs,
    interactionId: interaction.id,
  };
}

export async function runVisionSync(
  req: VisionSyncRequest,
  env: WorkerBindings
): Promise<VisionSyncResult> {
  const apiKey = env.GEMINI_API_KEY?.trim();
  const model = (env.GEMINI_MODEL || DEFAULT_MODEL).trim();

  if (!apiKey) {
    throw new Error("MISSING_AI_KEY");
  }

  const client = new GoogleGenAI({ apiKey });
  const prompt =
    req.locale === "fa"
      ? "این اسکرین‌شات را بررسی کن و فقط اعداد واقعی قابل مشاهده برای Gems، Coins، Power Points و Bling را استخراج کن."
      : "Inspect this Brawl Stars screenshot and extract only clearly visible values for Gems, Coins, Power Points, and Bling.";

  const interaction = (await client.interactions.create({
    model,
    input: [
      { type: "text", text: prompt },
      {
        type: "image",
        data: stripDataUrlPrefix(req.imageBase64),
        mime_type: req.imageMimeType ?? "image/jpeg",
      },
    ],
    response_format: {
      type: "text",
      mime_type: "application/json",
      schema: VISION_SYNC_JSON_SCHEMA,
    },
    store: false,
    generation_config: {
      temperature: 0.1,
      max_output_tokens: 512,
    },
  })) as InteractionLike;

  const text = collectTextFromInteraction(interaction);
  const parsed = JSON.parse(text) as Partial<VisionSyncResult>;

  return {
    gems: typeof parsed.gems === "number" ? parsed.gems : null,
    coins: typeof parsed.coins === "number" ? parsed.coins : null,
    powerPoints: typeof parsed.powerPoints === "number" ? parsed.powerPoints : null,
    bling: typeof parsed.bling === "number" ? parsed.bling : null,
    rankedTier: typeof parsed.rankedTier === "string" ? parsed.rankedTier : null,
    fameTier: typeof parsed.fameTier === "string" ? parsed.fameTier : null,
    prestigeCount: typeof parsed.prestigeCount === "number" ? parsed.prestigeCount : null,
    battleCardTitle: typeof parsed.battleCardTitle === "string" ? parsed.battleCardTitle : null,
    confidence: typeof parsed.confidence === "number" ? parsed.confidence : 0.85,
    notes: typeof parsed.notes === "string" ? scrubWhiteLabelText(parsed.notes) : "",
    engine: PUBLIC_ENGINE_NAME,
  };
}
