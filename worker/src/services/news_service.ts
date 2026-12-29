import { GoogleGenAI } from "@google/genai";
import type {
  NewsArticleItem,
  NewsCategory,
  NewsResponse,
  WaitUntilContext,
  WorkerBindings,
} from "../types.js";
import { buildCdnUrls } from "./brawlify.js";
import { listRecentSmartAlerts, sha256Hex } from "./supabase_client.js";

/**
 * Real-time Brawl Stars News Pipeline (v1.4.0)
 *
 * - ZERO hardcoded/mocked fallback news articles.
 * - Live sources:
 *    1. Supercell Official Brawl Stars Blog (`__NEXT_DATA__.props.pageProps.articles`)
 *    2. BrawlHub RSS (`https://brawlhub.gg/feed/`)
 *    3. PocketGamer Brawl Stars RSS (strict title relevance filter)
 *    4. Google News RSS (fresh 7d & 14d Brawl Stars coverage)
 * - Clean Persian summaries generated once per article hash and cached in KV.
 * - Clear error logging on upstream failures without crashing the Worker.
 */

const NEWS_KV_KEY = "news:feed:v5";
const NEWS_CACHE_TTL_SECONDS = 900; // 15 minutes
const TRANSLATION_KV_PREFIX = "news:fa:v2:";
const MAX_ARTICLE_AGE_MS = 60 * 24 * 60 * 60 * 1000; // 60 days staleness filter
const BRAWL_RELEVANCE_REGEX =
  /\b(brawl\s*stars?|brawler|starr\s*drop|hypercharge|brawlidays?|brawl\s*pass|brawler\s*blast|trophy\s*road|buffie|brawl\s*talk|jingle\s*brawls?)\b/i;

function badgeForCategory(category: NewsCategory): { fa: string; en: string } {
  switch (category) {
    case "official":
      return { fa: "رسمی", en: "Official" };
    case "balance":
      return { fa: "متا و بالانس", en: "Balance" };
    case "early_access":
      return { fa: "زودهنگام", en: "Early Access" };
    case "rumor":
      return { fa: "شایعه و لیک", en: "Rumor & Leak" };
  }
}

function classifyTitle(title: string, defaultCat: NewsCategory = "official"): NewsCategory {
  const lower = title.toLowerCase();
  if (
    lower.includes("leak") ||
    lower.includes("rumor") ||
    lower.includes("rumour") ||
    lower.includes("datamine") ||
    lower.includes("sneak peek") ||
    lower.includes("upcoming")
  ) {
    return "rumor";
  }
  if (
    lower.includes("balance") ||
    lower.includes("buff") ||
    lower.includes("nerf") ||
    lower.includes("tier list") ||
    lower.includes("ranked") ||
    lower.includes("patch") ||
    lower.includes("rework") ||
    lower.includes("meta")
  ) {
    return "balance";
  }
  if (
    lower.includes("early access") ||
    lower.includes("new brawler") ||
    lower.includes("brawler blast") ||
    lower.includes("buffie") ||
    lower.includes("hypercharge") ||
    lower.includes("guide")
  ) {
    return "early_access";
  }
  return defaultCat;
}

