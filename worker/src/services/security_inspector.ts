// Isolated two-layer Link & QR Scam Shield with SSRF protection.

export interface LinkInspectionResult {
  originalUrl: string;
  finalUrl: string;
  finalHost: string;
  verdict: "SAFE" | "SUSPICIOUS" | "SCAM";
  badgeFa: string;
  badgeEn: string;
  purposeFa: string;
  purposeEn: string;
  redFlagsFa: string[];
  redFlagsEn: string[];
  redirectChain: string[];
  isOfficialSupercell: boolean;
}

const OFFICIAL_SUPERCELL_DOMAINS = [
  "link.brawlstars.com",
  "store.supercell.com",
  "id.supercell.com",
  "event.supercell.com",
  "make.supercell.com",
  "creators.supercell.com",
  "brawlstars.com",
  "supercell.com",
];

const SHORTENERS = new Set([
  "bit.ly",
  "tinyurl.com",
  "t.co",
  "cutt.ly",
  "rb.gy",
  "is.gd",
  "goo.gl",
  "ow.ly",
  "shorturl.at",
]);

function isOfficialDomain(host: string): string | null {
  const h = host.toLowerCase().replace(/\.$/, "");
  for (const allowed of OFFICIAL_SUPERCELL_DOMAINS) {
    if (h === allowed || h.endsWith(`.${allowed}`)) return allowed;
  }
  return null;
}

function isPrivateOrBlockedHost(hostname: string): boolean {
  const h = hostname.toLowerCase().replace(/^\[|\]$/g, "");
  if (
    h === "localhost" ||
    h.endsWith(".local") ||
    h.endsWith(".internal") ||
    h === "::1" ||
    h.startsWith("fc") ||
    h.startsWith("fd") ||
    h.startsWith("fe80")
  ) {
    return true;
  }
  const ipv4 = /^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$/.exec(h);
  if (ipv4) {
    const a = Number(ipv4[1]);
    const b = Number(ipv4[2]);
    if (a === 10 || a === 127 || a === 0) return true;
    if (a === 169 && b === 254) return true;
    if (a === 172 && b >= 16 && b <= 31) return true;
    if (a === 192 && b === 168) return true;
  }
  return false;
}

function detectStaticFlags(urlObj: URL): { fa: string[]; en: string[]; hardScam: boolean } {
  const fa: string[] = [];
  const en: string[] = [];
  let hardScam = false;
  const host = urlObj.hostname.toLowerCase();
  const full = urlObj.href.toLowerCase();

  if (urlObj.protocol !== "https:") {
    fa.push("پروتکل ناامن HTTP (فاقد رمزنگاری HTTPS)");
    en.push("Insecure HTTP protocol (no HTTPS encryption)");
  }
  if (host.includes("xn--")) {
    hardScam = true;
    fa.push("دامنه دارای کدگذاری Punycode / شبه-نویسه (احتمال بالای جعل)");
    en.push("Punycode homograph domain detected");
  }
  const impersonationPatterns = [
    /bravv?l/,
    /braw1/,
    /superce11/,
    /supercel[^l]/,
    /free[-_]?gems/,
    /brawl[-_]?gems/,
    /brawlstars[-_.](?!com$)/,
    /claim[-_]?gems/,
    /starr[-_]?free/,
  ];
  if (!isOfficialDomain(host) && impersonationPatterns.some((re) => re.test(host) || re.test(full))) {
    hardScam = true;
    fa.push("الگوی کلاسیک جعل برند یا وعده جم رایگان شناسایی شد");
    en.push("Brand impersonation or free-gems scam pattern");
  }
  if (!isOfficialDomain(host) && /\/(login|verify[-_]?id|signin|claim|free[-_]?gems|password)/i.test(urlObj.pathname)) {
    hardScam = true;
    fa.push("مسیر مشکوک برای سرقت اکانت یا ورود جعلی");
    en.push("Suspicious credential-harvesting path");
  }
  if (SHORTENERS.has(host)) {
    fa.push("لینک کوتاه‌شده — مقصد نهایی نیاز به بررسی دارد");
    en.push("Shortened URL hiding the true destination");
  }

  return { fa, en, hardScam };
}

function purposeForOfficial(matchedDomain: string): { fa: string; en: string } {
  switch (matchedDomain) {
    case "link.brawlstars.com":
      return {
        fa: "لینک رسمی درون‌بازی (کد هدیه، QR جایزه یا کد کریتور) — مستقیماً در بازی باز می‌شود و هرگز رمز نمی‌خواهد.",
        en: "Official in-game deep link (voucher, QR reward, or creator code). Never asks for web login.",
      };
    case "store.supercell.com":
      return {
        fa: "فروشگاه رسمی وب Supercell (توجه: کدهای رسمی استور جم رایگان نمی‌دهند).",
        en: "Official Supercell Web Store (note: official store codes do not give free Gems).",
      };
    default:
      return {
        fa: `دامنه رسمی و تأییدشده اکوسیستم (${matchedDomain}).`,
        en: `Verified official domain (${matchedDomain}).`,
      };
  }
}

