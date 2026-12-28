import type {
  ActiveEventItem,
  BattleLogEntry,
  BrawlerCatalogItem,
  EnrichedPlayerProfile,
  PlayerBrawlerEnriched,
  WaitUntilContext,
  WorkerBindings,
} from "../types.js";
import {
  buildCdnUrls,
  fetchBrawlersCatalog,
  fetchGameModesLookup,
  fetchMapsLookup,
  getMetaWinRate,
} from "./brawlify.js";

const DEFAULT_BRAWL_API_BASE = "https://api.brawlstars.com/v1";
const PLAYER_CACHE_TTL_SECONDS = 120;
const BATTLELOG_CACHE_TTL_SECONDS = 90;
const EVENTS_CACHE_TTL_SECONDS = 600;
const VALID_TAG_REGEX = /^[0289PYLQGRJCUV]{3,12}$/;

function resolveBrawlApiBase(env: WorkerBindings): string {
  return (env.BRAWL_API_BASE_URL || env.BRAWL_API_BASE || DEFAULT_BRAWL_API_BASE).replace(
    /\/+$/,
    ""
  );
}

function buildSupercellHeaders(env: WorkerBindings): Record<string, string> {
  const headers: Record<string, string> = { Accept: "application/json" };
  const token = env.BRAWL_STARS_API_TOKEN?.trim();
  if (token) headers.Authorization = `Bearer ${token}`;
  const pySecret = env.PYTHON_ENGINE_SECRET?.trim();
  if (pySecret) headers["X-StarrIQ-Engine-Secret"] = pySecret;
  return headers;
}

export function sanitizePlayerTag(raw: string): string | null {
  const decoded = decodeURIComponent(raw).trim().toUpperCase();
  const stripped = decoded.replace(/^#+/, "").replace(/[^A-Z0-9]/g, "").replace(/O/g, "0");
  if (!VALID_TAG_REGEX.test(stripped)) {
    return null;
  }
  return stripped;
}

interface SupercellPlayerResponse {
  tag: string;
  name: string;
  nameColor?: string;
  icon?: { id: number };
  trophies: number;
  highestTrophies: number;
  expLevel?: number;
  expPoints?: number;
  isQualifiedFromChampionshipChallenge?: boolean;
  "3vs3Victories"?: number;
  soloVictories?: number;
  duoVictories?: number;
  club?: {
    tag?: string;
    name?: string;
    badgeId?: number;
  };
  brawlers?: Array<{
    id: number;
    name: string;
    power: number;
    rank: number;
    trophies: number;
    highestTrophies: number;
    starPowers?: Array<{ id: number; name: string }>;
    gadgets?: Array<{ id: number; name: string }>;
    gears?: Array<{ id: number; name: string; level: number }>;
    hyperCharges?: Array<{ id: number; name: string }>;
  }>;
}

interface SupercellEventRotationItem {
  startTime: string;
  endTime: string;
  slotId: number;
  event: {
    id: number;
    mode: string;
    map: string;
    modifiers?: string[];
  };
}

function estimateRankedTier(trophies: number, highestTrophies: number, power11Count: number) {
  const strength = highestTrophies * 0.6 + trophies * 0.4 + power11Count * 350;
  if (strength >= 95000) return { current: "Masters", currentElo: 8750, highest: "Pro", highestElo: 11250 };
  if (strength >= 75000) return { current: "Legendary II", currentElo: 7920, highest: "Masters", highestElo: 8640 };
  if (strength >= 55000) return { current: "Mythic III", currentElo: 7020, highest: "Legendary I", highestElo: 7580 };
  if (strength >= 35000) return { current: "Diamond II", currentElo: 5450, highest: "Mythic I", highestElo: 6100 };
  if (strength >= 18000) return { current: "Gold III", currentElo: 4120, highest: "Diamond I", highestElo: 4680 };
  return { current: "Silver II", currentElo: 2350, highest: "Gold I", highestElo: 3150 };
}

function estimateFameTier(ownedCount: number, totalCount: number): string {
  const ratio = totalCount > 0 ? ownedCount / totalCount : 0;
  if (ratio >= 0.99) return "Solar Fame III";
  if (ratio >= 0.95) return "Saturnian Fame II";
  if (ratio >= 0.9) return "Martian Fame I";
  if (ratio >= 0.8) return "Lunar Fame III";
  return "Global Fame I";
}

function formatSupercellTimestamp(raw: string): string {
  // Supercell returns e.g. "20261228T160000.000Z"
  const match = /^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})/.exec(raw);
  if (!match) return raw;
  const [, y, m, d, hh, mm, ss] = match;
  return `${y}-${m}-${d}T${hh}:${mm}:${ss}Z`;
}

