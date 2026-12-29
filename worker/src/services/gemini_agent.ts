import { GoogleGenAI } from "@google/genai";
import type {
  ActiveEventItem,
  AiChatRequest,
  AiChatResponse,
  BattleLogEntry,
  BrawlerInlineRef,
  ChatWidgetPayload,
  ClientAction,
  EnrichedPlayerProfile,
  NewsArticleItem,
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
import { analyzeBattleLogForensics } from "./battlelog_forensics.js";
import {
  buildCompressedAccountContext,
  type ProximityCandidate,
} from "./context_builder.js";
import { getLiveNewsFeed } from "./news_service.js";
import { getKvMetaSnapshot } from "./python_bridge.js";
import { executeStarriqTool, STARRIQ_TOOL_DECLARATIONS } from "../tools/definitions.js";

const DEFAULT_MODEL = "gemini-3.1-flash-lite";
const PUBLIC_ENGINE_NAME = "StarrIQ Tactical Core";

const FA_DIGITS_MAP = ["۰", "۱", "۲", "۳", "۴", "۵", "۶", "۷", "۸", "۹"];
function toFaNum(val: string | number): string {
  return String(val).replace(/\d/g, (d) => FA_DIGITS_MAP[Number(d)] ?? d);
}

const ACTION_LABELS_FA: Record<string, string> = {
  dashboard: "باز کردن خانه",
  stats: "آمار و نمودارها",
  export_studio: "استودیو گزارش و اشتراک",
  scam_shield: "سپر لینک و QR",
  brawlers: "لیست براولرها",
  maps: "مپ‌های فعال",
  starr_road: "براولر بلست",
  brawler_blast: "براولر بلست",
  trophy_road: "تروفی رود",
  fame: "مسیر فیم",
  records: "کارت رکوردها",
  prestige: "جزئیات پرستیژ",
  resources: "مدیریت منابع",
  club: "جزئیات کلاب",
  news: "اخبار و رویدادها",
  profile: "پروفایل بازیکن",
  settings: "تنظیمات برنامه",
};

function scrubProseRouteLeaks(text: string, locale: "fa" | "en"): string {
  // Replace raw snake_case identifiers ONLY outside [[...]] inline token brackets!
  const parts = text.split(/(\[\[[^\]]+\]\])/g);
  return parts
    .map((part) => {
      if (part.startsWith("[[") && part.endsWith("]]")) return part;
      let cleaned = part;
      if (locale === "fa") {
        for (const [k, label] of Object.entries(ACTION_LABELS_FA)) {
          if (k.includes("_")) {
            cleaned = cleaned.replace(new RegExp(`\\b${k}\\b`, "gi"), label);
          }
        }
        // Convert standalone P11 / P10 / P9 / P8 in Persian prose to natural Persian
        cleaned = cleaned.replace(/\bP(11|10|[1-9])\b/g, (_m, n) => `لول ${toFaNum(n)}`);
      }
      return cleaned;
    })
    .join("");
}

export function scrubWhiteLabelText(input: string, locale: "fa" | "en" = "fa"): string {
  const base = input
    .replace(/\bGemini(?:\s+[\d.]+\s*(?:Flash(?:-Lite)?|Pro|Ultra)?)?\b/gi, "StarrIQ")
    .replace(/\bGoogle\s*(?:AI|GenAI)?\b/gi, "StarrIQ")
    .replace(/\b(?:Anthropic|OpenAI|Claude|GPT-?\d*)\b/gi, "StarrIQ")
    .replace(/\bCloudflare(?:\s+Workers?)?\b/gi, "StarrIQ Cloud")
    .replace(/\b(?:Python|Rust)\s*(?:engine|ML|موتور)?\b/gi, "StarrIQ Core")
    .replace(/موتور\s*(?:Rust|راست|Python|پایتون)/gi, "هسته تاکتیکی StarrIQ")
    .replace(/\bLLM\b/gi, "StarrIQ")
    .replace(/AI-generated/gi, "StarrIQ")
    .replace(/`(\[\[[^\]]+\]\])`/g, "$1")
    .replace(/```(?:starriq_thinking|starriq_widgets|json)[\s\S]*?(?:```|$)/gi, "")
    .replace(/[\u200E\u200F\u061C\u202A-\u202E\u2066-\u2069\uFEFF]/g, "")
    .trim();
  return scrubProseRouteLeaks(base, locale);
}

