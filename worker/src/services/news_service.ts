import type {
  NewsArticleItem,
  NewsCategory,
  NewsResponse,
  WaitUntilContext,
  WorkerBindings,
} from "../types.js";
import { buildCdnUrls } from "./brawlify.js";

const NEWS_CACHE_TTL_SECONDS = 1200;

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
    lower.includes("meta") ||
    lower.includes("rework")
  ) {
    return "balance";
  }
  if (
    lower.includes("early access") ||
    lower.includes("new brawler") ||
    lower.includes("brawler blast") ||
    lower.includes("buffie") ||
    lower.includes("rey") ||
    lower.includes("ruby") ||
    lower.includes("thunder")
  ) {
    return "early_access";
  }
  return defaultCat;
}

function contextualFallbackImage(title: string, category: NewsCategory, idx: number, cdnBase?: string): string {
  const cdn = buildCdnUrls(cdnBase);
  const t = title.toLowerCase();
  if (t.includes("mandy")) return cdn.brawlerPortrait(16000065);
  if (t.includes("hank")) return cdn.brawlerPortrait(16000069);
  if (t.includes("draco")) return cdn.brawlerPortrait(16000080);
  if (t.includes("kenji")) return cdn.brawlerPortrait(16000085);
  if (t.includes("thunder") || t.includes("frog")) return cdn.brawlerPortrait(16000111);
  if (t.includes("rey")) return cdn.brawlerPortrait(16000112);
  if (t.includes("ruby")) return cdn.brawlerPortrait(16000113);
  if (t.includes("vince")) return cdn.brawlerPortrait(16000110);
  if (t.includes("cosmo")) return cdn.brawlerPortrait(16000109);
  if (t.includes("nori")) return cdn.brawlerPortrait(16000107);
  if (t.includes("ranked") || t.includes("pro rank") || t.includes("masters")) {
    return cdn.rankedEmblem(t.includes("pro") ? "Pro" : "Masters");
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
  if (category === "balance") return [cdn.recordIcon(11), cdn.rankedEmblem("Legendary"), cdn.brawlerPortrait(16000080)][idx % 3];
  if (category === "early_access") return [cdn.boxIcon(4), cdn.brawlerPortrait(16000112), cdn.brawlerPortrait(16000111)][idx % 3];
  return [cdn.rankedEmblem("Masters"), cdn.boxIcon(5), cdn.gameMode(48000005), cdn.recordIcon(12)][idx % 4];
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
    .replace(/<[^>]+>/g, "")
    .trim();
}

function isSafeImageUrl(url: string | undefined): url is string {
  if (!url) return false;
  return url.startsWith("https://") && !url.includes("self") && !url.includes("default") && url.length > 16;
}

async function fetchRedditFeed(
  subreddit: string,
  defaultCategory: NewsCategory,
  cdnBase?: string
): Promise<NewsArticleItem[]> {
  const res = await fetch(`https://www.reddit.com/r/${subreddit}/hot.json?limit=6`, {
    headers: {
      "User-Agent": "StarrIQ-Feed/1.3 (news aggregator)",
      Accept: "application/json",
    },
    signal: AbortSignal.timeout(4500),
  });
  if (!res.ok) return [];
  const data = (await res.json()) as {
    data?: {
      children?: Array<{
        data?: {
          id?: string;
          title?: string;
          selftext?: string;
          permalink?: string;
          thumbnail?: string;
          created_utc?: number;
          stickied?: boolean;
          preview?: { images?: Array<{ source?: { url?: string } }> };
        };
      }>;
    };
  };

  const out: NewsArticleItem[] = [];
  const children = data.data?.children ?? [];
  for (let i = 0; i < children.length; i++) {
    const post = children[i].data;
    if (!post?.title || post.stickied) continue;
    const category = classifyTitle(post.title, defaultCategory);
    const badge = badgeForCategory(category);
    const previewUrl = decodeHtml(post.preview?.images?.[0]?.source?.url ?? "");
    const rawThumb = isSafeImageUrl(previewUrl)
      ? previewUrl
      : isSafeImageUrl(post.thumbnail)
      ? post.thumbnail
      : contextualFallbackImage(post.title, category, i, cdnBase);

    const summary = (post.selftext ?? "").trim().slice(0, 220);
    out.push({
      id: `rd-${subreddit}-${post.id ?? i}`,
      title: post.title.trim(),
      titleFa: post.title.trim(),
      summary: summary || `Live community report from r/${subreddit}. Tap to view full details or analyze impact.`,
      summaryFa: summary || `گزارش زنده کامیونیتی از r/${subreddit}. برای بررسی جزئیات یا تاثیر روی اکانتت ضربه بزن.`,
      category,
      badgeFa: badge.fa,
      badgeEn: badge.en,
      sourceName: `r/${subreddit}`,
      url: post.permalink ? `https://www.reddit.com${post.permalink}` : `https://www.reddit.com/r/${subreddit}`,
      imageUrl: rawThumb,
      publishedAt: post.created_utc
        ? new Date(post.created_utc * 1000).toISOString()
        : new Date().toISOString(),
    });
  }
  return out;
}

async function fetchSearchRss(query: string, cdnBase?: string): Promise<NewsArticleItem[]> {
  const url = `https://news.google.com/rss/search?q=${encodeURIComponent(query)}&hl=en-US&gl=US&ceid=US:en`;
  const res = await fetch(url, {
    headers: {
      "User-Agent": "Mozilla/5.0 (compatible; StarrIQ/1.3)",
      Accept: "application/rss+xml, application/xml, text/xml;q=0.9, */*;q=0.8",
    },
    signal: AbortSignal.timeout(4500),
  });
  if (!res.ok) return [];
  const xml = await res.text();
  const rawItems = xml.match(/<item>[\s\S]*?<\/item>/g) ?? [];
  const out: NewsArticleItem[] = [];
  for (let i = 0; i < Math.min(rawItems.length, 6); i++) {
    const block = rawItems[i];
    const titleRaw = /<title>([\s\S]*?)<\/title>/.exec(block)?.[1] ?? "";
    const linkRaw = /<link>([\s\S]*?)<\/link>/.exec(block)?.[1] ?? "";
    const pubRaw = /<pubDate>([\s\S]*?)<\/pubDate>/.exec(block)?.[1] ?? "";
    const srcRaw = /<source[^>]*>([\s\S]*?)<\/source>/.exec(block)?.[1] ?? "Community Feed";
    const mediaRaw = /url="(https:\/\/[^"]+\.(?:jpg|jpeg|png|webp)[^"]*)"/i.exec(block)?.[1];

    let title = decodeHtml(titleRaw);
    const sourceName = decodeHtml(srcRaw) || "Community Feed";
    if (title.endsWith(` - ${sourceName}`)) {
      title = title.slice(0, title.length - sourceName.length - 3).trim();
    }
    if (!title || title.toLowerCase().includes("redeem codes")) continue;
    const category = classifyTitle(title);
    const badge = badgeForCategory(category);
    out.push({
      id: `rss-${category}-${i}-${title.slice(0, 10).replace(/[^a-zA-Z0-9]/g, "")}`,
      title,
      titleFa: title,
      summary: `Live coverage from ${sourceName}. Tap to read or inspect its impact on your account.`,
      summaryFa: `پوشش زنده از منبع ${sourceName}. برای مطالعه و تحلیل تاثیر روی اکانتت ضربه بزن.`,
      category,
      badgeFa: badge.fa,
      badgeEn: badge.en,
      sourceName,
      url: decodeHtml(linkRaw),
      imageUrl: isSafeImageUrl(mediaRaw) ? mediaRaw : contextualFallbackImage(title, category, i, cdnBase),
      publishedAt: pubRaw ? new Date(pubRaw).toISOString() : new Date().toISOString(),
    });
  }
  return out;
}

async function fetchBrawlApiLatestReleases(cdnBase?: string): Promise<NewsArticleItem[]> {
  const res = await fetch("https://api.brawlapi.com/v1/brawlers", {
    headers: { "User-Agent": "StarrIQ-Feed/1.3" },
    signal: AbortSignal.timeout(4500),
  });
  if (!res.ok) return [];
  const data = (await res.json()) as {
    list?: Array<{ id: number; name: string; rarity?: { name?: string }; class?: { name?: string }; imageUrl2?: string }>;
  };
  const newest = (data.list ?? []).slice().sort((a, b) => b.id - a.id).slice(0, 2);
  const cdn = buildCdnUrls(cdnBase);
  return newest.map((b) => ({
    id: `release-${b.id}`,
    title: `New Arrival Spotlight: ${b.name} (${b.rarity?.name ?? "New"})`,
    titleFa: `معرفی براولر تازه: ${b.name} (${b.class?.name ?? ""})`,
    summary: `${b.name} is one of the latest additions tracked in the live roster. Check Brawler Blast & unlock cost before spending credits.`,
    summaryFa: `${b.name} یکی از جدیدترین براولرهای اضافه‌شده به بازیه. قبل از خرج کردیت تو Brawler Blast شرایطش رو چک کن.`,
    category: "early_access",
    badgeFa: "زودهنگام",
    badgeEn: "Early Access",
    sourceName: "Live Roster Feed",
    url: "https://supercell.com/brawlstars/en/blog/",
    imageUrl: isSafeImageUrl(b.imageUrl2) ? b.imageUrl2 : cdn.brawlerPortrait(b.id),
    publishedAt: new Date(Date.now() - 86400 * 1000).toISOString(),
  }));
}

async function fetchOfficialBlogCards(cdnBase?: string): Promise<NewsArticleItem[]> {
  const res = await fetch("https://supercell.com/en/games/brawlstars/blog/", {
    headers: { "User-Agent": "Mozilla/5.0 (compatible; StarrIQ/1.3)" },
    signal: AbortSignal.timeout(4500),
  });
  if (!res.ok) return [];
  const html = await res.text();
  const matches = html.match(/href="(\/en\/games\/brawlstars\/blog\/[^"]+)"[^>]*>([^<]{12,90})</gi) ?? [];
  const seen = new Set<string>();
  const out: NewsArticleItem[] = [];
  for (let i = 0; i < matches.length && out.length < 3; i++) {
    const m = /href="([^"]+)"[^>]*>([^<]+)</i.exec(matches[i]);
    if (!m) continue;
    const href = `https://supercell.com${m[1]}`;
    const title = decodeHtml(m[2]);
    if (seen.has(href) || title.length < 12) continue;
    seen.add(href);
    const cat = classifyTitle(title, "official");
    const badge = badgeForCategory(cat);
    out.push({
      id: `official-${i}-${title.slice(0, 8).replace(/[^a-zA-Z0-9]/g, "")}`,
      title,
      titleFa: title,
      summary: "Official Brawl Stars blog announcement.",
      summaryFa: "اطلاعیه رسمی وبلاگ براول استارز.",
      category: cat,
      badgeFa: badge.fa,
      badgeEn: badge.en,
      sourceName: "Official Blog",
      url: href,
      imageUrl: contextualFallbackImage(title, cat, i, cdnBase),
      publishedAt: new Date(Date.now() - i * 3600 * 1000).toISOString(),
    });
  }
  return out;
}

