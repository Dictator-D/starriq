import type { BrawlerCatalogItem, WaitUntilContext, WorkerBindings } from "../types.js";

const DEFAULT_CDN = "https://cdn.brawlify.com";
const DEFAULT_BRAWLAPI = "https://api.brawlapi.com/v1";

export function buildCdnUrls(cdnBase = DEFAULT_CDN) {
  const base = cdnBase.replace(/\/+$/, "");
  return {
    brawlerBorderless: (id: number) => `${base}/brawlers/borderless/${id}.png`,
    brawlerBordered: (id: number) => `${base}/brawlers/borders/${id}.png`,
    brawlerPin: (id: number) => `${base}/brawlers/emoji/${id}.png`,
    brawlerModel: (id: number) => `${base}/brawlers/model/${id}.png`,
    brawlerPortrait: (id: number) => `${base}/brawlers/portraits/${id}.png`,
    profileIcon: (id: number) => `${base}/profile-icons/regular/${id}.png`,
    clubBadge: (id: number) => `${base}/club-badges/regular/${id}.png`,
    starPower: (id: number) => `${base}/star-powers/regular/${id}.png`,
    gadget: (id: number) => `${base}/gadgets/regular/${id}.png`,
    gear: (id: number) => `${base}/gears/regular/${id}.png`,
    gameMode: (id: number) => `${base}/game-modes/regular/${id}.png`,
    map: (id: number) => `${base}/maps/regular/${id}.png`,
    rankedEmblem: (tierName: string) => {
      const clean = tierName.split(" ")[0] || "Bronze";
      const valid = new Set([
        "Bronze",
        "Silver",
        "Gold",
        "Diamond",
        "Mythic",
        "Legendary",
        "Masters",
        "Pro",
      ]);
      return `${base}/ranked/regular/${valid.has(clean) ? clean : "Bronze"}.png`;
    },
    rankedTieredEmblem: (rankId: number | undefined | null, tierName: string) => {
      if (typeof rankId === "number" && rankId >= 58000000 && rankId <= 58000021) {
        return `${base}/ranked/tiered/${Math.floor(rankId)}.png`;
      }
      if (typeof rankId === "number" && rankId >= 1 && rankId <= 22) {
        return `${base}/ranked/tiered/${57999999 + Math.floor(rankId)}.png`;
      }
      const clean = tierName.split(" ")[0] || "Bronze";
      const valid = new Set([
        "Bronze",
        "Silver",
        "Gold",
        "Diamond",
        "Mythic",
        "Legendary",
        "Masters",
        "Pro",
      ]);
      return `${base}/ranked/regular/${valid.has(clean) ? clean : "Bronze"}.png`;
    },
    // NOTE: prestiges/tiered/0..3 are Wood/Bronze/Silver/Gold mastery shields!
    // Real Prestige 1..10 are indices 4..13.
    prestigeEmblem: (tier: number) => {
      const idx = Math.max(4, Math.min(6, 3 + Math.floor(tier)));
      return `${base}/prestiges/regular/${idx}.png`;
    },
    prestigeExactEmblem: (prestigeLevel: number) => {
      if (prestigeLevel <= 0) return `${base}/prestiges/regular/0.png`;
      const idx = Math.max(4, Math.min(13, 3 + Math.floor(prestigeLevel)));
      return `${base}/prestiges/tiered/${idx}.png`;
    },
    recordIcon: (index: number) => {
      const idx = Math.max(0, Math.min(12, Math.floor(index)));
      return `${base}/records/regular/${idx}.png`;
    },
    boxIcon: (index: number) => {
      const idx = Math.max(1, Math.min(5, Math.floor(index)));
      return `${base}/boxes/regular/${idx}.png`;
    },
  };
}

interface RawBrawlApiBrawler {
  id: number;
  avatarId: number;
  name: string;
  hash: string;
  released: boolean;
  imageUrl?: string;
  imageUrl2?: string;
  imageUrl3?: string;
  class?: { id?: number; name?: string };
  rarity?: { id?: number; name?: string; color?: string };
  description?: string;
  starPowers?: Array<{
    id: number;
    name: string;
    description?: string;
    imageUrl?: string;
    released?: boolean;
  }>;
  gadgets?: Array<{
    id: number;
    name: string;
    description?: string;
    imageUrl?: string;
    released?: boolean;
  }>;
}

interface RawBrawlApiMap {
  id: number;
  name: string;
  imageUrl?: string;
  disabled?: boolean;
  gameMode?: {
    id?: number;
    name?: string;
    color?: string;
    imageUrl?: string;
  };
}

interface RawBrawlApiGameMode {
  id: number;
  name: string;
  color?: string;
  imageUrl?: string;
}

// Baseline competitive win-rate weights used to enrich catalog scoring when
// live map-level stats are unavailable.
const META_SCORE_HINTS: Record<number, number> = {
  16000110: 55.4, // Vince
  16000109: 54.8, // Cosmo
  16000108: 53.9, // Wendy
  16000107: 54.1, // Nori
  16000106: 52.8, // Bolt
  16000105: 53.2, // Starr Nova
  16000102: 56.1, // Sirius (Ultra Legendary)
  16000087: 54.6, // Juju
  16000085: 53.8, // Kenji
  16000082: 53.4, // Berry
  16000080: 54.0, // Draco
  16000079: 53.9, // Angelo
  16000078: 53.1, // Melodie
  16000054: 50.8, // Fang
  16000049: 51.2, // Buzz
  16000042: 53.5, // Byron
  16000038: 53.6, // Surge
  16000032: 52.9, // Max
  16000028: 53.0, // Sandy
  16000023: 51.9, // Leon
  16000017: 52.3, // Tara
  16000015: 52.6, // Piper
  16000014: 54.5, // Bo
  16000012: 52.0, // Crow
  16000011: 50.4, // Mortis
  16000009: 51.7, // Dynamike
  16000007: 54.0, // Jessie
  16000005: 52.7, // Spike
  16000001: 51.5, // Colt
  16000000: 51.8, // Shelly
};