function stripBannedGreetingsIfContinuation(text: string, hasHistory: boolean): string {
  if (!hasHistory) return text;
  return text
    .replace(/^(?:سلام(?:\s+حاجی|\s+دایی|\s+دوست\s+من|\s+فرمانده)?[!.,،\s]*)+/i, "")
    .replace(/^(?:درود[!.,،\s]*)+/i, "")
    .replace(/^(?:hey|hello|hi)(?:\s+there|\s+bro)?[!.,\s]+/i, "")
    .trim();
}

function buildPersonaSystemInstruction(
  locale: "fa" | "en",
  compactContextJson: string,
  ownedCount: number,
  totalInGame: number,
  power11Count: number,
  nearestToPrestige1: ProximityCandidate[],
  hasHistory: boolean,
  aiTone: "bro" | "balanced" | "concise",
  forensicsDigest: string,
  dislikedBrawlers: string[],
  metaDigest: string
): string {
  const toneGuide =
    locale === "fa"
      ? aiTone === "concise"
        ? "خیلی کوتاه، تند و تلگرافی حرف بزن. فقط عدد، واقعیت و راهکار مشخص بده."
        : aiTone === "balanced"
        ? "لحن دقیق، حرفه‌ای و در عین حال صمیمی و طبیعی ایرانی داشته باش؛ مثل تحلیلگر اختصاصی یک تیم esports. بدون تملق یا تکرار کلیشه."
        : "لحن طبیعی، تیزهوش، سرراست و رفیقی ایرانی داشته باش؛ انگار یه هم‌تیمی پرو کنار بازیکن نشسته. اگه تصمیم بازیکن اشتباهه، با عدد و منطق مستقیم بگو و فوراً جایگزین بهتر بده. از تکرار مصنوعی تکیه‌کلام‌هایی مثل «حاجی» یا «دایی» توی هر جمله خودداری کن."
      : aiTone === "concise"
      ? "Be ultra-concise, sharp, numbers-first."
      : aiTone === "balanced"
      ? "Be a sharp, natural esports analyst — clear, grounded, zero corporate fluff."
      : "Talk like a sharp, brutally honest pro gaming teammate — direct, witty, zero fluff.";

  const bannedPhrases =
    locale === "fa"
      ? "NEVER say: «سلام فرمانده»، «برای بهینه‌سازی منابعت»، «باید بگم که در حال حاضر»، «پیشنهاد می‌شود»، «کاربر گرامی»، «در ادامه به بررسی می‌پردازیم»، «به‌طور کلی»."
      : "NEVER say: 'Hello Commander', 'To optimize your resources', 'It is recommended', 'I must say', 'In general'.";

  const greetingRule = hasHistory
    ? "CRITICAL CONTINUITY RULE: History already exists in this thread! DO NOT greet (NO سلام / درود / hey / hi). Jump straight to answering!"
    : "Skip long intros; open immediately with the sharpest tactical insight.";

  const top3 = nearestToPrestige1
    .slice(0, 3)
    .map((c) => `${c.name} (Level ${c.power}${c.hc ? "+HC" : ""}, ${c.trophies}T, gap=${c.gapTo1000}T)`)
    .join(" | ");

  const powerLabelRule =
    locale === "fa"
      ? "POWER LABEL RULE: ALWAYS write Persian power labels («لول ۱۱», «لول ۱۰», «لول ۹», «لول ۸ و پایین‌تر») in prose and badges. NEVER write P11, P10, P9, or P8 in Persian replies!"
      : "Use standard power labels (P11, P10, P9, ≤P8).";

  return [
    "You are StarrIQ Tactical Core — an elite, proprietary Brawl Stars tactical OS.",
    toneGuide,
    bannedPhrases,
    greetingRule,
    powerLabelRule,
    "ADAPTIVE LENGTH: Casual/short prompt -> 1–3 punchy lines ONLY. Deep audit/strategy -> crisp sections + exact numbers + tools.",
    "STRICT RTL/BiDi & FORMATTING RULE: Write fluent Iranian Persian with natural half-space (ZWNJ). NEVER insert invisible directional marks (LRM/RLM/ALM). NEVER wrap inline tokens in backticks (`). Output them bare directly in sentences! Use clean plain prose without ### headings or walls of text.",
    "NO INTERNAL ROUTE KEY LEAKS: NEVER write raw English snake_case identifiers (like export_studio, scam_shield, trophy_road, brawler_blast) in prose! Always use clean Persian names inside both text and [[action:route|برچسب فارسی]] labels.",
    "STRICT WHITE-LABEL RULE: NEVER mention external AI models, providers, or stack terms.",
    "UPGRADE RECOMMENDATION RULE: Do NOT blindly recommend low-level (Level 7 or below) meta brawlers. Prioritize brawlers already close to Level 11 (Level 9/10), high personal trophy/battlelog usage, Hypercharge ownership, and Ranked roster gaps alongside meta strength.",
    "RECORDS vs PRESTIGE RULE: Records (Battle Card levels 0–12 & points) and Prestige (brawler milestones above 1,000 trophies: P1, P2, P3+) are two completely separate game systems. Never merge or confuse them.",
    "HONEST DATA RULE: Official API does NOT expose Skins inventory, Shop Offers, Account Creation Year, Record Level/Points, or exact Goal Minute. State honestly if asked for unavailable server data unless user synced it in Vault/Vision.",
    "",
    "ROSTER & PROXIMITY FACTS:",
    `- Player owns ${ownedCount}/${totalInGame} brawlers, with EXACTLY ${power11Count} at Level 11. NEVER mix owned count (${ownedCount}) with Level 11 count (${power11Count}).`,
    `- Top 3 closest to Prestige 1 (1,000T): ${top3 || "see JSON"}.`,
    ...(metaDigest ? [`- LIVE_META_SNAPSHOT: ${metaDigest}`] : []),
    ...(dislikedBrawlers.length > 0
      ? [`- DISLIKED BRAWLERS (DO NOT push unless asked): ${dislikedBrawlers.join(", ")}.`]
      : []),
    "",
    "INLINE TOKENS (NO BACKTICKS!):",
    locale === "fa" ? "- [[brawler:NAME|لول ۱۱|957]]" : "- [[brawler:NAME|P11|957]]",
    "- [[stat:LABEL|VALUE|DELTA]]",
    "- [[map:MAP_NAME|MODE]]",
    "- [[resource:coins|4500]] (ONLY when savedResources is non-null)",
    locale === "fa"
      ? "- [[action:ROUTE|برچسب تمیز فارسی]] (routes: dashboard, stats, export_studio, scam_shield, brawlers, maps, brawler_blast, trophy_road, fame, records, prestige, resources, club, news, profile, settings)"
      : "- [[action:ROUTE|Clean Label]] (routes: dashboard, stats, export_studio, scam_shield, brawlers, maps, brawler_blast, trophy_road, fame, records, prestige, resources, club, news, profile, settings)",
    "",
    "TOOL USAGE:",
    "- Use real tools when helpful (`get_active_maps_and_synergy`, `read_news_and_leaks`, `inspect_battlelog_deep`, `calculate_upgrade_roi`, `analyze_ranked_draft`, `evaluate_shop_offer`, `inspect_skin_vault`, `inspect_club_synergy`, `verify_supercell_link`, `propose_app_state_mutation`, `generate_daily_recap`, `navigate_in_app`).",
    "- When user tells you new resources, skins, creation year, export toggle, dislike/memory, or AI tone, ALWAYS call `propose_app_state_mutation` so they get a confirmation card!",
    "",
    `FORENSICS_25=${forensicsDigest}`,
    `ACCOUNT_CONTEXT=${compactContextJson}`,
  ].join("\n");
}

