import { z } from "zod";
import type {
  AccountContextSnapshot,
  AppLocale,
  ClientAction,
  ToolEventRecord,
  WaitUntilContext,
  WorkerBindings,
} from "../types.js";
import {
  fetchActiveEvents,
  fetchEnrichedPlayer,
  fetchPlayerBattleLog,
  sanitizePlayerTag,
} from "../services/brawlstars.js";
import {
  runDeepAnalyticsWithFallback,
  runPushForecastWithFallback,
} from "../services/python_bridge.js";

export const VALID_APP_ROUTES = [
  "dashboard",
  "brawlers",
  "maps",
  "trophy_road",
  "starr_road",
  "fame",
  "resources",
  "news",
  "profile",
  "settings",
] as const;

export const STARRIQ_TOOL_DECLARATIONS = [
  {
    type: "function" as const,
    name: "fetch_live_player_profile",
    description:
      "Fetch the latest live Brawl Stars player stats. ONLY call when the user explicitly asks to refresh latest live trophies or inspect another player tag.",
    parameters: {
      type: "object",
      properties: {
        player_tag: {
          type: "string",
          description: "Brawl Stars player tag, e.g. #TAG",
        },
      },
      required: ["player_tag"],
    },
  },
  {
    type: "function" as const,
    name: "get_live_map_meta",
    description:
      "Fetch currently active Brawl Stars maps, timers, and top brawlers. Call when the user asks what to play right now or asks about active map rotation.",
    parameters: {
      type: "object",
      properties: {
        mode_or_map: {
          type: "string",
          description: "Optional filter by game mode or map name.",
        },
      },
      required: [],
    },
  },
  {
    type: "function" as const,
    name: "open_app_section",
    description:
      "Emit a navigation action inside the StarrIQ app. ONLY call when the user explicitly asks to navigate to a screen or open a specific brawler or map.",
    parameters: {
      type: "object",
      properties: {
        route: {
          type: "string",
          enum: [...VALID_APP_ROUTES],
          description: "Target screen route identifier.",
        },
        brawler_id: {
          type: "number",
          description: "Optional numeric brawler ID when opening a brawler detail sheet.",
        },
        map_id: {
          type: "number",
          description: "Optional numeric map ID when opening a map detail sheet.",
        },
      },
      required: ["route"],
    },
  },
  {
    type: "function" as const,
    name: "run_upgrade_simulation",
    description:
      "Simulate exactly which non-maxed brawlers the player can upgrade to Power 11 within a specified Coins and Power Points budget.",
    parameters: {
      type: "object",
      properties: {
        coins_budget: { type: "number", description: "Coins budget to spend (0 to 500000)" },
        pp_budget: { type: "number", description: "Power Points budget to spend (0 to 250000)" },
      },
      required: ["coins_budget", "pp_budget"],
    },
  },
  {
    type: "function" as const,
    name: "run_battle_audit",
    description:
      "Analyze the player's recent Battle Log (tilt risk, streak momentum, mode mastery, nemesis brawlers, and counter-picks from owned Power 11 brawlers).",
    parameters: {
      type: "object",
      properties: {
        player_tag: {
          type: "string",
          description: "Brawl Stars player tag",
        },
      },
      required: ["player_tag"],
    },
  },
  {
    type: "function" as const,
    name: "simulate_trophy_push",
    description:
      "Estimate matches and time needed to reach a target trophy milestone plus top high-velocity brawlers.",
    parameters: {
      type: "object",
      properties: {
        target_trophies: {
          type: "number",
          description: "Target trophy milestone (e.g. 85000, 90000, 100000)",
        },
      },
      required: ["target_trophies"],
    },
  },
];

const FetchPlayerSchema = z.object({
  player_tag: z.string().min(3).max(20),
});

const MapMetaSchema = z.object({
  mode_or_map: z.string().max(60).optional(),
});

const OpenSectionSchema = z.object({
  route: z.enum(VALID_APP_ROUTES),
  brawler_id: z.number().int().min(16000000).max(17000000).optional(),
  map_id: z.number().int().min(1).optional(),
});

const UpgradeSimSchema = z.object({
  coins_budget: z.number().int().min(0).max(500_000),
  pp_budget: z.number().int().min(0).max(250_000),
});

const COINS_BY_LEVEL: Record<number, number> = {
  1: 0, 2: 20, 3: 55, 4: 130, 5: 270, 6: 560, 7: 1040, 8: 1840, 9: 3090, 10: 4965, 11: 7765,
};
const PP_BY_LEVEL: Record<number, number> = {
  1: 0, 2: 20, 3: 50, 4: 100, 5: 180, 6: 310, 7: 520, 8: 860, 9: 1410, 10: 2300, 11: 3740,
};

export interface ToolExecutionOutcome {
  result: Record<string, unknown>;
  event: ToolEventRecord;
  clientAction?: ClientAction;
}

