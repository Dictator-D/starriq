import { z } from "zod";
import type {
  AccountContextSnapshot,
  AppLocale,
  BattleLogEntry,
  ChatWidgetPayload,
  ClientAction,
  EnrichedPlayerProfile,
  StateMutationItem,
  ToolEventRecord,
  WaitUntilContext,
  WorkerBindings,
} from "../types.js";
import {
  fetchActiveEvents,
  fetchClubDetails,
  fetchPlayerBattleLog,
  sanitizePlayerTag,
} from "../services/brawlstars.js";
import { analyzeBattleLogForensics } from "../services/battlelog_forensics.js";
import { scoreMapForRoster } from "../services/map_scoring_engine.js";
import {
  calculateUpgradeCost,
  evaluateShopOffer,
  resolveFameLevel,
} from "../services/game_constants_2026.js";
import { getLiveNewsFeed } from "../services/news_service.js";
import { inspectLinkSafely } from "../services/security_inspector.js";

export const VALID_APP_ROUTES = [
  "dashboard",
  "stats",
  "export_studio",
  "scam_shield",
  "brawlers",
  "maps",
  "starr_road",
  "brawler_blast",
  "trophy_road",
  "fame",
  "records",
  "prestige",
  "resources",
  "club",
  "news",
  "profile",
  "settings",
] as const;

