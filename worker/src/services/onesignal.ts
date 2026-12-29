import type { WorkerBindings } from "../types.js";

/**
 * OneSignal Push Delivery Client using the current REST API endpoint:
 *   POST https://api.onesignal.com/notifications
 *   Authorization: Key <ONESIGNAL_REST_API_KEY>
 *   target_channel: "push"
 */

export interface PushDispatchInput {
  headingFa: string;
  headingEn: string;
  contentFa: string;
  contentEn: string;
  url?: string;
  imageUrl?: string;
  data?: Record<string, string>;
  externalIds?: string[];
}

export interface PushDispatchResult {
  ok: boolean;
  notificationId: string | null;
  status: number;
  error?: string;
}

export async function sendOneSignalPush(
  input: PushDispatchInput,
  env: WorkerBindings
): Promise<PushDispatchResult> {
  const appId = env.ONESIGNAL_APP_ID?.trim();
  const restKey = env.ONESIGNAL_REST_API_KEY?.trim();

  if (!appId || !restKey) {
    return {
      ok: false,
      notificationId: null,
      status: 0,
      error: "ONESIGNAL_CREDENTIALS_MISSING",
    };
  }

  const payload: Record<string, unknown> = {
    app_id: appId,
    target_channel: "push",
    headings: {
      en: input.headingEn.slice(0, 120),
      fa: input.headingFa.slice(0, 120),
    },
    contents: {
      en: input.contentEn.slice(0, 320),
      fa: input.contentFa.slice(0, 320),
    },
    data: {
      type: "smart_alert",
      ...(input.data ?? {}),
    },
  };

  if (input.externalIds && input.externalIds.length > 0) {
    payload.include_aliases = { external_id: input.externalIds };
  } else {
    payload.included_segments = ["Total Subscriptions"];
  }

  if (input.url && input.url.startsWith("https://")) {
    payload.url = input.url;
  }
  if (input.imageUrl && input.imageUrl.startsWith("https://")) {
    payload.big_picture = input.imageUrl;
  }

  try {
    const res = await fetch("https://api.onesignal.com/notifications", {
      method: "POST",
      headers: {
        Authorization: `Key ${restKey}`,
        "Content-Type": "application/json",
        Accept: "application/json",
      },
      body: JSON.stringify(payload),
      signal: AbortSignal.timeout(7000),
    });

    const bodyText = await res.text().catch(() => "");
    let parsed: { id?: string; errors?: unknown } | null = null;
    try {
      parsed = JSON.parse(bodyText) as { id?: string; errors?: unknown };
    } catch {
      parsed = null;
    }

    if (!res.ok) {
      console.error(
        JSON.stringify({
          message: "onesignal_push_failed",
          status: res.status,
          snippet: bodyText.slice(0, 220),
        })
      );
      return {
        ok: false,
        notificationId: null,
        status: res.status,
        error: `ONESIGNAL_HTTP_${res.status}`,
      };
    }

    return {
      ok: true,
      notificationId: parsed?.id && parsed.id.length > 0 ? parsed.id : null,
      status: res.status,
    };
  } catch (err) {
    console.error(
      JSON.stringify({
        message: "onesignal_push_exception",
        error: err instanceof Error ? err.message : String(err),
      })
    );
    return {
      ok: false,
      notificationId: null,
      status: 0,
      error: "ONESIGNAL_NETWORK_ERROR",
    };
  }
}