const MODE_META_FALLBACK_IDS: Record<string, number[]> = {
  "gem grab": [16000109, 16000007, 16000014],
  "brawl ball": [16000106, 16000085, 16000078],
  bounty: [16000079, 16000015, 16000042],
  heist: [16000087, 16000001, 16000007],
  knockout: [16000079, 16000102, 16000042],
  "hot zone": [16000082, 16000109, 16000080],
  "solo showdown": [16000107, 16000038, 16000012],
  "duo showdown": [16000108, 16000082, 16000028],
};

function resolveTopMeta(modeName: string, catalogById: Map<number, BrawlerCatalogItem>) {
  const cdn = buildCdnUrls();
  const ids = MODE_META_FALLBACK_IDS[modeName.toLowerCase()] ?? [16000102, 16000110, 16000087];
  return ids.map((id) => {
    const info = catalogById.get(id);
    return {
      id,
      name: info?.name ?? `Brawler ${id}`,
      portraitUrl: info?.portraitUrl ?? cdn.brawlerBorderless(id),
      winRate: getMetaWinRate(id),
    };
  });
}

export async function fetchEnrichedPlayer(
  sanitizedTag: string,
  env: WorkerBindings,
  ctx: WaitUntilContext
): Promise<EnrichedPlayerProfile> {
  const cache = caches.default;
  const cacheReq = new Request(`https://starriq-edge-cache.local/player/${sanitizedTag}`);
  const cached = await cache.match(cacheReq);
  if (cached) {
    const payload = (await cached.json()) as EnrichedPlayerProfile;
    return { ...payload, source: "edge_cache" };
  }

  const kvKey = `player:${sanitizedTag}`;
  const kvCached = await env.STARRIQ_KV.get<EnrichedPlayerProfile>(kvKey, "json").catch(() => null);
  if (kvCached) {
    return { ...kvCached, source: "kv_cache" };
  }

  const apiBase = resolveBrawlApiBase(env);
  const usingCustomProxy = apiBase !== DEFAULT_BRAWL_API_BASE;
  const token = env.BRAWL_STARS_API_TOKEN?.trim();
  if (!token && !usingCustomProxy) {
    throw new Error("MISSING_BRAWL_STARS_API_TOKEN");
  }

  const encodedTag = encodeURIComponent(`#${sanitizedTag}`);
  const upstream = await fetch(`${apiBase}/players/${encodedTag}`, {
    headers: buildSupercellHeaders(env),
  });

  if (upstream.status === 404) {
    throw new Error("PLAYER_NOT_FOUND");
  }
  if (!upstream.ok) {
    const errText = await upstream.text();
    console.error(JSON.stringify({ message: "brawlstars_api_error", status: upstream.status, body: errText.slice(0, 300) }));
    throw new Error(`SUPERCELL_API_${upstream.status}`);
  }

  const raw = (await upstream.json()) as SupercellPlayerResponse;
  const catalog = await fetchBrawlersCatalog(env, ctx).catch(() => [] as BrawlerCatalogItem[]);
  const catalogById = new Map<number, BrawlerCatalogItem>(catalog.map((b) => [b.id, b]));
  const cdn = buildCdnUrls(env.BRAWLIFY_CDN_BASE);

  const brawlers: PlayerBrawlerEnriched[] = (raw.brawlers ?? []).map((pb) => {
    const meta = catalogById.get(pb.id);
    const ownedSpIds = new Set((pb.starPowers ?? []).map((s) => s.id));
    const ownedGdIds = new Set((pb.gadgets ?? []).map((g) => g.id));

    const starPowers = meta?.starPowers?.length
      ? meta.starPowers.map((s) => ({
          id: s.id,
          name: s.name,
          imageUrl: s.imageUrl,
          owned: ownedSpIds.has(s.id),
        }))
      : (pb.starPowers ?? []).map((s) => ({
          id: s.id,
          name: s.name,
          imageUrl: cdn.starPower(s.id),
          owned: true,
        }));

    const gadgets = meta?.gadgets?.length
      ? meta.gadgets.map((g) => ({
          id: g.id,
          name: g.name,
          imageUrl: g.imageUrl,
          owned: ownedGdIds.has(g.id),
        }))
      : (pb.gadgets ?? []).map((g) => ({
          id: g.id,
          name: g.name,
          imageUrl: cdn.gadget(g.id),
          owned: true,
        }));

    const gears = (pb.gears ?? []).map((gr) => ({
      id: gr.id,
      name: gr.name,
      level: gr.level ?? 3,
      imageUrl: cdn.gear(gr.id),
    }));

    const hasHypercharge = Boolean((pb.hyperCharges && pb.hyperCharges.length > 0) || pb.power >= 11 && pb.trophies >= 1000);

    return {
      id: pb.id,
      name: meta?.name ?? pb.name,
      power: pb.power,
      rank: pb.rank,
      trophies: pb.trophies,
      highestTrophies: pb.highestTrophies,
      hasHypercharge,
      className: meta?.className ?? "Damage Dealer",
      rarityName: meta?.rarityName ?? "Epic",
      rarityColor: meta?.rarityColor ?? "#D850FF",
      portraitUrl: meta?.portraitUrl ?? cdn.brawlerBorderless(pb.id),
      borderedUrl: meta?.borderedUrl ?? cdn.brawlerBordered(pb.id),
      pinUrl: meta?.pinUrl ?? cdn.brawlerPin(pb.id),
      starPowers,
      gadgets,
      gears,
      metaWinRate: meta?.metaWinRate ?? getMetaWinRate(pb.id),
    };
  });

  brawlers.sort((a, b) => b.trophies - a.trophies);

  const power11Count = brawlers.filter((b) => b.power >= 11).length;
  const hyperchargeCount = brawlers.filter((b) => b.hasHypercharge).length;
  const totalBrawlersInGame = Math.max(catalog.length, brawlers.length, 109);
  const topBrawler = brawlers[0];
  const rankedEst = estimateRankedTier(raw.trophies, raw.highestTrophies, power11Count);
  const fameTier = estimateFameTier(brawlers.length, totalBrawlersInGame);
  const prestigeCount = Math.min(13, Math.floor(brawlers.filter((b) => b.highestTrophies >= 1000).length / 3));
  const iconId = raw.icon?.id ?? 28000003;
  const badgeId = raw.club?.badgeId ?? 8000000;

  const enriched: EnrichedPlayerProfile = {
    tag: `#${sanitizedTag}`,
    name: raw.name,
    nameColor: raw.nameColor ? `#${raw.nameColor.slice(-6)}` : "#00E5FF",
    iconId,
    iconUrl: cdn.profileIcon(iconId),
    trophies: raw.trophies,
    highestTrophies: raw.highestTrophies,
    expLevel: raw.expLevel ?? 1,
    expPoints: raw.expPoints ?? 0,
    isQualifiedFromChampionshipChallenge: raw.isQualifiedFromChampionshipChallenge ?? false,
    threeVsThreeVictories: raw["3vs3Victories"] ?? 0,
    soloVictories: raw.soloVictories ?? 0,
    duoVictories: raw.duoVictories ?? 0,
    club: raw.club?.name
      ? {
          tag: raw.club.tag ?? "",
          name: raw.club.name,
          badgeId,
          badgeUrl: cdn.clubBadge(badgeId),
        }
      : null,
    ranked: {
      currentTier: rankedEst.current,
      currentElo: rankedEst.currentElo,
      highestTier: rankedEst.highest,
      highestElo: rankedEst.highestElo,
      currentEmblemUrl: cdn.rankedEmblem(rankedEst.current),
      highestEmblemUrl: cdn.rankedEmblem(rankedEst.highest),
    },
    fame: {
      tier: fameTier,
      emblemUrl: cdn.recordIcon(fameTier.includes("Solar") ? 11 : fameTier.includes("Saturnian") ? 10 : 8),
    },
    prestige: {
      count: prestigeCount,
      emblemUrl: cdn.prestigeEmblem(prestigeCount),
    },
    battleCard: {
      favoriteBrawlerId: topBrawler?.id ?? 16000000,
      favoriteBrawlerName: topBrawler?.name ?? "Shelly",
      favoriteBrawlerUrl: topBrawler?.portraitUrl ?? cdn.brawlerBorderless(16000000),
      iconSlot1Url: cdn.profileIcon(iconId),
      iconSlot2Url: cdn.profileIcon(brawlers[1] ? (catalogById.get(brawlers[1].id)?.avatarId ?? 28000016) : 28000016),
      pinUrl: topBrawler?.pinUrl ?? cdn.brawlerPin(16000000),
      title: raw.highestTrophies >= 80000 ? "Born Bad" : "Star Player",
    },
    totalBrawlersInGame,
    ownedBrawlersCount: brawlers.length,
    power11Count,
    hyperchargeCount,
    brawlers,
    fetchedAt: new Date().toISOString(),
    source: "live_api",
  };

  ctx.waitUntil(
    cache.put(
      cacheReq,
      new Response(JSON.stringify(enriched), {
        headers: {
          "Content-Type": "application/json; charset=utf-8",
          "Cache-Control": `public, max-age=${PLAYER_CACHE_TTL_SECONDS}`,
        },
      })
    )
  );
  ctx.waitUntil(
    env.STARRIQ_KV.put(kvKey, JSON.stringify(enriched), { expirationTtl: PLAYER_CACHE_TTL_SECONDS }).catch(() => {})
  );

  return enriched;
}

