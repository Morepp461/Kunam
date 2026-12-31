// GAM rewarded-web SSV intake.
//
// Google documents that GAM sends GET callbacks to the configured SSV URL,
// but the public web documentation does not specify a verifiable callback
// signature/key contract. This endpoint is intentionally an intake-only
// recorder: every callback remains "unverified" and MUST NOT credit a wallet.
// Do not add reward processing here until a real GAM callback is captured and
// Google's web-specific signature verification contract is confirmed.

const jsonHeaders = {
  "content-type": "application/json; charset=utf-8",
  "cache-control": "no-store",
};

function json(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), { status, headers: jsonHeaders });
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method !== "GET") {
    return json(405, { ok: false, error: "method_not_allowed" });
  }

  const url = new URL(req.url);
  const rawQuery = url.search;

  // A no-query GET is a harmless health probe. It never writes to the inbox.
  if (!rawQuery) {
    return json(200, {
      ok: true,
      service: "gam-rewarded-ssv-intake",
      mode: "capture_only",
      reward_processing: false,
    });
  }

  // Bound storage and prevent oversized arbitrary requests.
  if (rawQuery.length > 8192) {
    return json(413, { ok: false, error: "callback_too_large" });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !serviceRoleKey) {
    return json(503, { ok: false, error: "storage_not_configured" });
  }

  // Preserve the exact raw query string for later investigation/verification.
  // Never trust this callback yet and never grant a reward from this endpoint.
  const storedHeaders: Record<string, string> = {};
  const userAgent = req.headers.get("user-agent");
  if (userAgent) storedHeaders["user-agent"] = userAgent.slice(0, 512);
  const contentType = req.headers.get("content-type");
  if (contentType) storedHeaders["content-type"] = contentType.slice(0, 128);

  let response: Response;
  try {
    response = await fetch(
      `${supabaseUrl.replace(/\/$/, "")}/rest/v1/caleris_rewarded_ads_ssv_inbox`,
      {
        method: "POST",
        headers: {
          "apikey": serviceRoleKey,
          "authorization": `Bearer ${serviceRoleKey}`,
          "content-type": "application/json",
          "prefer": "return=minimal",
        },
        body: JSON.stringify({
          query_string: rawQuery,
          headers: storedHeaders,
          processing_status: "unverified",
          processing_note: "Captured for GAM web SSV contract inspection; not verified and not rewardable.",
        }),
      },
    );
  } catch {
    return json(503, { ok: false, error: "inbox_unavailable" });
  }

  if (!response.ok) {
    return json(503, { ok: false, error: "inbox_write_failed" });
  }

  // Return success to Google only after the unverified callback is durably stored.
  return json(200, {
    ok: true,
    received: true,
    verified: false,
    reward_processed: false,
  });
});