export async function inspectLinkSafely(rawUrl: string): Promise<LinkInspectionResult> {
  const trimmed = rawUrl.trim();
  const normalized = /^https?:\/\//i.test(trimmed) ? trimmed : `https://${trimmed}`;

  let currentUrl: URL;
  try {
    currentUrl = new URL(normalized);
  } catch {
    return {
      originalUrl: trimmed,
      finalUrl: trimmed,
      finalHost: "",
      verdict: "SCAM",
      badgeFa: "لینک نامعتبر",
      badgeEn: "Invalid URL",
      purposeFa: "فرمت این لینک معتبر نیست.",
      purposeEn: "Malformed or invalid URL syntax.",
      redFlagsFa: ["آدرس اینترنتی قابل تجزیه نیست."],
      redFlagsEn: ["URL syntax could not be parsed."],
      redirectChain: [trimmed],
      isOfficialSupercell: false,
    };
  }

  if (currentUrl.protocol !== "https:" && currentUrl.protocol !== "http:") {
    return {
      originalUrl: trimmed,
      finalUrl: currentUrl.href,
      finalHost: currentUrl.hostname,
      verdict: "SCAM",
      badgeFa: "اسکم / خطرناک",
      badgeEn: "Blocked Scheme",
      purposeFa: "پروتکل غیرمجاز شناسایی شد.",
      purposeEn: "Unsupported or unsafe URI scheme.",
      redFlagsFa: [`پروتکل غیرعادی: ${currentUrl.protocol}`],
      redFlagsEn: [`Unsafe scheme: ${currentUrl.protocol}`],
      redirectChain: [currentUrl.href],
      isOfficialSupercell: false,
    };
  }

  const redirectChain: string[] = [currentUrl.href];
  const flagsFa: string[] = [];
  const flagsEn: string[] = [];
  let hardScam = false;

  const initialStatic = detectStaticFlags(currentUrl);
  flagsFa.push(...initialStatic.fa);
  flagsEn.push(...initialStatic.en);
  if (initialStatic.hardScam) hardScam = true;

  // Layer 2: SSRF-safe manual redirect unmasking (max 5 hops, headers-only, 4s timeout)
  for (let hop = 0; hop < 5; hop++) {
    if (isPrivateOrBlockedHost(currentUrl.hostname)) {
      hardScam = true;
      flagsFa.push("آدرس مقصد روی شبکه داخلی/خصوصی مسدود شد");
      flagsEn.push("Blocked private/loopback network target");
      break;
    }
    try {
      let res = await fetch(currentUrl.href, {
        method: "HEAD",
        redirect: "manual",
        headers: { "User-Agent": "StarrIQ-Shield/1.3" },
        signal: AbortSignal.timeout(3500),
      });
      if (res.status === 405 || res.status === 403) {
        res = await fetch(currentUrl.href, {
          method: "GET",
          redirect: "manual",
          headers: { "User-Agent": "StarrIQ-Shield/1.3" },
          signal: AbortSignal.timeout(3500),
        });
      }
      const loc = res.headers.get("location");
      if (res.status >= 300 && res.status < 400 && loc) {
        const nextUrl = new URL(loc, currentUrl.href);
        if (isPrivateOrBlockedHost(nextUrl.hostname)) {
          hardScam = true;
          flagsFa.push("ریدایرکت به شبکه داخلی مسدود شد");
          flagsEn.push("Redirect to internal network blocked");
          break;
        }
        redirectChain.push(nextUrl.href);
        currentUrl = nextUrl;
        const hopFlags = detectStaticFlags(currentUrl);
        flagsFa.push(...hopFlags.fa);
        flagsEn.push(...hopFlags.en);
        if (hopFlags.hardScam) hardScam = true;
        continue;
      }
      break;
    } catch {
      // Upstream unreachable — rely cleanly on static analysis
      break;
    }
  }

  const uniqueFa = [...new Set(flagsFa)];
  const uniqueEn = [...new Set(flagsEn)];
  const official = isOfficialDomain(currentUrl.hostname);

  if (hardScam) {
    return {
      originalUrl: trimmed,
      finalUrl: currentUrl.href,
      finalHost: currentUrl.hostname,
      verdict: "SCAM",
      badgeFa: "فیشینگ و اسکم قطعی!",
      badgeEn: "Confirmed Phishing / Scam",
      purposeFa: "به هیچ‌وجه ایمیل، رمز یا کد تأیید خود را در این صفحه وارد نکنید.",
      purposeEn: "Do NOT enter any login credentials or codes on this site.",
      redFlagsFa: uniqueFa,
      redFlagsEn: uniqueEn,
      redirectChain,
      isOfficialSupercell: false,
    };
  }

  if (official && currentUrl.protocol === "https:") {
    const purpose = purposeForOfficial(official);
    return {
      originalUrl: trimmed,
      finalUrl: currentUrl.href,
      finalHost: currentUrl.hostname,
      verdict: "SAFE",
      badgeFa: "رسمی و امن",
      badgeEn: "Official & Safe",
      purposeFa: purpose.fa,
      purposeEn: purpose.en,
      redFlagsFa: [],
      redFlagsEn: [],
      redirectChain,
      isOfficialSupercell: true,
    };
  }

  return {
    originalUrl: trimmed,
    finalUrl: currentUrl.href,
    finalHost: currentUrl.hostname,
    verdict: "SUSPICIOUS",
    badgeFa: "مشکوک / نیاز به احتیاط",
    badgeEn: "Suspicious / Unverified",
    purposeFa: "مقصد نهایی جزو دامنه‌های رسمی Supercell نیست. قبل از باز کردن دقت کنید.",
    purposeEn: "Final destination is outside official Supercell domains.",
    redFlagsFa:
      uniqueFa.length > 0
        ? uniqueFa
        : ["دامنه خارج از لیست سفید رسمی Supercell است."],
    redFlagsEn:
      uniqueEn.length > 0
        ? uniqueEn
        : ["Domain is not on the official Supercell allowlist."],
    redirectChain,
    isOfficialSupercell: false,
  };
}