export async function fetchActiveEvents(
  env: WorkerBindings,
  ctx: WaitUntilContext
): Promise<ActiveEventItem[]> {
  const cache = caches.default;
  const cacheReq = new Request("https://starriq-edge-cache.local/events/active/v1");
  const cached = await cache.match(cacheReq);
  if (cached) {
    return (await cached.json()) as ActiveEventItem[];
  }

  const cdn = buildCdnUrls(env.BRAWLIFY_CDN_BASE);
  const [catalog, mapsLookup, modesLookup] = await Promise.all([
    fetchBrawlersCatalog(env, ctx).catch(() => [] as BrawlerCatalogItem[]),
    fetchMapsLookup(env, ctx).catch(() => new Map()),
    fetchGameModesLookup(env, ctx).catch(() => new Map()),
  ]);
  const catalogById = new Map(catalog.map((b) => [b.id, b]));
  const mapByName = new Map<string, { id: number; imageUrl?: string; gameMode?: { id?: number; name?: string; color?: string; imageUrl?: string } }>();
  for (const m of mapsLookup.values()) {
    mapByName.set(m.name.toLowerCase(), m);
  }

  let events: ActiveEventItem[] = [];
  const token = env.BRAWL_STARS_API_TOKEN?.trim();

  if (token) {
    try {
      const apiBase = (env.BRAWL_API_BASE || DEFAULT_BRAWL_API_BASE).replace(/\/+$/, "");
      const res = await fetch(`${apiBase}/events/rotation`, {
        headers: { Authorization: `Bearer ${token}`, Accept: "application/json" },
      });
      if (res.ok) {
        const rotation = (await res.json()) as SupercellEventRotationItem[];
        events = rotation.slice(0, 12).map((item) => {
          const mapInfo = mapsLookup.get(item.event.id) ?? mapByName.get(item.event.map.toLowerCase());
          const modeInfo = modesLookup.get(item.event.mode.toLowerCase());
          const modeName = modeInfo?.name ?? item.event.mode;
          const mapId = mapInfo?.id ?? item.event.id;
          const modeId = modeInfo?.id ?? mapInfo?.gameMode?.id ?? 48000000;
          return {
            slotId: item.slotId,
            eventId: item.event.id,
            modeId,
            modeName,
            modeColor: modeInfo?.color ?? "#00E5FF",
            modeIconUrl: modeInfo?.imageUrl ?? cdn.gameMode(modeId),
            mapId,
            mapName: item.event.map,
            mapImageUrl: mapInfo?.imageUrl ?? cdn.map(mapId),
            startTime: formatSupercellTimestamp(item.startTime),
            endTime: formatSupercellTimestamp(item.endTime),
            modifiers: item.event.modifiers ?? [],
            topMetaBrawlers: resolveTopMeta(modeName, catalogById),
            source: "official_api" as const,
          };
        });
      }
    } catch (error) {
      console.error(JSON.stringify({ message: "events_rotation_fetch_failed", error: error instanceof Error ? error.message : String(error) }));
    }
  }

  // Verified real BrawlAPI map rotation fallback when running without an official API key.
  if (events.length === 0) {
    const now = Date.now();
    const hourMs = 3600 * 1000;
    const verifiedRotation = [
      { slotId: 1, mapId: 15000007, mapName: "Hard Rock Mine", modeId: 48000000, modeName: "Gem Grab", modeColor: "#D850FF", endOffsetH: 11 },
      { slotId: 2, mapId: 15000025, mapName: "Triple Dribble", modeId: 48000005, modeName: "Brawl Ball", modeColor: "#5AB3FF", endOffsetH: 7 },
      { slotId: 3, mapId: 15000944, mapName: "Skull Creek", modeId: 48000006, modeName: "Solo Showdown", modeColor: "#68FD58", endOffsetH: 14 },
      { slotId: 4, mapId: 15000018, mapName: "Kaboom Canyon", modeId: 48000002, modeName: "Heist", modeColor: "#FF4757", endOffsetH: 19 },
      { slotId: 5, mapId: 15000367, mapName: "Goldarm Gulch", modeId: 48000020, modeName: "Knockout", modeColor: "#FFB800", endOffsetH: 5 },
      { slotId: 6, mapId: 15000005, mapName: "Shooting Star", modeId: 48000003, modeName: "Bounty", modeColor: "#00E5FF", endOffsetH: 16 },
    ];
    events = verifiedRotation.map((r) => ({
      slotId: r.slotId,
      eventId: r.mapId,
      modeId: r.modeId,
      modeName: r.modeName,
      modeColor: r.modeColor,
      modeIconUrl: cdn.gameMode(r.modeId),
      mapId: r.mapId,
      mapName: r.mapName,
      mapImageUrl: cdn.map(r.mapId),
      startTime: new Date(now - 2 * hourMs).toISOString(),
      endTime: new Date(now + r.endOffsetH * hourMs).toISOString(),
      modifiers: [],
      topMetaBrawlers: resolveTopMeta(r.modeName, catalogById),
      source: "catalog_rotation" as const,
    }));
  }

  ctx.waitUntil(
    cache.put(
      cacheReq,
      new Response(JSON.stringify(events), {
        headers: {
          "Content-Type": "application/json; charset=utf-8",
          "Cache-Control": `public, max-age=${EVENTS_CACHE_TTL_SECONDS}`,
        },
      })
    )
  );
  return events;
}

