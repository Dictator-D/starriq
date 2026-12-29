import type { WorkerBindings } from "../types.js";

/**
 * Supabase REST client engineered specifically for 2026 opaque API keys (`sb_secret_*`).
 *
 * CRITICAL SECURITY & COMPATIBILITY CONTRACT:
 *  - NEVER place `sb_secret_*` inside an `Authorization: Bearer` header (breaks opaque key auth).
 *  - ALWAYS pass the key strictly in the `apikey` header.
 *  - NEVER forward incoming browser `User-Agent` headers alongside `sb_secret_*`.
 *  - NEVER log secret values.
 */

export interface SmartAlertRow {
  id?: string;
  source_hash: string;
  external_id: string;
  category: "official" | "balance" | "early_access" | "rumor" | "event";
  title: string;
  title_fa: string;
  summary: string;
  summary_fa: string;
  source_name: string;
  url: string;
  image_url: string | null;
  published_at: string;
  notified_at?: string | null;
  onesignal_notification_id?: string | null;
}

export interface UserProfileRow {
  player_tag: string;
  player_name: string;
  icon_id: number;
  avatar_url: string;
  trophies: number;
  highest_trophies: number;
  club_name: string | null;
  club_tag: string | null;
  power11_count: number;
  owned_brawlers: number;
  recovery_token_hash?: string | null;
  device_id?: string | null;
  locale: "fa" | "en";
  notifications_enabled?: boolean;
  updated_at?: string;
}

export interface SupabaseStatus {
  configured: boolean;
  reachable: boolean;
  schemaReady: boolean;
  missingTables: string[];
}

function getConfig(env: WorkerBindings): { baseUrl: string; secretKey: string } | null {
  const baseUrl = env.SUPABASE_URL?.trim().replace(/\/+$/, "");
  const secretKey = env.SUPABASE_SECRET_KEY?.trim();
  if (!baseUrl || !secretKey) return null;
  return { baseUrl, secretKey };
}

function buildHeaders(secretKey: string, prefer?: string): Record<string, string> {
  const headers: Record<string, string> = {
    apikey: secretKey,
    "Content-Type": "application/json",
    Accept: "application/json",
    "User-Agent": "StarrIQ-Worker/1.4.0",
  };
  if (prefer) headers.Prefer = prefer;
  return headers;
}

function isMissingTableResponse(status: number, bodyText: string): boolean {
  if (status === 404) return true;
  const lower = bodyText.toLowerCase();
  return lower.includes("pgrst205") || lower.includes("could not find the table");
}