export function getMetaWinRate(brawlerId: number): number {
  if (META_SCORE_HINTS[brawlerId] !== undefined) {
    return META_SCORE_HINTS[brawlerId];
  }
  // Deterministic mild variance centered around 50.5% for brawlers without explicit hints
  return Number((49.0 + ((brawlerId % 17) * 0.25)).toFixed(1));
}

async function fetchJsonCached<T>(
  cacheKeyUrl: string,
  upstreamUrl: string,
  ttlSeconds: number,
  ctx: WaitUntilContext
): Promise<T> {
  const cache = caches.default;
  const cacheRequest = new Request(cacheKeyUrl, { method: "GET" });
  const cached = await cache.match(cacheRequest);
  if (cached) {
    return (await cached.json()) as T;
  }

  const res = await fetch(upstreamUrl, {
    headers: {
      Accept: "application/json",
      "User-Agent": "StarrIQ-Worker/1.0",
    },
  });

  if (!res.ok) {
    throw new Error(`Upstream BrawlAPI request failed (${res.status}) for ${upstreamUrl}`);
  }

  const data = (await res.json()) as T;
  const cacheResponse = new Response(JSON.stringify(data), {
    headers: {
      "Content-Type": "application/json; charset=utf-8",
      "Cache-Control": `public, max-age=${ttlSeconds}`,
    },
  });
  ctx.waitUntil(cache.put(cacheRequest, cacheResponse));
  return data;
}

export async function fetchBrawlersCatalog(
  env: WorkerBindings,
  ctx: WaitUntilContext
): Promise<BrawlerCatalogItem[]> {
  const apiBase = (env.BRAWLAPI_BASE || DEFAULT_BRAWLAPI).replace(/\/+$/, "");
  const cdn = buildCdnUrls(env.BRAWLIFY_CDN_BASE || DEFAULT_CDN);
  const raw = await fetchJsonCached<{ list: RawBrawlApiBrawler[] }>(
    `https://starriq-edge-cache.local/brawlapi/brawlers/v1`,
    `${apiBase}/brawlers`,
    1800,
    ctx
  );

  const list = raw.list ?? [];
  return list.map((b) => {
    const winRate = getMetaWinRate(b.id);
    return {
      id: b.id,
      avatarId: b.avatarId,
      name: b.name,
      hash: b.hash || b.name,
      released: b.released ?? true,
      classId: b.class?.id ?? 0,
      className: b.class?.name ?? "Unknown",
      rarityId: b.rarity?.id ?? 1,
      rarityName: b.rarity?.name === "Common" ? "Starting" : (b.rarity?.name ?? "Epic"),
      rarityColor: b.rarity?.color ?? "#5AB3FF",
      description: b.description ?? "",
      portraitUrl: b.imageUrl2 || cdn.brawlerBorderless(b.id),
      borderedUrl: b.imageUrl || cdn.brawlerBordered(b.id),
      pinUrl: b.imageUrl3 || cdn.brawlerPin(b.id),
      modelUrl: cdn.brawlerModel(b.id),
      landscapeUrl: cdn.brawlerPortrait(b.id),
      starPowers: (b.starPowers ?? []).map((sp) => ({
        id: sp.id,
        name: sp.name,
        description: sp.description ?? "",
        imageUrl: cdn.starPower(sp.id),
        released: sp.released ?? true,
      })),
      gadgets: (b.gadgets ?? []).map((g) => ({
        id: g.id,
        name: g.name,
        description: g.description ?? "",
        imageUrl: cdn.gadget(g.id),
        released: g.released ?? true,
      })),
      metaWinRate: winRate,
      metaScore: Number(((winRate - 45) * 8).toFixed(1)),
    };
  });
}

export async function fetchMapsLookup(
  env: WorkerBindings,
  ctx: WaitUntilContext
): Promise<Map<number, RawBrawlApiMap>> {
  const apiBase = (env.BRAWLAPI_BASE || DEFAULT_BRAWLAPI).replace(/\/+$/, "");
  const raw = await fetchJsonCached<{ list: RawBrawlApiMap[] }>(
    `https://starriq-edge-cache.local/brawlapi/maps/v1`,
    `${apiBase}/maps`,
    3600,
    ctx
  );
  const map = new Map<number, RawBrawlApiMap>();
  for (const item of raw.list ?? []) {
    map.set(item.id, item);
  }
  return map;
}

export async function fetchGameModesLookup(
  env: WorkerBindings,
  ctx: WaitUntilContext
): Promise<Map<string, RawBrawlApiGameMode>> {
  const apiBase = (env.BRAWLAPI_BASE || DEFAULT_BRAWLAPI).replace(/\/+$/, "");
  const raw = await fetchJsonCached<{ list: RawBrawlApiGameMode[] }>(
    `https://starriq-edge-cache.local/brawlapi/gamemodes/v1`,
    `${apiBase}/gamemodes`,
    3600,
    ctx
  );
  const map = new Map<string, RawBrawlApiGameMode>();
  for (const mode of raw.list ?? []) {
    map.set(mode.name.toLowerCase(), mode);
    map.set(mode.name.replace(/\s+/g, "").toLowerCase(), mode);
  }
  return map;
}