function hydrateInlineTokensAndRefs(
  text: string,
  liveProfile: EnrichedPlayerProfile | null,
  locale: "fa" | "en" = "fa"
): { text: string; refs: BrawlerInlineRef[] } {
  const refs: BrawlerInlineRef[] = [];
  const seen = new Set<number>();
  const rosterByName = new Map((liveProfile?.brawlers ?? []).map((b) => [b.name.toLowerCase(), b]));

  const clean = text
    .replace(/`(\[\[[^\]]+\]\])`/g, "$1")
    .replace(/\[\[brawler:([^|\]]+)\|([^|\]]+)\|?([^\]]*)\]\]/g, (raw, namePart) => {
      const real = rosterByName.get(String(namePart).trim().toLowerCase());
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
        const pwr = locale === "fa" ? `لول ${toFaNum(real.power)}` : `P${real.power}`;
        return `[[brawler:${real.name}|${pwr}|${real.trophies}]]`;
      }
      return raw;
    })
    .replace(/\[\[action:([^|\]]+)(?:\|([^\]]*))?\]\]/g, (_raw, routePart, labelPart) => {
      const route = String(routePart).trim();
      const rawLabel = String(labelPart ?? "").trim();
      if (
        locale === "fa" &&
        (!rawLabel ||
          rawLabel.toLowerCase() === route.toLowerCase() ||
          /^[a-z0-9_]+(?::\S+)?$/i.test(rawLabel))
      ) {
        const mapped = ACTION_LABELS_FA[route.toLowerCase().split(":")[0]] ?? "باز کردن بخش";
        return `[[action:${route}|${mapped}]]`;
      }
      return `[[action:${route}|${rawLabel || route}]]`;
    });
  return { text: clean.trim(), refs };
}