export async function executeStarriqTool(
  toolName: string,
  rawArgs: unknown,
  context: {
    env: WorkerBindings;
    ctx: WaitUntilContext;
    account: AccountContextSnapshot;
    locale: AppLocale;
  }
): Promise<ToolExecutionOutcome> {
  try {
    if (toolName === "fetch_live_player_profile") {
      const parsed = FetchPlayerSchema.parse(rawArgs);
      const tag = sanitizePlayerTag(parsed.player_tag);
      if (!tag) {
        return {
          result: { error: "Invalid Brawl Stars player tag format." },
          event: {
            tool: toolName,
            status: "error",
            labelFa: "تگ بازیکن نامعتبر بود",
            labelEn: "Invalid player tag",
            summary: parsed.player_tag,
          },
        };
      }
      const profile = await fetchEnrichedPlayer(tag, context.env, context.ctx);
      return {
        result: {
          tag: profile.tag,
          name: profile.name,
          trophies: profile.trophies,
          highestTrophies: profile.highestTrophies,
          clubName: profile.club?.name ?? null,
          ownedBrawlers: profile.ownedBrawlersCount,
          totalBrawlers: profile.totalBrawlersInGame,
          power11Count: profile.power11Count,
          hyperchargeCount: profile.hyperchargeCount,
          ranked: profile.ranked?.currentTier ?? null,
          fetchedAt: profile.fetchedAt,
        },
        event: {
          tool: toolName,
          status: "completed",
          labelFa: "دریافت آمار زنده پروفایل",
          labelEn: "Fetched live player profile",
          summary: `${profile.name} (${profile.tag}) • ${profile.trophies.toLocaleString()} trophies`,
        },
        clientAction: {
          type: "refresh_player",
          payload: { tag: profile.tag },
        },
      };
    }

    if (toolName === "get_live_map_meta") {
      const parsed = MapMetaSchema.parse(rawArgs ?? {});
      const events = await fetchActiveEvents(context.env, context.ctx);
      const query = parsed.mode_or_map?.trim().toLowerCase();
      const filtered = query
        ? events.filter(
            (e) =>
              e.modeName.toLowerCase().includes(query) ||
              e.mapName.toLowerCase().includes(query)
          )
        : events;
      const list = (filtered.length > 0 ? filtered : events).slice(0, 6);
      return {
        result: {
          activeEvents: list.map((e) => ({
            mapId: e.mapId,
            mode: e.modeName,
            map: e.mapName,
            endsAt: e.endTime,
            topBrawlers: e.topMetaBrawlers.map((b) => `${b.name} (${b.winRate}%)`),
          })),
        },
        event: {
          tool: toolName,
          status: "completed",
          labelFa: "بررسی نقشه مپ‌های فعال و چرخش فعلی",
          labelEn: "Checked active map rotation",
          summary: `${list.length} active maps`,
        },
      };
    }

    if (toolName === "open_app_section") {
      const parsed = OpenSectionSchema.parse(rawArgs);
      const resolvedRoute = parsed.brawler_id
        ? `brawler_detail:${parsed.brawler_id}`
        : parsed.map_id
        ? `map_detail:${parsed.map_id}`
        : parsed.route;
      return {
        result: {
          navigated: true,
          route: resolvedRoute,
          brawlerId: parsed.brawler_id ?? null,
          mapId: parsed.map_id ?? null,
        },
        event: {
          tool: toolName,
          status: "completed",
          labelFa: `آماده‌سازی مسیر ${parsed.route}`,
          labelEn: `Prepared route ${parsed.route}`,
          summary: resolvedRoute,
        },
        clientAction: {
          type: "navigate",
          payload: {
            route: resolvedRoute,
            brawlerId: parsed.brawler_id ?? null,
            mapId: parsed.map_id ?? null,
          },
        },
      };
    }

    if (toolName === "run_upgrade_simulation") {
      const parsed = UpgradeSimSchema.parse(rawArgs);
      let remainingCoins = parsed.coins_budget;
      let remainingPp = parsed.pp_budget;

      const candidates = (context.account.topUpgradeCandidates ?? []).length > 0
        ? context.account.topUpgradeCandidates!
        : (context.account.brawlerRosterCompact ?? [])
            .filter((b) => b.power < 11)
            .map((b) => ({
              id: b.id,
              name: b.name,
              power: b.power,
              trophies: b.trophies,
              priorityScore: Math.round(b.power * 7 + (b.trophies > 700 ? 15 : 8)),
              coinsNeeded: Math.max(0, COINS_BY_LEVEL[11] - (COINS_BY_LEVEL[b.power] ?? 0)),
              ppNeeded: Math.max(0, PP_BY_LEVEL[11] - (PP_BY_LEVEL[b.power] ?? 0)),
              reasonCode: "BUDGET_SIM",
            }));

      const affordable: Array<{ id: number; name: string; fromPower: number; coinsUsed: number; ppUsed: number }> = [];
      for (const c of candidates) {
        if (c.coinsNeeded <= remainingCoins && c.ppNeeded <= remainingPp) {
          remainingCoins -= c.coinsNeeded;
          remainingPp -= c.ppNeeded;
          affordable.push({
            id: c.id,
            name: c.name,
            fromPower: c.power,
            coinsUsed: c.coinsNeeded,
            ppUsed: c.ppNeeded,
          });
        }
      }

      return {
        result: {
          budget: { coins: parsed.coins_budget, powerPoints: parsed.pp_budget },
          canMaxToPower11: affordable,
          remainingCoins,
          remainingPowerPoints: remainingPp,
        },
        event: {
          tool: toolName,
          status: "completed",
          labelFa: "شبیه‌سازی بودجه ارتقا به پاور ۱۱",
          labelEn: "Simulated Power 11 upgrade budget",
          summary: `${affordable.length} brawlers fit budget`,
        },
      };
    }

    if (toolName === "run_battle_audit" || toolName === "run_python_deep_audit") {
      const parsed = FetchPlayerSchema.parse(rawArgs);
      const cleanTag = sanitizePlayerTag(parsed.player_tag) ?? sanitizePlayerTag(context.account.tag);
      if (!cleanTag) {
        return {
          result: { error: "No valid player tag available for battle audit." },
          event: {
            tool: toolName,
            status: "error",
            labelFa: "تگ بازیکن برای بررسی بتل‌لاگ موجود نبود",
            labelEn: "Missing player tag for battle audit",
            summary: "missing_tag",
          },
        };
      }
      const battleLog = await fetchPlayerBattleLog(cleanTag, context.env, context.ctx).catch(() => []);
      const deep = await runDeepAnalyticsWithFallback(
        {
          player: {
            tag: context.account.tag,
            name: context.account.name,
            trophies: context.account.trophies,
            highestTrophies: context.account.highestTrophies,
            threeVsThreeVictories: context.account.threeVsThreeVictories,
            soloVictories: context.account.soloVictories,
            duoVictories: context.account.duoVictories,
            rankedElo: context.account.rankedElo ?? 0,
            totalBrawlersInGame: context.account.totalBrawlers,
            brawlers: (context.account.brawlerRosterCompact ?? []).map((b) => ({
              id: b.id,
              name: b.name,
              power: b.power,
              trophies: b.trophies,
              hasHypercharge: b.hc,
            })),
          },
          battleLog,
          resources: context.account.resources ?? { gems: 0, coins: 0, powerPoints: 0, bling: 0 },
        },
        context.env,
        context.ctx
      );
      return {
        result: {
          battlePsychology: deep.battlePsychology,
          modeMastery: deep.modeMastery.slice(0, 4),
          nemesisReport: deep.nemesisReport.slice(0, 3),
        },
        event: {
          tool: toolName,
          status: "completed",
          labelFa: "تحلیل بتل‌لاگ واقعی اخیر",
          labelEn: "Analyzed recent battle log",
          summary: `${deep.battlePsychology.tiltStatus} • ${deep.battlePsychology.recentWinRate}% WR`,
        },
      };
    }

    if (toolName === "simulate_trophy_push") {
      const targetSchema = z.object({ target_trophies: z.number().int().min(1000).max(300000) });
      const parsed = targetSchema.parse(rawArgs);
      const forecast = await runPushForecastWithFallback(
        {
          player: {
            tag: context.account.tag,
            name: context.account.name,
            trophies: context.account.trophies,
            highestTrophies: context.account.highestTrophies,
            threeVsThreeVictories: context.account.threeVsThreeVictories,
            soloVictories: context.account.soloVictories,
            duoVictories: context.account.duoVictories,
            rankedElo: context.account.rankedElo ?? 0,
            totalBrawlersInGame: context.account.totalBrawlers,
            brawlers: (context.account.brawlerRosterCompact ?? []).map((b) => ({
              id: b.id,
              name: b.name,
              power: b.power,
              trophies: b.trophies,
              hasHypercharge: b.hc,
            })),
          },
          targetTrophies: parsed.target_trophies,
        },
        context.env
      );
      return {
        result: { forecast },
        event: {
          tool: toolName,
          status: "completed",
          labelFa: `پیش‌بینی مسیر تا ${parsed.target_trophies.toLocaleString()} کاپ`,
          labelEn: `Projected path to ${parsed.target_trophies.toLocaleString()}`,
          summary: `Target ${parsed.target_trophies.toLocaleString()} trophies`,
        },
      };
    }

    return {
      result: { error: `Unknown tool: ${toolName}` },
      event: {
        tool: toolName,
        status: "error",
        labelFa: "ابزار ناشناخته",
        labelEn: "Unknown tool",
        summary: toolName,
      },
    };
  } catch (error) {
    const msg = error instanceof Error ? error.message : String(error);
    return {
      result: { error: msg },
      event: {
        tool: toolName,
        status: "error",
        labelFa: "خطا در اجرای ابزار",
        labelEn: "Tool execution error",
        summary: msg.slice(0, 120),
      },
    };
  }
}
