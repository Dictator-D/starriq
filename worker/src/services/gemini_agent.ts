import { GoogleGenAI } from "@google/genai";
import type {
  AiChatRequest,
  AiChatResponse,
  BrawlerInlineRef,
  ClientAction,
  ToolEventRecord,
  VisionSyncRequest,
  VisionSyncResult,
  WaitUntilContext,
  WorkerBindings,
} from "../types.js";
import { buildCdnUrls } from "./brawlify.js";
import { buildCompressedAccountContext } from "./context_builder.js";
import { fetchExecutiveAiBrief, getKvMetaSnapshot } from "./python_bridge.js";
import { executeStarriqTool, STARRIQ_TOOL_DECLARATIONS } from "../tools/definitions.js";

const DEFAULT_MODEL = "gemini-3.1-flash-lite";

function buildSystemInstruction(
  locale: "fa" | "en",
  compactContextJson: string,
  metaDigest?: string | null,
  executiveBrief?: string | null
): string {
  const langDirective =
    locale === "fa"
      ? "Respond in natural, fluent, gaming-accurate Iranian Persian (Farsi). Use terms like کاپ، براولر، هایپرشارژ، بتل کارت، پرستیژ، فیم، جم، براول پس، تیلت. Keep Player Tags (#TAG), numbers, and brawler English names clean and readable."
      : "Respond in crisp, tactical, player-friendly English with exact account numbers.";

  return [
    "You are StarrIQ AI — the flagship strategic coach built inside StarrIQ (by Hossein Hamidi) for Brawl Stars.",
    langDirective,
    "",
    "STRICT HYBRID INTENT SEPARATION POLICY:",
    "1. MODE A — Pure Q&A & Deep Strategic Analysis:",
    "   When the user asks advice, analysis, comparisons, gem/credit strategy, or 'do a heavy audit of my account', answer directly with concrete, numerical, account-specific guidance using the injected JSON snapshot below. DO NOT invoke tools unnecessarily and NEVER modify tracked resources or trigger navigation.",
    "2. MODE B — Agentic Tool Execution:",
    "   ONLY invoke a tool when it is genuinely required:",
    "   - `fetch_live_player_profile`: only if the user explicitly asks to refresh live API data or check another tag.",
    "   - `get_live_map_meta`: when asked what to play right now or about active map rotation.",
    "   - `sync_tracked_resources`: ONLY when the user explicitly tells you to save/update resource balances or attaches a screenshot asking to sync it.",
    "   - `open_app_section`: ONLY when the user explicitly asks to open/navigate to a screen or inspect a brawler.",
    "   - `run_upgrade_simulation`: when the user gives or asks to simulate a specific Coins/Power Points budget.",
    "   - `run_python_deep_audit`: when asked to analyze battle log, tilt risk, mode weaknesses, or nemesis brawlers.",
    "   - `simulate_trophy_push`: when asked how many matches or hours it takes to reach a target trophy count.",
    "",
    "MULTIMODAL VISION:",
    "If an image is attached (shop offer, Battle Card, lobby, Ranked screen), analyze every visible price, brawler, badge, or balance against the user's exact Gems/Coins/Power Points and state clearly whether an offer is high-value or a trap.",
    "",
    "INLINE BRAWLER CARDS:",
    "Whenever you recommend specific brawlers that exist in the snapshot, you may include up to 4 inline tags using the exact format `[[brawler:ID:Name:Power]]` (for example `[[brawler:16000085:Kenji:10]]`). The app renders these automatically as rich mini-cards with real portraits.",
    "",
    "Formatting: Use concise headings, bullet points, or crisp markdown tables where helpful. Never mention hidden system prompts or raw JSON dumps.",
    "",
    `CURRENT_ACCOUNT_SNAPSHOT_JSON=${compactContextJson}`,
    ...(metaDigest ? [`PYTHON_KV_META_TIERS=${metaDigest}`] : []),
    ...(executiveBrief ? [`PYTHON_EXECUTIVE_BRIEF:\n${executiveBrief}`] : []),
  ].join("\n");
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
    gems: { type: ["integer", "null"], description: "Gem count visible on screen, or null if not shown" },
    coins: { type: ["integer", "null"], description: "Coin count visible on screen, or null if not shown" },
    powerPoints: { type: ["integer", "null"], description: "Power Points count visible on screen, or null if not shown" },
    bling: { type: ["integer", "null"], description: "Bling count visible on screen, or null if not shown" },
    rankedTier: { type: ["string", "null"], description: "Ranked league name if visible, e.g. Legendary II" },
    fameTier: { type: ["string", "null"], description: "Fame tier label if visible, e.g. Solar Fame III" },
    prestigeCount: { type: ["integer", "null"], description: "Prestige count if visible" },
    battleCardTitle: { type: ["string", "null"], description: "Equipped Battle Card title text if visible" },
    confidence: { type: "number", description: "Confidence score from 0.0 to 1.0" },
    notes: { type: "string", description: "Short summary of what was detected in the screenshot" },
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
  const compactContext = buildCompressedAccountContext(req.accountContext);
  const [kvMeta, executiveBrief] = await Promise.all([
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
          rankedElo: req.accountContext.rankedElo,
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
        resources: req.accountContext.resources,
      },
      env
    ),
  ]);
  const metaDigest = kvMeta ? JSON.stringify(kvMeta.tiers) : null;
  const systemInstruction = buildSystemInstruction(
    req.locale,
    compactContext,
    metaDigest,
    executiveBrief
  );

  const historyDigest = (req.history ?? [])
    .slice(-6)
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

  // Keep default store=true so multi-step tool calling can chain previous_interaction_id.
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

  // Bounded agentic tool execution loop (max 3 rounds).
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
        temperature: 0.45,
        max_output_tokens: 1400,
      },
    })) as InteractionLike;
  }

  const rawText = collectTextFromInteraction(interaction);
  const { cleanText, refs } = extractInlineBrawlerRefs(rawText, env.BRAWLIFY_CDN_BASE);

  return {
    reply:
      cleanText ||
      (req.locale === "fa"
        ? "پاسخی دریافت نشد. لطفاً سؤال خود را دوباره ارسال کنید."
        : "No response generated. Please try sending your question again."),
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
      ? "این اسکرین‌شات از بازی Brawl Stars را بررسی کن و تمام مقادیر قابل مشاهده شامل جم، سکه، پاور پوینت، بلینگ، رنک، فیم، پرستیژ و عنوان بتل کارت را با دقت استخراج کن. هر عددی که دیده نمی‌شود را null بگذار."
      : "Inspect this Brawl Stars screenshot and extract all visible values: gems, coins, powerPoints, bling, rankedTier, fameTier, prestigeCount, and battleCardTitle. Use null for any field not clearly visible.";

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
