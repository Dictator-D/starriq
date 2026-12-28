import { GoogleGenAI } from "@google/genai";
import type {
  ActiveEventItem,
  AiChatRequest,
  AiChatResponse,
  BattleLogEntry,
  BattleStatsWidgetPayload,
  BrawlerCardWidgetPayload,
  BrawlerCompareWidgetPayload,
  BrawlerInlineRef,
  ChatWidgetPayload,
  ClientAction,
  EnrichedPlayerProfile,
  MapDraftWidgetPayload,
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
import { buildCompressedAccountContext } from "./context_builder.js";
import { fetchExecutiveAiBrief, getKvMetaSnapshot } from "./python_bridge.js";
import { executeStarriqTool, STARRIQ_TOOL_DECLARATIONS } from "../tools/definitions.js";

const DEFAULT_MODEL = "gemini-3.1-flash-lite";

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

function buildSystemInstruction(
  locale: "fa" | "en",
  compactContextJson: string,
  metaDigest?: string | null,
  liveMapsDigest?: string | null,
  battleDigest?: string | null,
  executiveBrief?: string | null
): string {
  const langDirective =
    locale === "fa"
      ? "Respond in natural, fluent, gaming-accurate Iranian Persian (Farsi). Use terms like کاپ، براولر، هایپرشارژ، گجت، استار پاور، گیر، مپ، درفت، تیلت. NEVER mention internal stack buzzwords like Rust, Python, Cloudflare Workers, or KV. Keep Player Tags (#TAG), English brawler names, and numbers crisp."
      : "Respond in crisp, tactical, player-friendly English using exact live account numbers. Never mention internal stack buzzwords like Rust, Python, Cloudflare Workers, or KV.";

  return [
    "You are StarrIQ AI — a sharp, tactical Brawl Stars coach inside the StarrIQ app.",
    langDirective,
    "",
    "STRICT REAL-DATA POLICY:",
    "- Use ONLY real metrics present in the injected JSON snapshots below.",
    "- NEVER invent or mention fake Gems, Coins, Power Points, Bling, or guessed Ranked/Prestige/Fame numbers if absent.",
    "",
    "STRICT HYBRID INTENT SEPARATION:",
    "1. Pure Q&A & Analysis: answer directly with concrete, numerical, account-specific advice without calling unnecessary tools.",
    "2. Tool Execution: ONLY call tools when genuinely required (`fetch_live_player_profile`, `get_live_map_meta`, `open_app_section`, `run_upgrade_simulation`, `run_python_deep_audit`, `simulate_trophy_push`).",
    "",
    "GENERATIVE UI WIDGET CONTRACT (MANDATORY):",
    "After your concise tactical reply text (2–5 crisp sentences or short bullets), append EXACTLY ONE fenced block labeled `starriq_widgets` containing a JSON array of 1 to 3 relevant visual widget objects chosen from these exact schemas:",
    "1) brawler_card:",
    '{"type":"brawler_card","brawlerId":16000000,"name":"Shelly","power":11,"trophies":900,"highestTrophies":950,"priorityBadge":"Next Max","recommendedBuild":{"starPower":"Shell Shock","gadget":"Clay Pigeons","gears":["Damage","Speed"]},"reason":"Short tactical reason"}',
    "2) brawler_compare:",
    '{"type":"brawler_compare","left":{"brawlerId":16000000,"name":"Shelly","power":11,"trophies":900,"metaTier":"A"},"right":{"brawlerId":16000015,"name":"Piper","power":10,"trophies":820,"metaTier":"S"},"winnerName":"Piper","recommendation":"Short comparison takeaway"}',
    "3) map_draft_card:",
    '{"type":"map_draft_card","mapName":"Hideout","modeName":"Bounty","recommendedTeam":[{"brawlerId":16000015,"name":"Piper","ownedP11":true,"userPower":11}],"tacticalCallout":"Short lane tip"}',
    "4) battle_stats_card:",
    '{"type":"battle_stats_card","matchesAnalyzed":25,"recentResults":["W","L","W"],"winRate":60.0,"currentStreak":2,"tiltStatus":"LOCKED_IN","netTrophyDelta":24,"nemesisName":"TICK"}',
    "",
    "Format your final answer strictly as:",
    "<concise analysis text in user language>",
    "```starriq_widgets",
    "[ ...valid JSON array of widgets... ]",
    "```",
    "",
    `LIVE_ACCOUNT_CONTEXT=${compactContextJson}`,
    ...(battleDigest ? [`LIVE_BATTLELOG_SUMMARY=${battleDigest}`] : []),
    ...(liveMapsDigest ? [`LIVE_ACTIVE_MAPS=${liveMapsDigest}`] : []),
    ...(metaDigest ? [`META_TIERS=${metaDigest}`] : []),
    ...(executiveBrief ? [`ANALYTICS_BRIEF:\n${executiveBrief}`] : []),
  ].join("\n");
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

    if (type === "brawler_card") {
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
        priorityBadge: typeof obj.priorityBadge === "string" && obj.priorityBadge.trim()
          ? obj.priorityBadge.trim()
          : (real && real.power < 11 ? `P${real.power} -> 11` : "META"),
        recommendedBuild: {
          starPower: typeof buildObj.starPower === "string" && buildObj.starPower.trim()
            ? buildObj.starPower.trim()
            : real?.starPowers.find((s) => s.owned)?.name ?? real?.starPowers[0]?.name ?? "-",
          gadget: typeof buildObj.gadget === "string" && buildObj.gadget.trim()
            ? buildObj.gadget.trim()
            : real?.gadgets.find((g) => g.owned)?.name ?? real?.gadgets[0]?.name ?? "-",
          gears: Array.isArray(buildObj.gears) && buildObj.gears.length > 0
            ? buildObj.gears.filter((g): g is string => typeof g === "string").slice(0, 2)
            : (real?.gears ?? []).map((g) => g.name).slice(0, 2),
        },
        reason: typeof obj.reason === "string" ? obj.reason.trim() : "",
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
          metaTier: typeof s.metaTier === "string" && s.metaTier.trim()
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
          winnerName: typeof obj.winnerName === "string" && obj.winnerName.trim()
            ? obj.winnerName.trim()
            : left.name,
          recommendation: typeof obj.recommendation === "string" ? obj.recommendation.trim() : "",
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
          recommendedTeam: team.length > 0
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
          tacticalCallout: typeof obj.tacticalCallout === "string" ? obj.tacticalCallout.trim() : "",
        });
      }
    } else if (type === "battle_stats_card") {
      // Always prefer real server-fetched battlelog numbers over model numbers!
      if (battleStats) {
        out.push(battleStats);
      } else {
        const resArr = Array.isArray(obj.recentResults)
          ? obj.recentResults
              .map((r) => (r === "W" || r === "L" || r === "D" ? r : "L"))
              .slice(0, 12)
          : [];
        if (resArr.length > 0) {
          const nemName = typeof obj.nemesisName === "string" ? obj.nemesisName : null;
          out.push({
            type: "battle_stats_card",
            matchesAnalyzed: Number(obj.matchesAnalyzed ?? resArr.length),
            recentResults: resArr,
            winRate: Number(obj.winRate ?? 0),
            currentStreak: Number(obj.currentStreak ?? 0),
            tiltStatus:
              obj.tiltStatus === "LOCKED_IN" ||
              obj.tiltStatus === "STABLE" ||
              obj.tiltStatus === "TILT_WARNING" ||
              obj.tiltStatus === "HIGH_TILT"
                ? obj.tiltStatus
                : "STABLE",
            netTrophyDelta: Number(obj.netTrophyDelta ?? 0),
            nemesisName: nemName,
            nemesisPortraitUrl: null,
          });
        }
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
  metaTiers: Record<string, string[]> | null,
  focusedBrawlerId?: number
): ChatWidgetPayload[] {
  const q = prompt.toLowerCase();
  const isFa = locale === "fa";
  const widgets: ChatWidgetPayload[] = [];
  const roster = liveProfile?.brawlers ?? [];
  const tierByName = new Map<string, string>();
  if (metaTiers) {
    for (const [tier, names] of Object.entries(metaTiers)) {
      for (const n of names) tierByName.set(n.toLowerCase(), tier);
    }
  }

  const wantsBattle =
    q.includes("بتل") || q.includes("تیلت") || q.includes("عملکرد") ||
    q.includes("battle") || q.includes("tilt") || q.includes("win") || q.includes("log");
  const wantsMap =
    q.includes("مپ") || q.includes("تیم") || q.includes("درفت") ||
    q.includes("map") || q.includes("team") || q.includes("draft") || q.includes("play");
  const wantsCompare =
    q.includes("مقایسه") || q.includes("compare") || q.includes("vs");
  const wantsUpgrade =
    q.includes("مکس") || q.includes("آپگرید") || q.includes("پاور") || q.includes("لول") ||
    q.includes("upgrade") || q.includes("max") || q.includes("power");

  if (wantsBattle && battleStats) {
    widgets.push(battleStats);
  }

  if (wantsMap && activeEvents.length > 0) {
    const ev = activeEvents[0];
    const team = ev.topMetaBrawlers.slice(0, 3).map((m) => {
      const owned = roster.find((b) => b.id === m.id);
      return {
        brawlerId: m.id,
        name: m.name,
        portraitUrl: m.portraitUrl,
        ownedP11: Boolean(owned && owned.power >= 11),
        userPower: owned?.power ?? 0,
      };
    });
    const mapWidget: MapDraftWidgetPayload = {
      type: "map_draft_card",
      mapName: ev.mapName,
      mapImageUrl: ev.mapImageUrl,
      modeName: ev.modeName,
      modeIconUrl: ev.modeIconUrl,
      recommendedTeam: team,
      tacticalCallout: isFa
        ? `ترکیب پیشنهادی برای ${ev.mapName} بر اساس متای فعال ${ev.modeName}.`
        : `Recommended meta composition for ${ev.mapName} (${ev.modeName}).`,
    };
    widgets.push(mapWidget);
  }

  if (wantsCompare && roster.length >= 2) {
    const left = roster[0];
    const right = roster[1];
    const compareWidget: BrawlerCompareWidgetPayload = {
      type: "brawler_compare",
      left: {
        brawlerId: left.id,
        name: left.name,
        portraitUrl: left.portraitUrl,
        power: left.power,
        trophies: left.trophies,
        metaTier: tierByName.get(left.name.toLowerCase()) ?? "A",
      },
      right: {
        brawlerId: right.id,
        name: right.name,
        portraitUrl: right.portraitUrl,
        power: right.power,
        trophies: right.trophies,
        metaTier: tierByName.get(right.name.toLowerCase()) ?? "A",
      },
      winnerName: left.trophies >= right.trophies ? left.name : right.name,
      recommendation: isFa
        ? `${left.name} با ${left.trophies} کاپ و ${right.name} با ${right.trophies} کاپ برترین گزینه‌های اکانتت هستند.`
        : `${left.name} (${left.trophies}) vs ${right.name} (${right.trophies}) — top picks on your account.`,
    };
    widgets.push(compareWidget);
  }

  if ((wantsUpgrade || focusedBrawlerId || widgets.length === 0) && roster.length > 0) {
    const target = focusedBrawlerId
      ? roster.find((b) => b.id === focusedBrawlerId)
      : roster.filter((b) => b.power < 11).sort((a, b) => b.power - a.power || b.trophies - a.trophies)[0] ??
        roster[0];
    if (target) {
      const card: BrawlerCardWidgetPayload = {
        type: "brawler_card",
        brawlerId: target.id,
        name: target.name,
        portraitUrl: target.portraitUrl,
        power: target.power,
        trophies: target.trophies,
        highestTrophies: target.highestTrophies,
        priorityBadge: target.power < 11
          ? `P${target.power} -> 11`
          : (isFa ? "پاور ۱۱" : "MAXED P11"),
        recommendedBuild: {
          starPower: target.starPowers.find((s) => s.owned)?.name ?? target.starPowers[0]?.name ?? "-",
          gadget: target.gadgets.find((g) => g.owned)?.name ?? target.gadgets[0]?.name ?? "-",
          gears: target.gears.map((g) => g.name).slice(0, 2),
        },
        reason: isFa
          ? target.power < 11
            ? `نزدیک‌ترین گزینه ارزشمند برای مکس کردن در اکانتت با ${target.trophies} کاپ فعلی.`
            : `یکی از آماده‌ترین براولرهای مکس‌شده اکانتت با رکورد ${target.highestTrophies} کاپ.`
          : target.power < 11
          ? `High-value next upgrade currently at Power ${target.power} and ${target.trophies} trophies.`
          : `Ready Power 11 anchor with a ${target.highestTrophies} trophy peak.`,
      };
      widgets.push(card);
    }
  }

  if (widgets.length === 0 && battleStats) {
    widgets.push(battleStats);
  }
  return widgets.slice(0, 3);
}

function parseReplyAndWidgets(rawText: string): { text: string; rawWidgets: unknown[] } {
  let cleaned = rawText.trim();
  const blockRegex = /```(?:starriq_widgets|json)\s*([\s\S]*?)```/gi;
  let extractedWidgets: unknown[] = [];
  let match: RegExpExecArray | null;

  while ((match = blockRegex.exec(rawText)) !== null) {
    const candidate = match[1].trim();
    try {
      const parsed = JSON.parse(candidate);
      if (Array.isArray(parsed)) {
        extractedWidgets = parsed;
        cleaned = cleaned.replace(match[0], "").trim();
        break;
      } else if (parsed && typeof parsed === "object" && Array.isArray((parsed as Record<string, unknown>).widgets)) {
        extractedWidgets = (parsed as Record<string, unknown>).widgets as unknown[];
        if (typeof (parsed as Record<string, unknown>).reply === "string") {
          cleaned = ((parsed as Record<string, unknown>).reply as string).trim();
        } else {
          cleaned = cleaned.replace(match[0], "").trim();
        }
        break;
      }
    } catch {
      // Defensive fallback — ignore malformed JSON widget blocks without crashing
    }
  }

  // Handle pure JSON reply {"reply": "...", "widgets": [...]}
  if (extractedWidgets.length === 0 && cleaned.startsWith("{") && cleaned.endsWith("}")) {
    try {
      const parsed = JSON.parse(cleaned) as Record<string, unknown>;
      if (typeof parsed.reply === "string") {
        cleaned = parsed.reply.trim();
      }
      if (Array.isArray(parsed.widgets)) {
        extractedWidgets = parsed.widgets;
      }
    } catch {
      // Plain text fallback
    }
  }

  return { text: cleaned, rawWidgets: extractedWidgets };
}

function extractInlineBrawlerRefs(
  text: string,
  cdnBase?: string
): { cleanText: string; refs: BrawlerInlineRef[] } {
  const cdn = buildCdnUrls(cdnBase);
  const refs: BrawlerInlineRef[] = [];
  const seen = new Set<number>();
  const regex = /\[\[brawler:(\d+):([^:\]]+):(\d+)\]\]/g;

  const cleanText = text.replace(regex, (_, idStr: string, name: string, powerStr: string) => {
    const id = Number(idStr);
    const power = Number(powerStr);
    if (Number.isFinite(id) && !seen.has(id) && refs.length < 6) {
      seen.add(id);
      refs.push({
        id,
        name: name.trim(),
        power: Number.isFinite(power) ? power : 11,
        portraitUrl: cdn.brawlerBorderless(id),
      });
    }
    return `**${name.trim()}**`;
  });

  return { cleanText: cleanText.trim(), refs };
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
    throw new Error("MISSING_GEMINI_API_KEY");
  }

  const client = new GoogleGenAI({ apiKey });
  const cleanTag = sanitizePlayerTag(req.accountContext.tag);

  // Fetch real live context (profile, battlelog, active events, KV meta) in parallel!
  const [liveProfile, battleLog, activeEvents, kvMeta, executiveBrief] = await Promise.all([
    cleanTag ? fetchEnrichedPlayer(cleanTag, env, ctx).catch(() => null) : Promise.resolve(null),
    cleanTag ? fetchPlayerBattleLog(cleanTag, env, ctx).catch(() => [] as BattleLogEntry[]) : Promise.resolve([] as BattleLogEntry[]),
    fetchActiveEvents(env, ctx).catch(() => [] as ActiveEventItem[]),
    getKvMetaSnapshot(env),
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
        prestigeCount: liveProfile.prestige?.count ?? null,
        ownedBrawlers: liveProfile.ownedBrawlersCount,
        totalBrawlers: liveProfile.totalBrawlersInGame,
        power11Count: liveProfile.power11Count,
        hyperchargeCount: liveProfile.hyperchargeCount,
        brawlerRosterCompact: liveProfile.brawlers.slice(0, 50).map((b) => ({
          id: b.id,
          name: b.name,
          power: b.power,
          trophies: b.trophies,
          hc: b.hasHypercharge,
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

  const compactContext = buildCompressedAccountContext(effectiveContext);
  const metaDigest = kvMeta ? JSON.stringify(kvMeta.tiers) : null;
  const liveMapsDigest =
    activeEvents.length > 0
      ? JSON.stringify(
          activeEvents.slice(0, 6).map((e) => ({
            map: e.mapName,
            mode: e.modeName,
            topMeta: e.topMetaBrawlers.map((b) => ({ id: b.id, name: b.name, wr: b.winRate })),
          }))
        )
      : null;
  const battleDigest = battleStats ? JSON.stringify(battleStats) : null;

  const systemInstruction = buildSystemInstruction(
    req.locale,
    compactContext,
    metaDigest,
    liveMapsDigest,
    battleDigest,
    executiveBrief
  );

  const historyDigest = (req.history ?? [])
    .slice(-6)
    .map((h) => `${h.role === "user" ? "User" : "Coach"}: ${h.content.slice(0, 500)}`)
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

  // Keep only real-data & navigation tools (exclude fake resource vault sync unless explicitly needed)
  const activeTools = STARRIQ_TOOL_DECLARATIONS.filter(
    (t) => t.name !== "sync_tracked_resources"
  );

  let interaction = (await client.interactions.create({
    model,
    system_instruction: systemInstruction,
    input: userInput,
    tools: activeTools,
    generation_config: {
      temperature: 0.4,
      max_output_tokens: 1500,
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
      tools: activeTools,
      input: functionResults,
      generation_config: {
        temperature: 0.4,
        max_output_tokens: 1500,
      },
    })) as InteractionLike;
  }

  const rawText = collectTextFromInteraction(interaction);
  const { text: parsedReply, rawWidgets } = parseReplyAndWidgets(rawText);
  const { cleanText, refs } = extractInlineBrawlerRefs(parsedReply, env.BRAWLIFY_CDN_BASE);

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
      kvMeta?.tiers ?? null,
      req.accountContext.focusedBrawler?.id
    );
  }

  return {
    reply:
      cleanText ||
      (req.locale === "fa"
        ? "تحلیل زنده اکانت شما آماده شد. کارت‌های پایین را ببینید."
        : "Your live account analysis is ready below."),
    widgets,
    model,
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
    throw new Error("MISSING_GEMINI_API_KEY");
  }

  const client = new GoogleGenAI({ apiKey });
  const prompt =
    req.locale === "fa"
      ? "این اسکرین‌شات را بررسی کن و تنها مقادیر واقعی قابل مشاهده را استخراج کن."
      : "Inspect this Brawl Stars screenshot and extract only clearly visible values.";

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
    notes: typeof parsed.notes === "string" ? parsed.notes : "",
    model,
  };
}