function curatedSeasonFallback(cdnBase?: string): NewsArticleItem[] {
  const cdn = buildCdnUrls(cdnBase);
  return [
    {
      id: "s57-brawlidays",
      title: "Season 57 Brawlidays 2026 & Calendar Rewards",
      titleFa: "سیزن ۵۷ برالیدیز ۲۰۲۶ و جوایز تقویم زمستانی",
      summary: "Brawlidays brings winter tracks, seasonal skins, and daily calendar rewards running through January 7, 2027.",
      summaryFa: "سیزن برالیدیز با جوایز روزانه تقویم، اسکین‌های زمستانی و چالش‌های ویژه تا ۷ ژانویه ۲۰۲۷ فعاله.",
      category: "official",
      badgeFa: "رسمی",
      badgeEn: "Official",
      sourceName: "StarrIQ Dispatch",
      url: "https://supercell.com/brawlstars/en/blog/",
      imageUrl: cdn.brawlerPortrait(16000110),
      publishedAt: "2026-12-03T08:00:00Z",
    },
    {
      id: "s57-fame-starr-force",
      title: "Starr Force Fame Tier & Brawler Blast Guide",
      titleFa: "رده جدید Starr Force Fame و راهنمای Brawler Blast",
      summary: "Fame now spans 8 tiers (24 levels) up to Starr Force III at 449,100 credits, while Brawler Blast replaces Starr Road.",
      summaryFa: "سیستم Fame حالا ۸ رده (۲۴ سطح) تا Starr Force III با ۴۴۹,۱۰۰ کردیت داره و Brawler Blast جایگزین Starr Road شده.",
      category: "official",
      badgeFa: "رسمی",
      badgeEn: "Official",
      sourceName: "Progression Watch",
      url: "https://supercell.com/brawlstars/en/blog/",
      imageUrl: cdn.recordIcon(12),
      publishedAt: "2026-12-18T10:00:00Z",
    },
    {
      id: "s57-balance-meta",
      title: "December 2026 Balance Shifts: Draco, Hank & Mandy",
      titleFa: "تغییرات بالانس دسامبر ۲۰۲۶: Draco، Hank و Mandy",
      summary: "Health buffs lifted Hank to Hot Zone dominance, Draco Super burst jumped, and Mandy holds focus longer for open lanes.",
      summaryFa: "باف جان Hank اونو به صدر Hot Zone برد، دمیج سوپر Draco جهش کرد و ری‌ورک Mandy تو مپ‌های باز فوق‌العاده قوی شده.",
      category: "balance",
      badgeFa: "متا و بالانس",
      badgeEn: "Balance",
      sourceName: "Meta Tracker",
      url: "https://brawlhub.gg/balance-changes/",
      imageUrl: cdn.brawlerPortrait(16000065),
      publishedAt: "2026-12-24T09:00:00Z",
    },
    {
      id: "s57-early-access-boxes",
      title: "Thunder Frogs, Rey & Ruby Early Access Boxes",
      titleFa: "باکس‌های زودهنگام Thunder Frogs، Rey و Ruby",
      summary: "Legendary Artillery Thunder Frogs and Mythic duo Rey & Ruby enter the arena via Early Access ticketed event boxes.",
      summaryFa: "براولر افسانه‌ای Thunder Frogs و زوج میتیک Rey و Ruby با باکس‌های رویداد زودهنگام وارد بازی شدن.",
      category: "early_access",
      badgeFa: "زودهنگام",
      badgeEn: "Early Access",
      sourceName: "Brawler Blast Watch",
      url: "https://supercell.com/brawlstars/en/blog/",
      imageUrl: cdn.brawlerPortrait(16000112),
      publishedAt: "2026-12-15T12:00:00Z",
    },
    {
      id: "s57-jan2027-rumor",
      title: "Community Leak Watch: Early January 2027 Balance Preview",
      titleFa: "شایعه و لیک: تغییرات احتمالی بالانس ژانویه ۲۰۲۷",
      summary: "Unconfirmed community tracking hints at small adjustments targeting high-ban Ranked controllers and underperforming tanks.",
      summaryFa: "گزارش‌های تاییدنشده کامیونیتی از تعدیل کنترلرهای پربن رنکد و باف چند تانک ضعیف‌تر در آپدیت بعدی خبر می‌دن.",
      category: "rumor",
      badgeFa: "شایعه و لیک",
      badgeEn: "Rumor & Leak",
      sourceName: "Community Radar",
      url: "https://supercell.com/brawlstars/en/blog/",
      imageUrl: cdn.boxIcon(5),
      publishedAt: "2026-12-26T14:00:00Z",
    },
  ];
}