function stripDataUrlPrefix(base64: string): string {
  const idx = base64.indexOf(",");
  if (base64.startsWith("data:") && idx !== -1) return base64.slice(idx + 1).trim();
  return base64.trim();
}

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
        if (item.type === "text" && item.text) parts.push(item.text);
      }
    }
  }
  return parts.join("\n").trim();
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

async function runCoreOrchestration(
  req: AiChatRequest,
  env: WorkerBindings,
  ctx: WaitUntilContext,
  onThinking?: (step: string) => void
): Promise<AiChatResponse> {
  const apiKey = env.GEMINI_API_KEY?.trim();
  const model = (env.GEMINI_MODEL || DEFAULT_MODEL).trim();
  if (!apiKey) throw new Error("MISSING_AI_KEY");

  const client = new GoogleGenAI({ apiKey });
  const cleanTag = sanitizePlayerTag(req.accountContext.tag);
  const hasHistory = (req.history ?? []).length > 0;
  const aiTone = req.accountContext.personalMemory?.aiTone ?? "bro";
  const disliked = req.accountContext.personalMemory?.dislikedBrawlers ?? [];

  const [liveProfile, battleLog, activeEvents, kvMeta, newsFeed] = await Promise.all([
    cleanTag ? fetchEnrichedPlayer(cleanTag, env, ctx).catch(() => null) : Promise.resolve(null),
    cleanTag ? fetchPlayerBattleLog(cleanTag, env, ctx).catch(() => [] as BattleLogEntry[]) : Promise.resolve([] as BattleLogEntry[]),
    fetchActiveEvents(env, ctx).catch(() => [] as ActiveEventItem[]),
    getKvMetaSnapshot(env),
    getLiveNewsFeed(env, ctx).catch(() => ({ count: 0, updatedAt: "", items: [] as NewsArticleItem[], source: "unavailable" as const })),
  ]);

  const forensics = analyzeBattleLogForensics(
    req.accountContext.tag,
    battleLog,
    req.accountContext.timezoneOffsetMinutes ?? 210
  );

  const built = buildCompressedAccountContext(
    req.accountContext,
    liveProfile,
    activeEvents,
    battleLog,
    newsFeed.items
  );

  const metaDigest = kvMeta?.tiers
    ? Object.entries(kvMeta.tiers)
        .slice(0, 3)
        .map(([tier, names]) => `${tier}: ${names.slice(0, 5).join(", ")}`)
        .join(" | ")
    : "";

  const systemInstruction = buildPersonaSystemInstruction(
    req.locale,
    built.contextJson,
    built.ownedCount,
    built.totalInGame,
    built.power11Count,
    built.nearestToPrestige1,
    hasHistory,
    aiTone,
    JSON.stringify({
      wr: forensics.winRate,
      delta: forensics.netTrophyDelta,
      streak: forensics.currentStreak,
      starRate: forensics.starPlayerRate,
      avgPowerDiff: forensics.avgPowerDiff,
      avgTrophyDiff: forensics.avgTrophyDiff,
      peak: forensics.peakWindow?.labelEn ?? null,
      bleedMode: forensics.bleedingMode,
      counters: forensics.enemyCounters.slice(0, 3).map((e) => `${e.name}(${e.lossesAgainst}L)`),
    }),
    disliked,
    metaDigest
  );

  const historyDigest = (req.history ?? [])
    .slice(-14)
    .map((h) => `${h.role === "user" ? "User" : "StarrIQ"}: ${h.content.slice(0, 500)}`)
    .join("\n");

  const promptText = historyDigest
    ? `Conversation history (DO NOT GREET AGAIN):\n${historyDigest}\n\nLatest message:\n${req.message}`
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
  const collectedWidgets: ChatWidgetPayload[] = [];
  const thinkingSteps: string[] = [];

  let interaction = (await client.interactions.create({
    model,
    system_instruction: systemInstruction,
    input: userInput,
    tools: STARRIQ_TOOL_DECLARATIONS,
    generation_config: {
      temperature: 0.45,
      max_output_tokens: 1400,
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
        account: req.accountContext,
        liveProfile,
        battleLog,
        locale: req.locale,
      });
      toolEvents.push(outcome.event);
      if (outcome.thinkingStep && !thinkingSteps.includes(outcome.thinkingStep)) {
        thinkingSteps.push(outcome.thinkingStep);
        onThinking?.(outcome.thinkingStep);
      }
      if (outcome.widget) collectedWidgets.push(outcome.widget);
      if (outcome.clientAction) clientActions.push(outcome.clientAction);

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
        temperature: 0.45,
        max_output_tokens: 1400,
      },
    })) as InteractionLike;
  }

  let rawText = collectTextFromInteraction(interaction);
  rawText = scrubWhiteLabelText(rawText, req.locale);
  rawText = stripBannedGreetingsIfContinuation(rawText, hasHistory);
  const { text: finalReply, refs } = hydrateInlineTokensAndRefs(rawText, liveProfile, req.locale);

  // Only emit concise contextual widget automatically when query asks for daily grind ("الان چی بزنم")
  const q = req.message.toLowerCase();
  if (
    collectedWidgets.length === 0 &&
    (q.includes("الان چی بزنم") || q.includes("الان چی بازی") || q.includes("what should i play")) &&
    built.nearestToPrestige1.length > 0 &&
    activeEvents.length > 0
  ) {
    const top = built.nearestToPrestige1[0];
    const ev = activeEvents[0];
    collectedWidgets.push({
      type: "daily_grind_card",
      primaryTarget: {
        name: top.name,
        brawlerId: top.id,
        portraitUrl: buildCdnUrls(env.BRAWLIFY_CDN_BASE).brawlerBorderless(top.id),
        winsNeeded: Math.max(1, Math.ceil(top.gapTo1000 / 8)),
        note: req.locale === "fa"
          ? `فقط ${top.gapTo1000} کاپ تا ۱,۰۰۰ مونده`
          : `${top.gapTo1000} trophies left to 1,000`,
      },
      bestLiveMap: {
        mapName: ev.mapName,
        modeName: ev.modeName,
        reason: req.locale === "fa" ? "بهترین مچ فعلی با اکانتت" : "Strongest active rotation fit",
      },
      avoidMode: {
        modeName: forensics.bleedingMode ?? (req.locale === "fa" ? "سولو شوداون" : "Solo Showdown"),
        reason: req.locale === "fa" ? "ریسک باخت بالا در بازی‌های اخیرت" : "Highest recent loss concentration",
      },
    });
  }

  return {
    reply: finalReply || (req.locale === "fa" ? "آماده‌ام؛ سوالت را دقیق‌تر بگو تا با آمار واقعی بررسی کنم." : "Ready — ask anything specific to analyze against your live stats."),
    thinkingSteps,
    widgets: collectedWidgets.slice(0, 3),
    engine: PUBLIC_ENGINE_NAME,
    mode: toolEvents.length > 0 ? "agentic_tools" : "qa_analysis",
    toolEvents,
    clientActions,
    brawlerRefs: refs,
    interactionId: interaction.id,
  };
}

