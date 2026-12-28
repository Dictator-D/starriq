import type { NewsArticleItem, NewsCategory, NewsResponse, WaitUntilContext, WorkerBindings } from "../types.js";
import { buildCdnUrls } from "./brawlify.js";

const NEWS_CACHE_TTL_SECONDS = 1800;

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

function classifyTitle(title: string): NewsCategory {
  const lower = title.toLowerCase();
  if (lower.includes("leak") || lower.includes("rumor") || lower.includes("concept") || lower.includes("sneak")) {
    return "rumor";
  }
  if (lower.includes("balance") || lower.includes("buff") || lower.includes("nerf") || lower.includes("tier list") || lower.includes("meta")) {
    return "balance";
  }
  if (lower.includes("early access") || lower.includes("new brawler") || lower.includes("box") || lower.includes("rey") || lower.includes("ruby") || lower.includes("thunder")) {
    return "early_access";
  }
  return "official";
}

function decodeHtmlEntities(input: string): string {
  return input
    .replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, "$1")
    .replace(/&amp;/g, "&")
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">")
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'")
    .replace(/<[^>]+>/g, "")
    .trim();
}

function curatedSeason57News(cdnBase?: string): NewsArticleItem[] {
  const cdn = buildCdnUrls(cdnBase);
  return [
    {
      id: "s57-brawlidays",
      title: "Season 57 Brawlidays 2026 & Calendar Rewards",
      titleFa: "سیزن ۵۷ برالیدیز ۲۰۲۶ و جوایز تقویم زمستانی",
      summary: "Brawlidays brings festive winter tracks, Santa Squeak and Nutcracker Draco skins, plus daily calendar rewards running through January 7, 2027.",
      summaryFa: "سیزن برالیدیز با جوایز روزانه تقویم، اسکین‌های Santa Squeak و Nutcracker Draco و چالش‌های ویژه زمستانی تا ۷ ژانویه ۲۰۲۷ فعال است.",
      category: "official",
      badgeFa: "رسمی",
      badgeEn: "Official",
      sourceName: "StarrIQ Dispatch",
      url: "https://supercell.com/brawlstars/en/blog/",
      imageUrl: cdn.brawlerPortrait(16000110),
      publishedAt: "2026-12-03T08:00:00Z",
    },
    {
      id: "s57-ranked-p11",
      title: "Ranked Rework: Power 11 Required at Every Tier",
      titleFa: "تغییر بزرگ رنکد: الزام پاور ۱۱ در تمام لیگ‌ها",
      summary: "Ranked now requires Power 11 brawlers at every rank, unlocks at 5,000 trophies, provides 6 free maxed brawlers each season, and drops only 2 ranks on reset.",
      summaryFa: "رنکد حالا از ۵,۰۰۰ کاپ باز می‌شود، در تمام رده‌ها پاور ۱۱ نیاز دارد، ۶ براولر مکس رایگان در اختیار می‌گذارد و در ریست سیزن فقط ۲ رده کاهش می‌دهد.",
      category: "official",
      badgeFa: "رسمی",
      badgeEn: "Official",
      sourceName: "Patch Notes",
      url: "https://supercell.com/brawlstars/en/blog/game-updates/release-notes-november-2026/",
      imageUrl: cdn.rankedEmblem("Masters"),
      publishedAt: "2026-11-11T10:00:00Z",
    },
    {
      id: "s57-balance-meta",
      title: "December 2026 Balance Meta Shifts: Draco, Hank & Mandy",
      titleFa: "تغییرات متای دسامبر ۲۰۲۶: Draco، Hank و Mandy",
      summary: "Health buffs lifted Hank to top Hot Zone control, Draco Super damage jumped significantly, and Mandy rework keeps focus longer for Bounty and Knockout pushes.",
      summaryFa: "باف جان Hank آن را به صدر Hot Zone رساند، دمیج سوپر Draco جهش چشمگیری داشت و ری‌ورک Mandy آن را در Bounty و Knockout فوق‌العاده خطرناک کرده است.",
      category: "balance",
      badgeFa: "متا و بالانس",
      badgeEn: "Balance",
      sourceName: "Meta Tracker",
      url: "https://brawlhub.gg/balance-changes/",
      imageUrl: cdn.brawlerBorderless(16000065),
      publishedAt: "2026-12-24T09:00:00Z",
    },
    {
      id: "s57-thunder-frogs-rey-ruby",
      title: "New Brawlers: Thunder Frogs, Rey & Ruby Early Access Boxes",
      titleFa: "براولرهای جدید: Thunder Frogs، Rey و Ruby و باکس‌های زودهنگام",
      summary: "Legendary Artillery Thunder Frogs and Mythic Power-Couple duo Rey & Ruby enter the arena with ticketed event boxes and Advent Calendar free unlock pick.",
      summaryFa: "براولر افسانه‌ای Thunder Frogs و زوج میتیک Rey و Ruby با مکانیک لینک تیمی، رویداد باکس‌های زودهنگام و انتخاب رایگان تقویم برالیدیز اضافه شدند.",
      category: "early_access",
      badgeFa: "زودهنگام",
      badgeEn: "Early Access",
      sourceName: "Starr Road Watch",
      url: "https://supercell.com/brawlstars/en/blog/",
      imageUrl: cdn.boxIcon(4),
      publishedAt: "2026-12-15T12:00:00Z",
    },
    {
      id: "s57-jan2027-rumors",
      title: "Community Rumor: January 2027 Balance Patch Preview",
      titleFa: "شایعه و لیک: تغییرات احتمالی بالانس ژانویه ۲۰۲۷",
      summary: "Unconfirmed community tracking points to minor adjustments targeting high-ban controllers and underperforming tanks after Brawlidays concludes.",
      summaryFa: "برخی گزارش‌های تاییدنشده کامیونیتی از احتمال تعدیل کنترلرهای پربن در رنکد و باف تانک‌های ضعیف‌تر پس از پایان برالیدیز خبر می‌دهند.",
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

async function fetchRssItems(query: string, cdnBase?: string): Promise<NewsArticleItem[]> {
  const cdn = buildCdnUrls(cdnBase);
  const url = `https://news.google.com/rss/search?q=${encodeURIComponent(query)}&hl=en-US&gl=US&ceid=US:en`;
  const res = await fetch(url, {
    headers: {
      "User-Agent": "Mozilla/5.0 (compatible; StarrIQ/1.2)",
      Accept: "application/rss+xml, application/xml, text/xml;q=0.9, */*;q=0.8",
    },
    signal: AbortSignal.timeout(7000),
  });
  if (!res.ok) return [];
  const xml = await res.text();
  const rawItems = xml.match(/<item>[\s\S]*?<\/item>/g) ?? [];
  const fallbackIcons = [
    cdn.boxIcon(5),
    cdn.boxIcon(4),
    cdn.brawlerBorderless(16000110),
    cdn.brawlerBorderless(16000109),
    cdn.rankedEmblem("Legendary"),
  ];

  const out: NewsArticleItem[] = [];
  for (let i = 0; i < Math.min(rawItems.length, 6); i++) {
    const block = rawItems[i];
    const titleRaw = /<title>([\s\S]*?)<\/title>/.exec(block)?.[1] ?? "";
    const linkRaw = /<link>([\s\S]*?)<\/link>/.exec(block)?.[1] ?? "";
    const pubRaw = /<pubDate>([\s\S]*?)<\/pubDate>/.exec(block)?.[1] ?? "";
    const srcRaw = /<source[^>]*>([\s\S]*?)<\/source>/.exec(block)?.[1] ?? "Community Feed";

    let title = decodeHtmlEntities(titleRaw);
    const sourceName = decodeHtmlEntities(srcRaw) || "Community Feed";
    if (title.endsWith(` - ${sourceName}`)) {
      title = title.slice(0, title.length - sourceName.length - 3).trim();
    }
    if (!title || title.toLowerCase().includes("codes")) continue;

    const category = classifyTitle(title);
    const badge = badgeForCategory(category);
    const parsedDate = pubRaw ? new Date(pubRaw).toISOString() : new Date().toISOString();

    out.push({
      id: `rss-${category}-${i}-${title.slice(0, 12).replace(/[^a-zA-Z0-9]/g, "")}`,
      title,
      titleFa: title,
      summary: `Live coverage from ${sourceName}. Tap to read or analyze how this impacts your account.`,
      summaryFa: `گزارش زنده از منبع ${sourceName}. برای مطالعه کامل یا تحلیل تاثیر این خبر روی اکانت خود کلیک کنید.`,
      category,
      badgeFa: badge.fa,
      badgeEn: badge.en,
      sourceName,
      url: decodeHtmlEntities(linkRaw),
      imageUrl: fallbackIcons[i % fallbackIcons.length],
      publishedAt: parsedDate,
    });
  }
  return out;
}

export async function getLiveNewsFeed(
  env: WorkerBindings,
  ctx: WaitUntilContext,
  categoryFilter?: string
): Promise<NewsResponse> {
  const kvKey = "news:feed:v2";
  let payload = await env.STARRIQ_KV.get<NewsResponse>(kvKey, "json").catch(() => null);

  if (!payload || !payload.items || payload.items.length === 0) {
    const curated = curatedSeason57News(env.BRAWLIFY_CDN_BASE);
    let liveRss: NewsArticleItem[] = [];
    try {
      const [updates, leaks] = await Promise.all([
        fetchRssItems("Brawl Stars update OR balance changes OR Brawl Talk", env.BRAWLIFY_CDN_BASE).catch(() => []),
        fetchRssItems("Brawl Stars leak OR new brawler OR early access", env.BRAWLIFY_CDN_BASE).catch(() => []),
      ]);
      liveRss = [...updates, ...leaks];
    } catch {
      liveRss = [];
    }

    const seenTitles = new Set<string>();
    const merged: NewsArticleItem[] = [];
    for (const item of [...curated, ...liveRss]) {
      const key = item.title.toLowerCase().slice(0, 36);
      if (seenTitles.has(key)) continue;
      seenTitles.add(key);
      merged.push(item);
    }

    merged.sort((a, b) => b.publishedAt.localeCompare(a.publishedAt));

    payload = {
      count: merged.length,
      updatedAt: new Date().toISOString(),
      items: merged.slice(0, 18),
      source: liveRss.length > 0 ? "live_aggregated" : "curated_fallback",
    };

    ctx.waitUntil(
      env.STARRIQ_KV.put(kvKey, JSON.stringify(payload), {
        expirationTtl: liveRss.length > 0 ? NEWS_CACHE_TTL_SECONDS : 120,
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