export async function getLiveNewsFeed(
  env: WorkerBindings,
  ctx: WaitUntilContext,
  categoryFilter?: string
): Promise<NewsResponse> {
  const kvKey = "news:feed:v3";
  let payload = await env.STARRIQ_KV.get<NewsResponse>(kvKey, "json").catch(() => null);

  if (!payload || !payload.items || payload.items.length === 0) {
    const settled = await Promise.allSettled([
      fetchOfficialBlogCards(env.BRAWLIFY_CDN_BASE),
      fetchRedditFeed("BrawlStars", "balance", env.BRAWLIFY_CDN_BASE),
      fetchRedditFeed("BrawlStarsLeaks", "rumor", env.BRAWLIFY_CDN_BASE),
      fetchSearchRss('"Brawl Stars" update OR balance OR leak OR brawlidays', env.BRAWLIFY_CDN_BASE),
      fetchBrawlApiLatestReleases(env.BRAWLIFY_CDN_BASE),
    ]);

    const liveItems: NewsArticleItem[] = [];
    for (const s of settled) {
      if (s.status === "fulfilled" && s.value.length > 0) {
        liveItems.push(...s.value);
      }
    }

    const base = liveItems.length >= 3 ? [...liveItems, ...curatedSeasonFallback(env.BRAWLIFY_CDN_BASE)] : curatedSeasonFallback(env.BRAWLIFY_CDN_BASE);
    const seen = new Set<string>();
    const merged: NewsArticleItem[] = [];
    for (const item of base) {
      const k = item.title.toLowerCase().slice(0, 38);
      if (seen.has(k)) continue;
      seen.add(k);
      merged.push(item);
    }

    merged.sort((a, b) => b.publishedAt.localeCompare(a.publishedAt));

    payload = {
      count: merged.slice(0, 20).length,
      updatedAt: new Date().toISOString(),
      items: merged.slice(0, 20),
      source: liveItems.length > 0 ? "live_aggregated" : "curated_fallback",
    };

    ctx.waitUntil(
      env.STARRIQ_KV.put(kvKey, JSON.stringify(payload), {
        expirationTtl: liveItems.length > 0 ? NEWS_CACHE_TTL_SECONDS : 90,
      }).catch(() => {})
    );
  } else {
    payload = { ...payload, source: "kv_cache" };
  }

  const filter = categoryFilter?.trim().toLowerCase();
  if (filter && ["official", "balance", "early_access", "rumor"].includes(filter)) {
    const filtered = payload.items.filter((i) => i.category === filter);
    return { ...payload, count: filtered.length, items: filtered };
  }
  return payload;
}