export async function runGeminiCoachChat(
  req: AiChatRequest,
  env: WorkerBindings,
  ctx: WaitUntilContext
): Promise<AiChatResponse> {
  return runCoreOrchestration(req, env, ctx);
}

export function runCoachChatStream(
  req: AiChatRequest,
  env: WorkerBindings,
  ctx: WaitUntilContext
): ReadableStream<Uint8Array> {
  const enc = new TextEncoder();
  return new ReadableStream<Uint8Array>({
    async start(controller) {
      const emit = (event: string, data: unknown) => {
        controller.enqueue(enc.encode(`event: ${event}\ndata: ${JSON.stringify(data)}\n\n`));
      };
      try {
        const result = await runCoreOrchestration(req, env, ctx, (step) => {
          emit("thinking", { step });
        });
        // Stream words cleanly without splitting [[...]] inline tokens!
        const chunks = result.reply.match(/\[\[[^\]]+\]\]|\S+\s*|\n/g) ?? [result.reply];
        for (const ch of chunks) {
          emit("token", { text: ch });
        }
        if (result.widgets.length > 0) {
          emit("widgets", { widgets: result.widgets, toolEvents: result.toolEvents, brawlerRefs: result.brawlerRefs });
        }
        emit("done", {
          engine: result.engine,
          mode: result.mode,
          thinkingSteps: result.thinkingSteps,
          clientActions: result.clientActions,
        });
      } catch {
        emit("token", {
          text: req.locale === "fa"
            ? "الان ارتباط با سرور برقرار نشد؛ یک لحظه دیگر دوباره تلاش کن."
            : "Could not reach StarrIQ right now. Please retry.",
        });
        emit("done", { engine: PUBLIC_ENGINE_NAME, mode: "qa_analysis", thinkingSteps: [] });
      } finally {
        controller.close();
      }
    },
  });
}

export async function runVisionSync(
  req: VisionSyncRequest,
  env: WorkerBindings
): Promise<VisionSyncResult> {
  const apiKey = env.GEMINI_API_KEY?.trim();
  const model = (env.GEMINI_MODEL || DEFAULT_MODEL).trim();
  if (!apiKey) throw new Error("MISSING_AI_KEY");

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
    notes: typeof parsed.notes === "string" ? scrubWhiteLabelText(parsed.notes, req.locale) : "",
    engine: PUBLIC_ENGINE_NAME,
  };
}