function decodeHtml(input: string): string {
  return input
    .replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, "$1")
    .replace(/&amp;/g, "&")
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">")
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'")
    .replace(/&#x27;/g, "'")
    .replace(/&#8217;/g, "’")
    .replace(/&#8211;/g, "–")
    .replace(/&#8212;/g, "—")
    .replace(/<[^>]+>/g, "")
    .replace(/\s+/g, " ")
    .trim();
}

function isSafeImageUrl(url: string | null | undefined): url is string {
  if (!url) return false;
  return (
    url.startsWith("https://") &&
    !url.includes("self") &&
    !url.includes("default") &&
    url.length > 18
  );
}

function contextualIconUrl(title: string, category: NewsCategory, idx: number, cdnBase?: string): string {
  const cdn = buildCdnUrls(cdnBase);
  const t = title.toLowerCase();
  if (t.includes("ranked") || t.includes("esports") || t.includes("bsc") || t.includes("world finals") || t.includes("matcherino")) {
    return cdn.rankedEmblem(t.includes("world finals") ? "Pro" : "Masters");
  }
  if (t.includes("prestige")) return cdn.prestigeEmblem(3);
  if (t.includes("fame") || t.includes("starr force")) return cdn.recordIcon(12);
  if (t.includes("brawl ball")) return cdn.gameMode(48000005);
  if (t.includes("knockout")) return cdn.gameMode(48000020);
  if (t.includes("showdown")) return cdn.gameMode(48000006);
  if (t.includes("heist")) return cdn.gameMode(48000002);
  if (t.includes("bounty")) return cdn.gameMode(48000003);
  if (t.includes("hot zone")) return cdn.gameMode(48000017);
  if (category === "rumor") return [cdn.boxIcon(5), cdn.boxIcon(4), cdn.recordIcon(10)][idx % 3];
  if (category === "balance") return [cdn.recordIcon(11), cdn.rankedEmblem("Legendary"), cdn.recordIcon(12)][idx % 3];
  if (category === "early_access") return [cdn.boxIcon(4), cdn.boxIcon(5)][idx % 2];
  return [cdn.rankedEmblem("Masters"), cdn.boxIcon(5), cdn.gameMode(48000005)][idx % 3];
}

function parseSafeIsoDate(raw: string | undefined): string {
  if (!raw) return new Date().toISOString();
  const parsed = Date.parse(raw);
  if (!Number.isFinite(parsed)) return new Date().toISOString();
  return new Date(parsed).toISOString();
}

async function fetchSupercellOfficialBlog(cdnBase?: string): Promise<NewsArticleItem[]> {
  try {
    const res = await fetch("https://supercell.com/brawlstars/en/blog/", {
      headers: {
        "User-Agent": "StarrIQ-News/1.3.1",
        Accept: "text/html,application/xhtml+xml",
      },
      signal: AbortSignal.timeout(6500),
    });
    if (!res.ok) {
      console.warn(JSON.stringify({ message: "news_supercell_non_200", status: res.status }));
      return [];
    }
    const html = await res.text();
    const match = /<script id="__NEXT_DATA__"[^>]*>([\s\S]*?)<\/script>/i.exec(html);
    if (!match?.[1]) {
      console.warn(JSON.stringify({ message: "news_supercell_no_next_data" }));
      return [];
    }

    const nextData = JSON.parse(match[1]) as {
      props?: {
        pageProps?: {
          articles?: Array<{
            id?: string;
            title?: string;
            descriptionForNewsArchive?: string | null;
            linkUrl?: string;
            publishDate?: string;
            thumbnail?: { imgUrl?: string } | null;
          }>;
        };
      };
    };

    const articles = nextData.props?.pageProps?.articles ?? [];
    const out: NewsArticleItem[] = [];
    for (let i = 0; i < articles.length; i++) {
      const a = articles[i];
      const title = (a.title ?? "").trim();
      if (!title || !a.linkUrl) continue;
      const url = a.linkUrl.startsWith("http")
        ? a.linkUrl
        : `https://supercell.com${a.linkUrl.startsWith("/") ? "" : "/"}${a.linkUrl}`;
      const category = classifyTitle(title, "official");
      const badge = badgeForCategory(category);
      const externalId = `supercell:${a.id ?? a.linkUrl}`;
      const sourceHash = await sha256Hex(`${externalId}|${title.toLowerCase()}`);
      const desc = (a.descriptionForNewsArchive ?? "").trim();
      out.push({
        id: `sc-${a.id ?? i}`,
        externalId,
        sourceHash,
        title,
        titleFa: title,
        summary: desc || "Official Brawl Stars announcement published on Supercell Blog.",
        summaryFa: desc || "اطلاعیه رسمی منتشرشده در وبلاگ براول استارز.",
        category,
        badgeFa: badge.fa,
        badgeEn: badge.en,
        sourceName: "Supercell Blog",
        url,
        imageUrl: isSafeImageUrl(a.thumbnail?.imgUrl)
          ? a.thumbnail!.imgUrl!
          : contextualIconUrl(title, category, i, cdnBase),
        publishedAt: parseSafeIsoDate(a.publishDate),
      });
    }
    return out;
  } catch (err) {
    console.warn(
      JSON.stringify({
        message: "news_supercell_fetch_error",
        error: err instanceof Error ? err.message : String(err),
      })
    );
    return [];
  }
}

async function fetchGoogleNewsRss(
  query: string,
  tagPrefix: string,
  limit: number,
  cdnBase?: string
): Promise<NewsArticleItem[]> {
  try {
    const url = `https://news.google.com/rss/search?q=${encodeURIComponent(query)}&hl=en-US&gl=US&ceid=US:en`;
    const res = await fetch(url, {
      headers: {
        "User-Agent": "StarrIQ-News/1.4.0",
        Accept: "application/rss+xml, application/xml, text/xml;q=0.9",
      },
      signal: AbortSignal.timeout(6500),
    });
    if (!res.ok) {
      console.warn(JSON.stringify({ message: "news_rss_non_200", status: res.status, tagPrefix }));
      return [];
    }
    const xml = await res.text();
    const blocks = xml.match(/<item>[\s\S]*?<\/item>/g) ?? [];
    const out: NewsArticleItem[] = [];

    for (let i = 0; i < blocks.length && out.length < limit; i++) {
      const block = blocks[i];
      const titleRaw = /<title>([\s\S]*?)<\/title>/.exec(block)?.[1] ?? "";
      const linkRaw = /<link>([\s\S]*?)<\/link>/.exec(block)?.[1] ?? "";
      const guidRaw = /<guid[^>]*>([\s\S]*?)<\/guid>/.exec(block)?.[1] ?? "";
      const pubRaw = /<pubDate>([\s\S]*?)<\/pubDate>/.exec(block)?.[1] ?? "";
      const srcRaw = /<source[^>]*>([\s\S]*?)<\/source>/.exec(block)?.[1] ?? "Community Press";
      const mediaRaw = /url="(https:\/\/[^"]+\.(?:jpg|jpeg|png|webp)[^"]*)"/i.exec(block)?.[1];

      let title = decodeHtml(titleRaw);
      const sourceName = decodeHtml(srcRaw) || "Community Press";
      if (title.endsWith(` - ${sourceName}`)) {
        title = title.slice(0, title.length - sourceName.length - 3).trim();
      }
      const lower = title.toLowerCase();
      if (
        !title ||
        lower.length < 14 ||
        lower.includes("redeem code") ||
        lower.includes("free gems") ||
        lower.includes("codes (")
      ) {
        continue;
      }

      const category = classifyTitle(title, "balance");
      const badge = badgeForCategory(category);
      const cleanLink = decodeHtml(linkRaw);
      const externalId = `rss:${decodeHtml(guidRaw) || cleanLink || title.slice(0, 48)}`;
      const sourceHash = await sha256Hex(`${externalId}|${title.toLowerCase()}`);

      out.push({
        id: `${tagPrefix}-${sourceHash.slice(0, 10)}`,
        externalId,
        sourceHash,
        title,
        titleFa: title,
        summary: `Live coverage reported by ${sourceName}. Open to review details or assess account impact.`,
        summaryFa: `گزارش تازه از رسانه ${sourceName}. برای جزئیات بیشتر یا تحلیل اثر روی اکانت باز کن.`,
        category,
        badgeFa: badge.fa,
        badgeEn: badge.en,
        sourceName,
        url: cleanLink,
        imageUrl: isSafeImageUrl(mediaRaw)
          ? mediaRaw
          : contextualIconUrl(title, category, i, cdnBase),
        publishedAt: parseSafeIsoDate(pubRaw),
      });
    }
    return out;
  } catch (err) {
    console.warn(
      JSON.stringify({
        message: "news_rss_fetch_error",
        tagPrefix,
        error: err instanceof Error ? err.message : String(err),
      })
    );
    return [];
  }
}

interface PersianTranslationEntry {
  titleFa: string;
  summaryFa: string;
}

async function enrichWithPersianSummaries(
  items: NewsArticleItem[],
  env: WorkerBindings,
  ctx: WaitUntilContext
): Promise<NewsArticleItem[]> {
  if (items.length === 0) return items;

  const missing: Array<{ index: number; item: NewsArticleItem }> = [];
  const hydrated = items.map((item) => ({ ...item }));

  await Promise.all(
    hydrated.map(async (item, index) => {
      if (!item.sourceHash) return;
      const cached = await env.STARRIQ_KV.get<PersianTranslationEntry>(
        `${TRANSLATION_KV_PREFIX}${item.sourceHash}`,
        "json"
      ).catch(() => null);
      if (cached?.titleFa && cached?.summaryFa) {
        item.titleFa = cached.titleFa;
        item.summaryFa = cached.summaryFa;
      } else {
        missing.push({ index, item });
      }
    })
  );

  const apiKey = env.GEMINI_API_KEY?.trim();
  if (!apiKey || missing.length === 0) return hydrated;

  const batch = missing.slice(0, 8);
  try {
    const client = new GoogleGenAI({ apiKey });
    const model = (env.GEMINI_MODEL || "gemini-3.1-flash-lite").trim();
    const inputLines = batch
      .map((entry, idx) => `${idx}: [${entry.item.sourceName}] ${entry.item.title}`)
      .join("\n");

    const llmCall = client.interactions.create({
      model,
      system_instruction:
        "Translate Brawl Stars headlines into crisp, natural Iranian Persian for gamers. " +
        "Keep proper nouns (brawlers, teams, Matcherino, BSC 2027) in English. " +
        "No invisible directional marks. Keep Persian half-space (ZWNJ) natural. " +
        "Return strict JSON array ONLY: [{\"idx\":0,\"titleFa\":\"...\",\"summaryFa\":\"...\"}]. Keep each summaryFa to 1 short sentence.",
      input: inputLines,
      response_format: {
        type: "text",
        mime_type: "application/json",
        schema: {
          type: "array",
          items: {
            type: "object",
            properties: {
              idx: { type: "integer" },
              titleFa: { type: "string" },
              summaryFa: { type: "string" },
            },
            required: ["idx", "titleFa", "summaryFa"],
          },
        },
      },
      store: false,
      generation_config: {
        temperature: 0.2,
        max_output_tokens: 900,
      },
    }) as Promise<{
      output_text?: string | null;
      steps?: Array<{ type?: string; content?: Array<{ type?: string; text?: string }> }>;
    }>;

    let timer: ReturnType<typeof setTimeout> | undefined;
    const timeoutGuard = new Promise<never>((_, reject) => {
      timer = setTimeout(() => reject(new Error("NEWS_TRANSLATE_TIMEOUT")), 7500);
    });
    const interaction = await Promise.race([llmCall, timeoutGuard]).finally(() => {
      if (timer) clearTimeout(timer);
    });

    const rawJson =
      interaction.output_text?.trim() ||
      (interaction.steps ?? [])
        .filter((s) => s.type === "model_output")
        .flatMap((s) => (s.content ?? []).map((c) => c.text ?? ""))
        .join("")
        .trim();

    if (rawJson) {
      const cleanJson = rawJson.replace(/^```json\s*/i, "").replace(/```$/, "").trim();
      const parsed = JSON.parse(cleanJson) as Array<{ idx: number; titleFa: string; summaryFa: string }>;
      for (const row of parsed) {
        const target = batch[row.idx];
        if (!target || !row.titleFa?.trim()) continue;
        const cleanTitle = row.titleFa.trim().replace(/[\u200E\u200F\u061C\u202A-\u202E\u2066-\u2069\uFEFF]/g, "");
        const cleanSummary = ((row.summaryFa ?? "").trim() || cleanTitle).replace(
          /[\u200E\u200F\u061C\u202A-\u202E\u2066-\u2069\uFEFF]/g,
          ""
        );
        hydrated[target.index].titleFa = cleanTitle;
        hydrated[target.index].summaryFa = cleanSummary;
        if (target.item.sourceHash) {
          ctx.waitUntil(
            env.STARRIQ_KV.put(
              `${TRANSLATION_KV_PREFIX}${target.item.sourceHash}`,
              JSON.stringify({ titleFa: cleanTitle, summaryFa: cleanSummary }),
              { expirationTtl: 60 * 60 * 24 * 14 }
            ).catch(() => {})
          );
        }
      }
    }
  } catch (err) {
    console.warn(
      JSON.stringify({
        message: "news_persian_summary_skipped",
        error: err instanceof Error ? err.message : String(err),
      })
    );
  }

  return hydrated;
}

async function fetchGenericRssFeed(
  feedUrl: string,
  sourceLabel: string,
  tagPrefix: string,
  limit: number,
  options: { requireBrawlKeyword?: boolean; defaultCat?: NewsCategory; cdnBase?: string }
): Promise<NewsArticleItem[]> {
  try {
    const res = await fetch(feedUrl, {
      headers: {
        "User-Agent": "StarrIQ-News/1.4.0",
        Accept: "application/rss+xml, application/xml, text/xml;q=0.9",
      },
      signal: AbortSignal.timeout(6500),
    });
    if (!res.ok) {
      console.warn(JSON.stringify({ message: "news_generic_rss_non_200", status: res.status, sourceLabel }));
      return [];
    }
    const xml = await res.text();
    const blocks = xml.match(/<item>[\s\S]*?<\/item>/g) ?? [];
    const out: NewsArticleItem[] = [];

    for (let i = 0; i < blocks.length && out.length < limit; i++) {
      const block = blocks[i];
      const titleRaw = /<title>([\s\S]*?)<\/title>/.exec(block)?.[1] ?? "";
      const linkRaw = /<link>([\s\S]*?)<\/link>/.exec(block)?.[1] ?? "";
      const descRaw = /<description>([\s\S]*?)<\/description>/.exec(block)?.[1] ?? "";
      const guidRaw = /<guid[^>]*>([\s\S]*?)<\/guid>/.exec(block)?.[1] ?? "";
      const pubRaw = /<pubDate>([\s\S]*?)<\/pubDate>/.exec(block)?.[1] ?? "";
      const mediaRaw =
        /<(?:media:content|enclosure)[^>]+url="(https:\/\/[^"]+\.(?:jpg|jpeg|png|webp)[^"]*)"/i.exec(block)?.[1] ??
        /src="(https:\/\/[^"]+\.(?:jpg|jpeg|png|webp)[^"]*)"/i.exec(descRaw)?.[1];

      const title = decodeHtml(titleRaw);
      const descClean = decodeHtml(descRaw).slice(0, 220);
      const lower = `${title} ${descClean}`.toLowerCase();
      const lowerTitle = title.toLowerCase();
      if (!title || title.length < 12) continue;
      if (lower.includes("redeem code") || lower.includes("free gems") || lower.includes("codes (")) continue;
      if (lowerTitle.includes("google login") || lowerTitle.includes("new design and")) continue;
      if (options.requireBrawlKeyword && !BRAWL_RELEVANCE_REGEX.test(lowerTitle)) continue;

      const category = classifyTitle(title, options.defaultCat ?? "balance");
      const badge = badgeForCategory(category);
      const cleanLink = decodeHtml(linkRaw);
      const externalId = `${tagPrefix}:${decodeHtml(guidRaw) || cleanLink || title.slice(0, 48)}`;
      const sourceHash = await sha256Hex(`${externalId}|${title.toLowerCase()}`);

      out.push({
        id: `${tagPrefix}-${sourceHash.slice(0, 10)}`,
        externalId,
        sourceHash,
        title,
        titleFa: title,
        summary: descClean || `Live update from ${sourceLabel}.`,
        summaryFa: `خبر تازه از ${sourceLabel}. برای جزئیات و بررسی اثر روی اکانت باز کن.`,
        category,
        badgeFa: badge.fa,
        badgeEn: badge.en,
        sourceName: sourceLabel,
        url: cleanLink,
        imageUrl: isSafeImageUrl(mediaRaw)
          ? mediaRaw
          : contextualIconUrl(title, category, i, options.cdnBase),
        publishedAt: parseSafeIsoDate(pubRaw),
      });
    }
    return out;
  } catch (err) {
    console.warn(
      JSON.stringify({
        message: "news_generic_rss_error",
        sourceLabel,
        error: err instanceof Error ? err.message : String(err),
      })
    );
    return [];
  }
}

export async function fetchFreshLiveNewsItems(
  env: WorkerBindings,
  ctx: WaitUntilContext
): Promise<NewsArticleItem[]> {
  const settled = await Promise.allSettled([
    fetchSupercellOfficialBlog(env.BRAWLIFY_CDN_BASE),
    fetchGenericRssFeed("https://brawlhub.gg/feed/", "BrawlHub", "bhub", 10, {
      defaultCat: "balance",
      cdnBase: env.BRAWLIFY_CDN_BASE,
    }),
    fetchGenericRssFeed("https://www.pocketgamer.com/brawl-stars/rss/", "PocketGamer", "pgbs", 10, {
      requireBrawlKeyword: true,
      defaultCat: "official",
      cdnBase: env.BRAWLIFY_CDN_BASE,
    }),
    fetchGoogleNewsRss('"Brawl Stars" when:7d', "gn7", 8, env.BRAWLIFY_CDN_BASE),
    fetchGoogleNewsRss(
      '"Brawl Stars" (update OR balance OR brawler OR patch OR leak OR esports) when:14d',
      "gn14",
      8,
      env.BRAWLIFY_CDN_BASE
    ),
  ]);

  const raw: NewsArticleItem[] = [];
  for (const s of settled) {
    if (s.status === "fulfilled" && s.value.length > 0) {
      raw.push(...s.value);
    }
  }

  const seenHash = new Set<string>();
  const seenTitle = new Set<string>();
  const deduped: NewsArticleItem[] = [];
  for (const item of raw) {
    const titleKey = item.title.toLowerCase().replace(/[^a-z0-9]/g, "").slice(0, 42);
    if (!titleKey || (item.sourceHash && seenHash.has(item.sourceHash)) || seenTitle.has(titleKey)) continue;
    if (item.sourceHash) seenHash.add(item.sourceHash);
    seenTitle.add(titleKey);
    deduped.push(item);
  }

  // Strict newest-first sort by parsed epoch timestamp
  deduped.sort((a, b) => (Date.parse(b.publishedAt) || 0) - (Date.parse(a.publishedAt) || 0));

  // Drop stale (>60 days) entries when fresh coverage exists
  const nowMs = Date.now();
  const fresh = deduped.filter((item) => {
    const ts = Date.parse(item.publishedAt);
    return Number.isFinite(ts) && nowMs - ts <= MAX_ARTICLE_AGE_MS;
  });
  const finalPool = fresh.length >= 4 ? fresh : deduped;

  const top = finalPool.slice(0, 20);
  return enrichWithPersianSummaries(top, env, ctx);
}

export async function getLiveNewsFeed(
  env: WorkerBindings,
  ctx: WaitUntilContext,
  categoryFilter?: string,
  options?: { forceRefresh?: boolean }
): Promise<NewsResponse> {
  let payload: NewsResponse | null = null;

  if (!options?.forceRefresh) {
    payload = await env.STARRIQ_KV.get<NewsResponse>(NEWS_KV_KEY, "json").catch(() => null);
    if (payload && payload.items.length > 0) {
      payload = { ...payload, source: "kv_cache" };
    }
  }

  if (!payload || payload.items.length === 0) {
    const liveItems = await fetchFreshLiveNewsItems(env, ctx);
    if (liveItems.length > 0) {
      payload = {
        count: liveItems.length,
        updatedAt: new Date().toISOString(),
        items: liveItems,
        source: "live_aggregated",
      };
      ctx.waitUntil(
        env.STARRIQ_KV.put(NEWS_KV_KEY, JSON.stringify(payload), {
          expirationTtl: NEWS_CACHE_TTL_SECONDS,
        }).catch(() => {})
      );
    } else {
      // Honest recovery fallback: check persisted real alerts in Supabase (never hardcoded fake news!)
      const dbAlerts = await listRecentSmartAlerts(15, env).catch(() => ({ items: [] }));
      if (dbAlerts.items.length > 0) {
        const mapped: NewsArticleItem[] = dbAlerts.items.map((r) => {
          const cat: NewsCategory =
            r.category === "event" ? "official" : (r.category as NewsCategory);
          const badge = badgeForCategory(cat);
          return {
            id: r.id ?? r.external_id,
            externalId: r.external_id,
            sourceHash: r.source_hash,
            title: r.title,
            titleFa: r.title_fa,
            summary: r.summary,
            summaryFa: r.summary_fa,
            category: cat,
            badgeFa: badge.fa,
            badgeEn: badge.en,
            sourceName: r.source_name,
            url: r.url,
            imageUrl: r.image_url ?? contextualIconUrl(r.title, cat, 0, env.BRAWLIFY_CDN_BASE),
            publishedAt: r.published_at,
          };
        });
        payload = {
          count: mapped.length,
          updatedAt: new Date().toISOString(),
          items: mapped,
          source: "supabase_cache",
        };
      } else {
        payload = {
          count: 0,
          updatedAt: new Date().toISOString(),
          items: [],
          source: "unavailable",
        };
      }
    }
  }

  const filter = categoryFilter?.trim().toLowerCase();
  if (filter && ["official", "balance", "early_access", "rumor"].includes(filter)) {
    const filtered = payload.items.filter((i) => i.category === filter);
    return { ...payload, count: filtered.length, items: filtered };
  }
  return payload;
}
