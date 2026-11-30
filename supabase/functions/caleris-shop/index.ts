import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.119.0";

const allowedOrigin = (origin: string) =>
  origin === "http://localhost:5173" ||
  origin === "https://calerismasters.com" ||
  origin === "https://www.calerismasters.com" ||
  /^https:\/\/[a-z0-9-]+\.vercel\.app$/i.test(origin);

const cors = (origin: string) => ({
  "Access-Control-Allow-Origin": allowedOrigin(origin) ? origin : "https://calerismasters.com",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
  "Vary": "Origin",
});

function serviceClient(url: string, key: string) {
  const secret = key.startsWith("sb_secret_");
  return createClient(url, key, {
    auth: { autoRefreshToken: false, persistSession: false },
    ...(secret ? { global: { fetch: (input: RequestInfo | URL, init?: RequestInit) => {
      const request = new Request(input, init);
      const headers = new Headers(request.headers);
      headers.delete("Authorization");
      headers.set("apikey", key);
      return fetch(new Request(request, { headers }));
    } } } : {}),
  });
}

const basicAuth = (key: string) => "Basic " + btoa(key + ":");
async function sha512(value: string) {
  const digest = await crypto.subtle.digest("SHA-512", new TextEncoder().encode(value));
  return Array.from(new Uint8Array(digest)).map((byte) => byte.toString(16).padStart(2, "0")).join("");
}
function safeEqual(a: string, b: string) {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

Deno.serve(async (req: Request) => {
  const origin = req.headers.get("Origin") ?? "";
  const headers = cors(origin);
  const respond = (status: number, body: Record<string, unknown>) =>
    new Response(JSON.stringify(body), { status, headers });
  if (req.method === "OPTIONS") return new Response("ok", { headers });
  if (req.method !== "POST") return respond(405, { error: "Method not allowed." });

  try {
    const url = Deno.env.get("SUPABASE_URL");
    const publishable = Deno.env.get("SUPABASE_PUBLISHABLE_KEYS");
    const secretKeys = Deno.env.get("SUPABASE_SECRET_KEYS");
    const anon = Deno.env.get("SUPABASE_ANON_KEY");
    const serviceRole = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    const publicKey = publishable ? JSON.parse(publishable).default : anon;
    const serviceKey = serviceRole || (secretKeys ? JSON.parse(secretKeys).default : null);
    if (!url || !publicKey || !serviceKey) return respond(500, { error: "Shop payment service is not configured." });
    const admin = serviceClient(url, serviceKey);
    const body = await req.json().catch(() => ({}));
    const action = typeof body.action === "string" ? body.action : "";

    if (action === "create_order") {
      if (!allowedOrigin(origin)) return respond(403, { error: "Origin not allowed." });
      const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
      if (!jwt) return respond(401, { error: "Authentication required." });
      const auth = createClient(url, publicKey, {
        auth: { autoRefreshToken: false, persistSession: false },
        global: { headers: { Authorization: "Bearer " + jwt } },
      });
      const { data: userData, error: authError } = await auth.auth.getUser(jwt);
      if (authError || !userData.user) return respond(401, { error: "Invalid or expired session." });

      const serverKey = Deno.env.get("MIDTRANS_SERVER_KEY");
      const signatureKey = Deno.env.get("MIDTRANS_SIGNATURE_KEY");
      const production = Deno.env.get("MIDTRANS_IS_PRODUCTION") === "true";
      if (!serverKey || !signatureKey) return respond(503, { error: "Pembayaran Shop belum diaktifkan. Konfigurasi Midtrans dilakukan setelah katalog siap." });

      const productKey = typeof body.product_key === "string" ? body.product_key : "";
      const quantity = Number(body.quantity ?? 1);
      const teamId = typeof body.team_id === "string" ? body.team_id : null;
      const billingMode = body.billing_mode === "auto" ? "auto" : body.billing_mode === "manual" ? "manual" : null;
      const requestKey = typeof body.request_key === "string" ? body.request_key : "";
      if (!productKey || !Number.isInteger(quantity) || quantity < 1 || quantity > 20 ||
          !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(requestKey)) {
        return respond(400, { error: "Checkout request tidak valid." });
      }
      const { data: prepared, error: prepareError } = await admin.rpc("caleris_shop_prepare_order", {
        p_user_id: userData.user.id, p_product_key: productKey, p_quantity: quantity,
        p_team_id: teamId, p_billing_mode: billingMode, p_request_key: requestKey,
      });
      if (prepareError) return respond(409, { error: prepareError.message });
      if (prepared?.status === "paid") return respond(200, { status: "paid", order_id: prepared.order_id });
      if (prepared?.status === "pending" && prepared.redirect_url) return respond(200, { status: "pending", order_id: prepared.order_id, redirect_url: prepared.redirect_url });
      if (prepared?.status !== "created") return respond(409, { error: "Order tidak dapat dibuat." });

      const snapBase = production ? "https://app.midtrans.com" : "https://app.sandbox.midtrans.com";
      const amount = Number(prepared.amount_idr);
      const snap = await fetch(snapBase + "/snap/v1/transactions", {
        method: "POST",
        headers: { Authorization: basicAuth(serverKey), Accept: "application/json", "Content-Type": "application/json" },
        body: JSON.stringify({
          transaction_details: { order_id: prepared.order_id, gross_amount: amount },
          item_details: [{ id: productKey, price: Number(prepared.unit_price_idr), quantity: Number(prepared.quantity), name: String(prepared.product_name || productKey).slice(0, 50) }],
          customer_details: { first_name: String(prepared.buyer_name || "CALERIS Member").slice(0, 40), email: userData.user.email || undefined },
          callbacks: { finish: origin + "/shop?payment=processing" },
          credit_card: { secure: true },
        }),
      });
      const snapData = await snap.json().catch(() => ({}));
      if (!snap.ok || typeof snapData.token !== "string" || typeof snapData.redirect_url !== "string") {
        await admin.from("caleris_shop_orders").update({ status: "failed", provider_payload: { http_status: snap.status, errors: snapData.error_messages ?? [] }, updated_at: new Date().toISOString() }).eq("order_id", prepared.order_id).eq("status", "created");
        return respond(502, { error: "Midtrans belum dapat membuat sesi pembayaran." });
      }
      const { error: storeError } = await admin.rpc("caleris_shop_store_snap_order", {
        p_order_id: prepared.order_id, p_snap_token: snapData.token, p_redirect_url: snapData.redirect_url,
      });
      if (storeError) return respond(500, { error: "Sesi pembayaran gagal disimpan." });
      return respond(201, { status: "created", order_id: prepared.order_id, redirect_url: snapData.redirect_url });
    }

    const serverKey = Deno.env.get("MIDTRANS_SERVER_KEY");
    const signatureKey = Deno.env.get("MIDTRANS_SIGNATURE_KEY");
    const production = Deno.env.get("MIDTRANS_IS_PRODUCTION") === "true";
    if (!serverKey || !signatureKey) return respond(503, { error: "Notification verification is not configured." });
    const orderId = typeof body.order_id === "string" ? body.order_id : "";
    const statusCode = typeof body.status_code === "string" ? body.status_code : "";
    const grossAmount = typeof body.gross_amount === "string" ? body.gross_amount : "";
    const signature = typeof body.signature_key === "string" ? body.signature_key.toLowerCase() : "";
    if (!orderId || !statusCode || !grossAmount || !signature) return respond(400, { error: "Invalid notification payload." });
    const expected = await sha512(orderId + statusCode + grossAmount + signatureKey);
    if (!safeEqual(expected, signature)) return respond(401, { error: "Invalid notification signature." });

    const statusBase = production ? "https://api.midtrans.com" : "https://api.sandbox.midtrans.com";
    const statusResponse = await fetch(statusBase + "/v2/" + encodeURIComponent(orderId) + "/status", {
      headers: { Authorization: basicAuth(serverKey), Accept: "application/json" },
    });
    const statusData = await statusResponse.json().catch(() => ({}));
    if (!statusResponse.ok) return respond(502, { error: "Unable to verify transaction status with Midtrans." });
    if (statusData.order_id !== orderId || statusData.currency !== "IDR") return respond(400, { error: "Transaction identity or currency mismatch." });
    const amount = Number(statusData.gross_amount);
    if (!Number.isFinite(amount)) return respond(400, { error: "Invalid transaction amount." });
    const safePayload = {
      order_id: orderId, status_code: String(statusData.status_code ?? statusCode),
      gross_amount: String(statusData.gross_amount), currency: statusData.currency,
      transaction_status: String(statusData.transaction_status ?? ""),
      fraud_status: statusData.fraud_status == null ? null : String(statusData.fraud_status),
      payment_type: statusData.payment_type == null ? null : String(statusData.payment_type),
      transaction_id: statusData.transaction_id == null ? null : String(statusData.transaction_id),
    };
    const { data: finalized, error: finalizeError } = await admin.rpc("caleris_shop_finalize_order", {
      p_order_id: orderId, p_transaction_status: String(statusData.transaction_status ?? "").toLowerCase(),
      p_gross_amount: amount, p_status_code: String(statusData.status_code ?? statusCode),
      p_fraud_status: statusData.fraud_status == null ? null : String(statusData.fraud_status),
      p_payment_type: statusData.payment_type == null ? null : String(statusData.payment_type),
      p_provider_transaction_id: statusData.transaction_id == null ? null : String(statusData.transaction_id),
      p_payload: safePayload,
    });
    if (finalizeError) return respond(500, { error: "Verified payment could not be finalized." });
    return respond(200, { received: true, status: finalized?.status ?? "processed" });
  } catch (error) {
    console.error("CALERIS Shop error:", error instanceof Error ? error.message : "Unknown error");
    return respond(500, { error: "Internal Shop payment service error." });
  }
});