export async function sha256Hex(input: string): Promise<string> {
  const data = new TextEncoder().encode(input);
  const digest = await crypto.subtle.digest("SHA-256", data);
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

export async function checkSupabaseStatus(env: WorkerBindings): Promise<SupabaseStatus> {
  const cfg = getConfig(env);
  if (!cfg) {
    return { configured: false, reachable: false, schemaReady: false, missingTables: [] };
  }
  const missingTables: string[] = [];
  let reachable = false;

  for (const table of ["smart_alerts", "user_profiles"]) {
    try {
      const res = await fetch(`${cfg.baseUrl}/rest/v1/${table}?select=*&limit=1`, {
        method: "GET",
        headers: buildHeaders(cfg.secretKey),
        signal: AbortSignal.timeout(4000),
      });
      reachable = true;
      if (!res.ok) {
        const text = await res.text().catch(() => "");
        if (isMissingTableResponse(res.status, text)) {
          missingTables.push(table);
        }
      }
    } catch {
      return { configured: true, reachable, schemaReady: false, missingTables };
    }
  }

  return {
    configured: true,
    reachable,
    schemaReady: reachable && missingTables.length === 0,
    missingTables,
  };
}

export async function hasSmartAlert(
  sourceHash: string,
  env: WorkerBindings
): Promise<{ exists: boolean; schemaMissing?: boolean }> {
  const cfg = getConfig(env);
  if (!cfg) return { exists: false };

  const url = `${cfg.baseUrl}/rest/v1/smart_alerts?select=id,source_hash&source_hash=eq.${encodeURIComponent(
    sourceHash
  )}&limit=1`;
  const res = await fetch(url, {
    method: "GET",
    headers: buildHeaders(cfg.secretKey),
    signal: AbortSignal.timeout(5000),
  });
  if (!res.ok) {
    const body = await res.text().catch(() => "");
    if (isMissingTableResponse(res.status, body)) {
      console.warn(JSON.stringify({ message: "supabase_table_missing", table: "smart_alerts" }));
      return { exists: false, schemaMissing: true };
    }
    throw new Error(`SUPABASE_CHECK_${res.status}`);
  }
  const rows = (await res.json()) as Array<{ id: string }>;
  return { exists: rows.length > 0 };
}

export async function countSmartAlerts(env: WorkerBindings): Promise<{ count: number; schemaMissing?: boolean }> {
  const cfg = getConfig(env);
  if (!cfg) return { count: 0 };

  const res = await fetch(`${cfg.baseUrl}/rest/v1/smart_alerts?select=id&limit=1`, {
    method: "GET",
    headers: buildHeaders(cfg.secretKey, "count=exact"),
    signal: AbortSignal.timeout(5000),
  });
  if (!res.ok) {
    const body = await res.text().catch(() => "");
    if (isMissingTableResponse(res.status, body)) {
      return { count: 0, schemaMissing: true };
    }
    return { count: 0 };
  }
  const range = res.headers.get("content-range") ?? "";
  const match = /\/(\d+)$/.exec(range);
  if (match) return { count: Number(match[1]) };
  const rows = (await res.json().catch(() => [])) as unknown[];
  return { count: rows.length };
}

export async function insertSmartAlert(
  row: SmartAlertRow,
  env: WorkerBindings
): Promise<{ inserted: boolean; schemaMissing?: boolean }> {
  const cfg = getConfig(env);
  if (!cfg) return { inserted: false };

  const url = `${cfg.baseUrl}/rest/v1/smart_alerts?on_conflict=source_hash`;
  const res = await fetch(url, {
    method: "POST",
    headers: buildHeaders(cfg.secretKey, "resolution=ignore-duplicates,return=representation"),
    body: JSON.stringify(row),
    signal: AbortSignal.timeout(5000),
  });
  if (!res.ok) {
    const body = await res.text().catch(() => "");
    if (isMissingTableResponse(res.status, body)) {
      console.warn(JSON.stringify({ message: "supabase_table_missing", table: "smart_alerts" }));
      return { inserted: false, schemaMissing: true };
    }
    console.error(JSON.stringify({ message: "supabase_insert_alert_failed", status: res.status }));
    return { inserted: false };
  }
  const created = (await res.json().catch(() => [])) as SmartAlertRow[];
  return { inserted: Array.isArray(created) && created.length > 0 };
}

export async function markSmartAlertNotified(
  sourceHash: string,
  notificationId: string | null,
  env: WorkerBindings
): Promise<boolean> {
  const cfg = getConfig(env);
  if (!cfg) return false;

  const url = `${cfg.baseUrl}/rest/v1/smart_alerts?source_hash=eq.${encodeURIComponent(sourceHash)}`;
  const res = await fetch(url, {
    method: "PATCH",
    headers: buildHeaders(cfg.secretKey, "return=minimal"),
    body: JSON.stringify({
      notified_at: new Date().toISOString(),
      onesignal_notification_id: notificationId,
    }),
    signal: AbortSignal.timeout(5000),
  });
  return res.ok;
}

export async function listRecentSmartAlerts(
  limit: number,
  env: WorkerBindings
): Promise<{ items: SmartAlertRow[]; schemaMissing?: boolean }> {
  const cfg = getConfig(env);
  if (!cfg) return { items: [] };

  const clamped = Math.max(1, Math.min(limit, 50));
  const url = `${cfg.baseUrl}/rest/v1/smart_alerts?select=id,source_hash,external_id,category,title,title_fa,summary,summary_fa,source_name,url,image_url,published_at,notified_at&order=published_at.desc&limit=${clamped}`;
  const res = await fetch(url, {
    method: "GET",
    headers: buildHeaders(cfg.secretKey),
    signal: AbortSignal.timeout(5000),
  });
  if (!res.ok) {
    const body = await res.text().catch(() => "");
    if (isMissingTableResponse(res.status, body)) {
      return { items: [], schemaMissing: true };
    }
    return { items: [] };
  }
  const items = (await res.json().catch(() => [])) as SmartAlertRow[];
  return { items };
}

export async function upsertUserProfile(
  profile: UserProfileRow,
  env: WorkerBindings
): Promise<{ ok: boolean; schemaMissing?: boolean; row?: UserProfileRow }> {
  const cfg = getConfig(env);
  if (!cfg) return { ok: false };

  const url = `${cfg.baseUrl}/rest/v1/user_profiles?on_conflict=player_tag`;
  const res = await fetch(url, {
    method: "POST",
    headers: buildHeaders(cfg.secretKey, "resolution=merge-duplicates,return=representation"),
    body: JSON.stringify({
      ...profile,
      updated_at: new Date().toISOString(),
    }),
    signal: AbortSignal.timeout(5000),
  });
  if (!res.ok) {
    const body = await res.text().catch(() => "");
    if (isMissingTableResponse(res.status, body)) {
      console.warn(JSON.stringify({ message: "supabase_table_missing", table: "user_profiles" }));
      return { ok: false, schemaMissing: true };
    }
    console.error(JSON.stringify({ message: "supabase_upsert_profile_failed", status: res.status }));
    return { ok: false };
  }
  const rows = (await res.json().catch(() => [])) as UserProfileRow[];
  return { ok: true, row: rows[0] };
}

export async function getUserProfileForRecovery(
  cleanTag: string,
  env: WorkerBindings
): Promise<{ row: Omit<UserProfileRow, "recovery_token_hash"> | null; schemaMissing?: boolean }> {
  const cfg = getConfig(env);
  if (!cfg) return { row: null };

  const select =
    "player_tag,player_name,icon_id,avatar_url,trophies,highest_trophies,club_name,club_tag,power11_count,owned_brawlers,locale,notifications_enabled,updated_at";
  const url = `${cfg.baseUrl}/rest/v1/user_profiles?select=${select}&player_tag=eq.${encodeURIComponent(
    cleanTag
  )}&limit=1`;
  const res = await fetch(url, {
    method: "GET",
    headers: buildHeaders(cfg.secretKey),
    signal: AbortSignal.timeout(5000),
  });
  if (!res.ok) {
    const body = await res.text().catch(() => "");
    if (isMissingTableResponse(res.status, body)) {
      return { row: null, schemaMissing: true };
    }
    return { row: null };
  }
  const rows = (await res.json().catch(() => [])) as Array<Omit<UserProfileRow, "recovery_token_hash">>;
  return { row: rows[0] ?? null };
}