export const STARRIQ_TOOL_DECLARATIONS = [
  {
    type: "function" as const,
    name: "get_active_maps_and_synergy",
    description:
      "Get active Brawl Stars maps scored against the player's actual owned roster using anti-meta-fixation geometry fitting.",
    parameters: {
      type: "object",
      properties: {
        modeFilter: { type: "string", description: "Optional game mode filter" },
      },
      required: [],
    },
  },
  {
    type: "function" as const,
    name: "read_news_and_leaks",
    description:
      "Read live Brawl Stars official news, balance shifts, Early Access releases, and community rumors/leaks.",
    parameters: {
      type: "object",
      properties: {
        category: {
          type: "string",
          enum: ["all", "official", "balance", "early_access", "rumor"],
          description: "News category filter",
        },
      },
      required: [],
    },
  },
  {
    type: "function" as const,
    name: "inspect_battlelog_deep",
    description:
      "Run deep forensic analysis on the player's last 25 battles: hourly win-rate windows, opponent/teammate power & trophy diff, Star Player rate, teammate chemistry, enemy counters, and tilt status.",
    parameters: {
      type: "object",
      properties: {
        limit: { type: "number", description: "Matches to inspect (default 25)" },
      },
      required: [],
    },
  },
  {
    type: "function" as const,
    name: "calculate_upgrade_roi",
    description:
      "Calculate exact 2026 Coins, Power Points, and Buffie upgrade cost vs the player's synced resources and ROI.",
    parameters: {
      type: "object",
      properties: {
        brawlerName: { type: "string", description: "Optional specific brawler name" },
        targetPower: { type: "number", description: "Target power level (default 11)" },
        includeHypercharge: { type: "boolean", description: "Include 5,000 Coin Hypercharge" },
        buffies: { type: "number", description: "Number of Buffies (0-3) at 1,000C + 2,000PP each" },
      },
      required: [],
    },
  },
  {
    type: "function" as const,
    name: "analyze_ranked_draft",
    description:
      "Recommend 2-3 owned counter-picks plus 1 trap warning for a Ranked map and enemy picks.",
    parameters: {
      type: "object",
      properties: {
        mapName: { type: "string", description: "Active or Ranked map name" },
        enemyBrawlers: {
          type: "array",
          items: { type: "string" },
          description: "1 to 3 enemy brawler names",
        },
      },
      required: ["mapName"],
    },
  },
  {
    type: "function" as const,
    name: "evaluate_shop_offer",
    description:
      "Evaluate a Brawl Stars shop offer using exact 2026 Gem ROI conversion baselines and return a Buy/Fair/Trap verdict.",
    parameters: {
      type: "object",
      properties: {
        priceGems: { type: "number", description: "Price in Gems" },
        coins: { type: "number" },
        powerPoints: { type: "number" },
        bling: { type: "number" },
        credits: { type: "number" },
        starrDrops: { type: "number" },
        mythicDrops: { type: "number" },
        legendaryDrops: { type: "number" },
        chaosDrops: { type: "number" },
        hypercharges: { type: "number" },
        buffies: { type: "number" },
        rareSkins: { type: "number" },
        superRareSkins: { type: "number" },
        epicSkins: { type: "number" },
        mythicSkins: { type: "number" },
        legendarySkins: { type: "number" },
        hyperchargeSkins: { type: "number" },
      },
      required: ["priceGems"],
    },
  },
  {
    type: "function" as const,
    name: "inspect_skin_vault",
    description:
      "Read the player's synced Cosmetics/Skin Vault counts and evaluate Bling vs Gem skin value.",
    parameters: {
      type: "object",
      properties: {
        query: { type: "string", description: "Optional rarity or skin question" },
      },
      required: [],
    },
  },
  {
    type: "function" as const,
    name: "inspect_club_synergy",
    description:
      "Fetch the player's real Brawl Stars club details and build 3-player event team synergy tips.",
    parameters: {
      type: "object",
      properties: {
        eventType: { type: "string", description: "Optional event like Mega Pig or Ranked Trio" },
      },
      required: [],
    },
  },
  {
    type: "function" as const,
    name: "verify_supercell_link",
    description:
      "Inspect a Brawl Stars or Supercell link/URL using the isolated Scam Shield to unmask redirects and check phishing flags.",
    parameters: {
      type: "object",
      properties: {
        url: { type: "string", description: "URL to inspect" },
      },
      required: ["url"],
    },
  },
  {
    type: "function" as const,
    name: "propose_app_state_mutation",
    description:
      "Propose updating user-controlled app state (resources, skin/cosmetic counts, creation year, Export Studio toggles, behavioral memory, or AI tone). NEVER claims it is already applied — returns a confirmation card for user approval.",
    parameters: {
      type: "object",
      properties: {
        title: { type: "string", description: "Short summary title of changes" },
        mutations: {
          type: "array",
          items: {
            type: "object",
            properties: {
              domain: {
                type: "string",
                enum: ["resources", "cosmetics", "profile", "export_toggle", "memory", "settings"],
              },
              key: {
                type: "string",
                description:
                  "e.g. coins, gems, powerPoints, bling, legendarySkins, epicSkins, accountCreationYear, showSkins, showCosmetics, dislikedBrawlers, pushGoal, aiTone",
              },
              value: { type: "string", description: "New value encoded as string (number/bool/text)" },
              label: { type: "string", description: "Human-readable change summary in user language" },
            },
            required: ["domain", "key", "value", "label"],
          },
        },
      },
      required: ["title", "mutations"],
    },
  },
  {
    type: "function" as const,
    name: "generate_daily_recap",
    description:
      "Generate a 24-hour performance recap card with delta, matches, win rate, Star Players, best map, and peak hour.",
    parameters: { type: "object", properties: {}, required: [] },
  },
  {
    type: "function" as const,
    name: "navigate_in_app",
    description: "Emit a clickable in-app navigation token button to open a specific screen.",
    parameters: {
      type: "object",
      properties: {
        route: { type: "string", enum: [...VALID_APP_ROUTES] },
        label: { type: "string", description: "Localized button label" },
      },
      required: ["route", "label"],
    },
  },
];

export interface ToolExecutionOutcome {
  result: Record<string, unknown>;
  event: ToolEventRecord;
  thinkingStep: string;
  widget?: ChatWidgetPayload;
  clientAction?: ClientAction;
}