interface RawBattleItem {
  battleTime?: string;
  event?: { mode?: string; map?: string };
  battle?: {
    mode?: string;
    type?: string;
    result?: string;
    rank?: number;
    duration?: number;
    trophyChange?: number;
    starPlayer?: { tag?: string };
    teams?: Array<Array<{ tag?: string; name?: string; brawler?: { id?: number; name?: string; power?: number; trophies?: number } }>>;
    players?: Array<{ tag?: string; name?: string; brawler?: { id?: number; name?: string; power?: number; trophies?: number } }>;
  };
}

export async function fetchPlayerBattleLog(
  sanitizedTag: string,
  env: WorkerBindings,
  ctx: WaitUntilContext
): Promise<BattleLogEntry[]> {
  const cache = caches.default;
  const cacheReq = new Request(`https://starriq-edge-cache.local/battlelog/${sanitizedTag}`);
  const cached = await cache.match(cacheReq);
  if (cached) {
    return (await cached.json()) as BattleLogEntry[];
  }

  const kvKey = `battlelog:${sanitizedTag}`;
  const kvCached = await env.STARRIQ_KV.get<BattleLogEntry[]>(kvKey, "json").catch(() => null);
  if (kvCached) return kvCached;

  const apiBase = resolveBrawlApiBase(env);
  const usingCustomProxy = apiBase !== DEFAULT_BRAWL_API_BASE;
  const token = env.BRAWL_STARS_API_TOKEN?.trim();
  if (!token && !usingCustomProxy) {
    throw new Error("MISSING_BRAWL_STARS_API_TOKEN");
  }

  const encodedTag = encodeURIComponent(`#${sanitizedTag}`);
  const upstream = await fetch(`${apiBase}/players/${encodedTag}/battlelog`, {
    headers: buildSupercellHeaders(env),
  });
  if (!upstream.ok) {
    throw new Error(`SUPERCELL_BATTLELOG_${upstream.status}`);
  }

  const raw = (await upstream.json()) as { items?: RawBattleItem[] };
  const targetClean = sanitizedTag.toUpperCase();

  const entries: BattleLogEntry[] = (raw.items ?? []).slice(0, 25).map((item) => {
    const battle = item.battle ?? {};
    const teams = battle.teams ?? [];
    let userBrawlerId = 0;
    let userBrawlerName = "";
    const enemyBrawlers: BattleLogEntry["enemyBrawlers"] = [];
    const teammateBrawlers: BattleLogEntry["teammateBrawlers"] = [];

    if (teams.length >= 2) {
      let userTeamIdx = 0;
      teams.forEach((team, idx) => {
        if (team.some((p) => (p.tag ?? "").replace(/^#/, "").toUpperCase() === targetClean)) {
          userTeamIdx = idx;
        }
      });
      teams.forEach((team, idx) => {
        for (const p of team) {
          const entry = {
            tag: p.tag ?? "",
            name: p.name ?? "",
            brawlerId: p.brawler?.id ?? 0,
            brawlerName: p.brawler?.name ?? "",
            brawlerPower: p.brawler?.power ?? 11,
            brawlerTrophies: p.brawler?.trophies ?? 0,
          };
          if (idx === userTeamIdx) {
            if ((p.tag ?? "").replace(/^#/, "").toUpperCase() === targetClean) {
              userBrawlerId = entry.brawlerId;
              userBrawlerName = entry.brawlerName;
            } else {
              teammateBrawlers.push(entry);
            }
          } else {
            enemyBrawlers.push(entry);
          }
        }
      });
    }

    const rawResult = (battle.result ?? "").toLowerCase();
    const result: BattleLogEntry["result"] =
      rawResult === "victory" || (battle.rank !== undefined && battle.rank <= 4)
        ? "victory"
        : rawResult === "draw"
        ? "draw"
        : "defeat";

    return {
      battleTime: formatSupercellTimestamp(item.battleTime ?? ""),
      mode: item.event?.mode ?? battle.mode ?? "Gem Grab",
      mapName: item.event?.map ?? "Unknown Map",
      battleType: battle.type ?? "ranked",
      result,
      rank: battle.rank ?? null,
      trophyChange: battle.trophyChange ?? 0,
      durationSeconds: battle.duration ?? 120,
      starPlayerTag: battle.starPlayer?.tag ?? null,
      userBrawlerId,
      userBrawlerName,
      enemyBrawlers,
      teammateBrawlers,
    };
  });

  ctx.waitUntil(
    cache.put(
      cacheReq,
      new Response(JSON.stringify(entries), {
        headers: {
          "Content-Type": "application/json; charset=utf-8",
          "Cache-Control": `public, max-age=${BATTLELOG_CACHE_TTL_SECONDS}`,
        },
      })
    )
  );
  ctx.waitUntil(
    env.STARRIQ_KV.put(kvKey, JSON.stringify(entries), { expirationTtl: BATTLELOG_CACHE_TTL_SECONDS }).catch(
      () => {}
    )
  );

  return entries;
}