const MutationSchema = z.object({
  title: z.string().min(1).max(120),
  mutations: z
    .array(
      z.object({
        domain: z.enum(["resources", "cosmetics", "profile", "export_toggle", "memory", "settings"]),
        key: z.string().min(1).max(60),
        value: z.union([z.string(), z.number(), z.boolean()]),
        label: z.string().min(1).max(120),
      })
    )
    .min(1)
    .max(10),
});

function parseTypedMutationVal(raw: string | number | boolean): string | number | boolean {
  if (typeof raw !== "string") return raw;
  const trimmed = raw.trim();
  if (trimmed.toLowerCase() === "true") return true;
  if (trimmed.toLowerCase() === "false") return false;
  const n = Number(trimmed.replace(/,/g, ""));
  if (Number.isFinite(n) && trimmed !== "") return n;
  return trimmed;
}

export async function executeStarriqTool(
  toolName: string,
  rawArgs: unknown,
  context: {
    env: WorkerBindings;
    ctx: WaitUntilContext;
    account: AccountContextSnapshot;
    liveProfile: EnrichedPlayerProfile | null;
    battleLog: BattleLogEntry[];
    locale: AppLocale;
  }
): Promise<ToolExecutionOutcome> {
  const isFa = context.locale === "fa";
  const args = (rawArgs && typeof rawArgs === "object" ? rawArgs : {}) as Record<string, unknown>;

  try {
    if (toolName === "get_active_maps_and_synergy") {
      const events = await fetchActiveEvents(context.env, context.ctx);
      const filter = typeof args.modeFilter === "string" ? args.modeFilter.trim().toLowerCase() : "";
      const list = (filter
        ? events.filter((e) => e.modeName.toLowerCase().includes(filter) || e.mapName.toLowerCase().includes(filter))
        : events
      ).slice(0, 4);
      const roster = context.liveProfile?.brawlers ?? [];
      const disliked = context.account.personalMemory?.dislikedBrawlers ?? [];
      const scored = list.map((e) => scoreMapForRoster(e, roster, context.battleLog, disliked));

      return {
        result: {
          maps: scored.map((s) => ({
            map: s.mapName,
            mode: s.modeName,
            archetype: isFa ? s.archetypeLabelFa : s.archetypeLabelEn,
            topPicks: s.picks.slice(0, 3).map((p) => `${p.name} (P${p.power}, score=${p.compositeScore})`),
            avoid: isFa ? s.avoidTipFa : s.avoidTipEn,
          })),
        },
        thinkingStep: isFa
          ? `تطبیق ${scored.length} مپ فعال با نوع مپ و براولرهای واقعی اکانت...`
          : `Scoring ${scored.length} active maps against your owned roster...`,
        event: {
          tool: toolName,
          status: "completed",
          labelFa: "تحلیل هوشمند مپ‌های فعال",
          labelEn: "Scored active maps",
          summary: `${scored.length} maps`,
        },
      };
    }

    if (toolName === "read_news_and_leaks") {
      const cat = typeof args.category === "string" && args.category !== "all" ? args.category : undefined;
      const feed = await getLiveNewsFeed(context.env, context.ctx, cat);
      return {
        result: {
          source: feed.source,
          count: feed.items.length,
          articles: feed.items.slice(0, 6).map((n) => ({
            category: n.category,
            source: n.sourceName,
            title: isFa ? n.titleFa : n.title,
            summary: isFa ? n.summaryFa : n.summary,
          })),
        },
        thinkingStep: isFa
          ? `بررسی فید زنده اخبار، بالانس و لیک‌های سیزن (${feed.items.length} مورد)...`
          : `Checking live news & leak feeds (${feed.items.length} items)...`,
        event: {
          tool: toolName,
          status: "completed",
          labelFa: "بررسی اخبار و لیک‌های زنده",
          labelEn: "Read live news & leaks",
          summary: `${feed.items.length} items`,
        },
      };
    }

    if (toolName === "inspect_battlelog_deep") {
      const tag = sanitizePlayerTag(context.account.tag) ?? "";
      const log = context.battleLog.length > 0
        ? context.battleLog
        : tag
        ? await fetchPlayerBattleLog(tag, context.env, context.ctx).catch(() => [])
        : [];
      const f = analyzeBattleLogForensics(
        context.account.tag,
        log,
        context.account.timezoneOffsetMinutes ?? 210
      );
      const widget: ChatWidgetPayload = {
        type: "battlelog_roast_card",
        winRate: f.winRate,
        streak: f.currentStreak,
        avgPowerDiff: f.avgPowerDiff,
        avgTrophyDiff: f.avgTrophyDiff,
        starPlayerRate: f.starPlayerRate,
        peakWindow: f.peakWindow ? (isFa ? f.peakWindow.labelFa : f.peakWindow.labelEn) : "-",
        bleedingMode: f.bleedingMode ?? "-",
        roastLine: isFa ? f.summaryLineFa : f.summaryLineEn,
      };
      return {
        result: { forensics: f },
        thinkingStep: isFa
          ? `کالبدشکافی ${f.matchesAnalyzed} بازی اخیر (ساعت اوج، اختلاف پاور، استار پلیر و هم‌تیمی‌ها)...`
          : `Auditing ${f.matchesAnalyzed} recent matches (hourly WR, matchmaking diff, Star Player)...`,
        widget,
        event: {
          tool: toolName,
          status: "completed",
          labelFa: "کالبدشکافی بتل‌لاگ اخیر",
          labelEn: "Deep battlelog forensics",
          summary: `${f.winRate}% WR • ${f.tiltRisk}`,
        },
      };
    }

    if (toolName === "calculate_upgrade_roi") {
      const roster = context.liveProfile?.brawlers ?? [];
      const bName = typeof args.brawlerName === "string" ? args.brawlerName.trim().toLowerCase() : "";
      const targetPower = Math.max(2, Math.min(11, Number(args.targetPower ?? 11)));
      const includeHc = Boolean(args.includeHypercharge);
      const buffies = Number(args.buffies ?? 0);
      const res = context.account.resources;

      const targets = bName
        ? roster.filter((b) => b.name.toLowerCase().includes(bName)).slice(0, 1)
        : roster
            .filter((b) => b.power < 11)
            .sort((a, b) => b.power - a.power || b.trophies - a.trophies)
            .slice(0, 4);

      const costs = targets.map((b) => {
        const c = calculateUpgradeCost(b.power, targetPower, {
          hypercharge: includeHc && !b.hasHypercharge,
          buffies,
        });
        return {
          name: b.name,
          fromPower: b.power,
          toPower: targetPower,
          trophies: b.trophies,
          coins: c.coins,
          powerPoints: c.powerPoints,
          breakdown: c.breakdown,
          affordableNow:
            res && (res.coins > 0 || res.powerPoints > 0)
              ? res.coins >= c.coins && res.powerPoints >= c.powerPoints
              : null,
        };
      });

      return {
        result: {
          syncedResources: res ?? null,
          upgradeOptions: costs,
          fameInfo: context.liveProfile?.fame
            ? resolveFameLevel(context.liveProfile.fame.tier, context.liveProfile.fame.points)
            : null,
        },
        thinkingStep: isFa
          ? "محاسبه هزینه واقعی آپگرید (سکه، پاورپوینت و Buffie) روی منابع اکانت..."
          : "Computing exact Coins, Power Points & Buffie upgrade costs...",
        event: {
          tool: toolName,
          status: "completed",
          labelFa: "محاسبه ROI آپگرید",
          labelEn: "Calculated upgrade ROI",
          summary: `${costs.length} option(s)`,
        },
      };
    }

    if (toolName === "analyze_ranked_draft") {
      const mapName = String(args.mapName ?? "Active Map");
      const enemies = Array.isArray(args.enemyBrawlers)
        ? args.enemyBrawlers.map((x) => String(x)).slice(0, 3)
        : [];
      const events = await fetchActiveEvents(context.env, context.ctx);
      const matched =
        events.find((e) => e.mapName.toLowerCase().includes(mapName.toLowerCase())) ?? events[0];
      const roster = context.liveProfile?.brawlers ?? [];
      const analysis = matched
        ? scoreMapForRoster(matched, roster, context.battleLog, context.account.personalMemory?.dislikedBrawlers ?? [])
        : null;
      const topCounters = (analysis?.picks ?? []).slice(0, 3);
      const trapPick = roster.find((b) =>
        analysis?.archetype === "open_sniper"
          ? ["BULL", "EL PRIMO", "EDGAR", "DOUG"].includes(b.name.toUpperCase())
          : ["PIPER", "MANDY"].includes(b.name.toUpperCase())
      );

      const widget: ChatWidgetPayload = {
        type: "draft_card",
        mapName: matched?.mapName ?? mapName,
        enemies,
        counters: topCounters.map((c) => ({
          brawlerId: c.brawlerId,
          name: c.name,
          portraitUrl: c.portraitUrl,
          power: c.power,
          hasHypercharge: c.hasHypercharge,
          reason: isFa ? c.reasonFa : c.reasonEn,
        })),
        trapWarning: {
          name: trapPick?.name ?? (isFa ? "تانک کوتاه‌برد" : "Low-range tank"),
          reason: analysis
            ? isFa
              ? analysis.avoidTipFa
              : analysis.avoidTipEn
            : isFa
            ? "در برابر این ترکیب سریع کانتر می‌شه."
            : "Hard-countered by enemy range/control.",
        },
      };

      return {
        result: { draft: widget },
        thinkingStep: isFa
          ? `چیدمان درفت ضد ${enemies.join("، ") || "حریف"} روی مپ ${widget.mapName}...`
          : `Building counter-picks for ${widget.mapName}...`,
        widget,
        event: {
          tool: toolName,
          status: "completed",
          labelFa: "تحلیل درفت رنکد",
          labelEn: "Ranked draft counters",
          summary: widget.mapName,
        },
      };
    }

    if (toolName === "evaluate_shop_offer") {
      const evalRes = evaluateShopOffer(
        {
          coins: Number(args.coins ?? 0),
          powerPoints: Number(args.powerPoints ?? 0),
          bling: Number(args.bling ?? 0),
          credits: Number(args.credits ?? 0),
          starrDrops: Number(args.starrDrops ?? 0),
          mythicDrops: Number(args.mythicDrops ?? 0),
          legendaryDrops: Number(args.legendaryDrops ?? 0),
          chaosDrops: Number(args.chaosDrops ?? 0),
          hypercharges: Number(args.hypercharges ?? 0),
          buffies: Number(args.buffies ?? 0),
          rareSkins: Number(args.rareSkins ?? 0),
          superRareSkins: Number(args.superRareSkins ?? 0),
          epicSkins: Number(args.epicSkins ?? 0),
          mythicSkins: Number(args.mythicSkins ?? 0),
          legendarySkins: Number(args.legendarySkins ?? 0),
          hyperchargeSkins: Number(args.hyperchargeSkins ?? 0),
        },
        Number(args.priceGems ?? 1)
      );
      const widget: ChatWidgetPayload = {
        type: "shop_verdict_card",
        priceGems: evalRes.effectivePriceGems,
        estimatedGemValue: evalRes.totalGemValue,
        multiplier: evalRes.valueMultiplier,
        verdictCode: evalRes.verdictCode,
        verdictLabel: isFa ? evalRes.verdictFa : evalRes.verdictEn,
        itemsSummary: evalRes.itemsSummary,
      };
      return {
        result: { evaluation: evalRes },
        thinkingStep: isFa
          ? `محاسبه ارزش واقعی آفر شاپ (${evalRes.valueMultiplier}x برابر قیمت جم)...`
          : `Calculating exact Gem ROI multiplier (${evalRes.valueMultiplier}x)...`,
        widget,
        event: {
          tool: toolName,
          status: "completed",
          labelFa: "بررسی ارزش آفر شاپ",
          labelEn: "Evaluated shop offer",
          summary: `${evalRes.valueMultiplier}x (${evalRes.verdictCode})`,
        },
      };
    }

    if (toolName === "inspect_skin_vault") {
      return {
        result: {
          cosmetics: context.account.cosmetics ?? null,
          blingAvailable: context.account.resources?.bling ?? 0,
          gemsAvailable: context.account.resources?.gems ?? 0,
          note: "1 Gem = 33 Bling baseline. Prefer Bling for Rare/Super Rare/Epic skins instead of spending Gems.",
        },
        thinkingStep: isFa
          ? "بررسی صندوق اسکین‌ها، تزئینات و نسبت Bling به Gem..."
          : "Inspecting Cosmetics Vault and Bling vs Gem efficiency...",
        event: {
          tool: toolName,
          status: "completed",
          labelFa: "بررسی صندوق اسکین‌ها",
          labelEn: "Inspected Skin Vault",
          summary: context.account.cosmetics ? "synced" : "empty",
        },
      };
    }

    if (toolName === "inspect_club_synergy") {
      const clubTagRaw = context.liveProfile?.club?.tag ?? context.account.clubTag ?? "";
      const cleanClub = sanitizePlayerTag(clubTagRaw);
      if (!cleanClub) {
        return {
          result: { inClub: false },
          thinkingStep: isFa ? "بررسی عضویت کلاب بازیکن..." : "Checking club membership...",
          event: {
            tool: toolName,
            status: "completed",
            labelFa: "وضعیت کلاب",
            labelEn: "Club status",
            summary: "no_club",
          },
        };
      }
      const club = await fetchClubDetails(cleanClub, context.env, context.ctx);
      return {
        result: {
          inClub: true,
          club: {
            name: club.name,
            tag: club.tag,
            trophies: club.trophies,
            members: `${club.memberCount}/${club.maxMembers}`,
            topMembers: club.topMembers.slice(0, 4).map((m) => `${m.name} (${m.trophies}T)`),
          },
        },
        thinkingStep: isFa
          ? `دریافت اطلاعات زنده کلاب ${club.name} (${club.memberCount}/30 عضو)...`
          : `Loaded live club data for ${club.name}...`,
        event: {
          tool: toolName,
          status: "completed",
          labelFa: "بررسی هم‌افزایی کلاب",
          labelEn: "Checked club synergy",
          summary: `${club.name} (${club.memberCount}/30)`,
        },
      };
    }

    if (toolName === "verify_supercell_link") {
      const url = String(args.url ?? "").trim();
      const verdict = await inspectLinkSafely(url);
      return {
        result: { inspection: verdict },
        thinkingStep: isFa
          ? `اسکن ایزوله لینک در سپر امنیتی (${verdict.badgeFa})...`
          : `Scanning link in isolated Scam Shield (${verdict.verdict})...`,
        event: {
          tool: toolName,
          status: "completed",
          labelFa: "اسکن امنیتی لینک",
          labelEn: "Scanned link security",
          summary: verdict.verdict,
        },
      };
    }

    if (toolName === "propose_app_state_mutation") {
      const parsed = MutationSchema.parse(rawArgs);
      const normalizedMutations: StateMutationItem[] = parsed.mutations.map((m) => ({
        domain: m.domain,
        key: m.key,
        value: parseTypedMutationVal(m.value),
        label: m.label,
      }));
      const widget: ChatWidgetPayload = {
        type: "state_mutation_card",
        title: parsed.title,
        mutations: normalizedMutations,
      };
      return {
        result: { proposed: true, count: normalizedMutations.length },
        thinkingStep: isFa
          ? `آماده‌سازی کارت تأیید برای ${normalizedMutations.length} تغییر در برنامه...`
          : `Preparing confirmation card for ${normalizedMutations.length} app change(s)...`,
        widget,
        event: {
          tool: toolName,
          status: "completed",
          labelFa: "پیشنهاد به‌روزرسانی اپ",
          labelEn: "Proposed state update",
          summary: `${normalizedMutations.length} changes`,
        },
      };
    }

    if (toolName === "generate_daily_recap") {
      const tag = sanitizePlayerTag(context.account.tag) ?? "";
      const log = context.battleLog.length > 0
        ? context.battleLog
        : tag
        ? await fetchPlayerBattleLog(tag, context.env, context.ctx).catch(() => [])
        : [];
      const f = analyzeBattleLogForensics(
        context.account.tag,
        log,
        context.account.timezoneOffsetMinutes ?? 210
      );
      const d = f.last24h;
      const wr24 = d.wins + d.losses > 0 ? Number(((d.wins / (d.wins + d.losses)) * 100).toFixed(1)) : f.winRate;
      const widget: ChatWidgetPayload = {
        type: "daily_recap_card",
        trophyDelta24h: d.matches > 0 ? d.trophyDelta : f.netTrophyDelta,
        matches24h: d.matches > 0 ? d.matches : f.matchesAnalyzed,
        wins24h: d.matches > 0 ? d.wins : f.wins,
        losses24h: d.matches > 0 ? d.losses : f.losses,
        winRate24h: wr24,
        starPlayerCount: d.matches > 0 ? d.starPlayers : f.starPlayerCount,
        bestMap: d.bestMap ?? (log[0]?.mapName || "-"),
        peakHourLabel: f.peakWindow ? (isFa ? f.peakWindow.labelFa : f.peakWindow.labelEn) : "-",
        verdict: isFa
          ? wr24 >= 58
            ? "امروز فرمت عالی بوده، همینو ادامه بده!"
            : wr24 >= 45
            ? "روز متعادل بود؛ روی مودهای قویت تمرکز کن."
            : "امروز یکم تیلت خوردی؛ فردا با ذهن تازه بیا."
          : wr24 >= 58
          ? "Solid grind today — keep that tempo!"
          : wr24 >= 45
          ? "Balanced session — double down on your best mode."
          : "Rough session — reset and come back sharp tomorrow.",
      };
      return {
        result: { recap: widget },
        thinkingStep: isFa
          ? "جمع‌بندی عملکرد ۲۴ ساعت اخیر و ساخت کارت گزارش روزانه..."
          : "Compiling 24-hour performance recap card...",
        widget,
        event: {
          tool: toolName,
          status: "completed",
          labelFa: "ساخت گزارش روزانه",
          labelEn: "Built daily recap",
          summary: `${widget.trophyDelta24h >= 0 ? "+" : ""}${widget.trophyDelta24h}T`,
        },
      };
    }

    if (toolName === "navigate_in_app") {
      const route = String(args.route ?? "dashboard");
      const label = String(args.label ?? route);
      return {
        result: { token: `[[action:${route}|${label}]]` },
        thinkingStep: isFa ? `آماده‌سازی میانبر مستقیم به ${label}...` : `Linking directly to ${label}...`,
        clientAction: { type: "navigate", payload: { route } },
        event: {
          tool: toolName,
          status: "completed",
          labelFa: `میانبر ${label}`,
          labelEn: `Link to ${label}`,
          summary: route,
        },
      };
    }

    return {
      result: { error: `Unknown tool: ${toolName}` },
      thinkingStep: isFa ? "بررسی ابزار..." : "Checking tool...",
      event: { tool: toolName, status: "error", labelFa: "ابزار ناشناخته", labelEn: "Unknown tool", summary: toolName },
    };
  } catch (err) {
    const msg = err instanceof Error ? err.message : String(err);
    return {
      result: { error: msg },
      thinkingStep: isFa ? "دریافت داده جایگزین..." : "Using fallback telemetry...",
      event: { tool: toolName, status: "error", labelFa: "خطای ابزار", labelEn: "Tool error", summary: msg.slice(0, 80) },
    };
  }
}
