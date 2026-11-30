import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.57.4";

const requestOrigin = (req: Request) => req.headers.get("Origin") ?? "";
const allowedOrigins = new Set([
  "http://localhost:5173",
  "https://calerismasters.com",
  "https://www.calerismasters.com",
  "https://calerismastersnewgen-mu.vercel.app",
]);
const isAllowedOrigin = (origin: string) =>
  allowedOrigins.has(origin) || /^https:\/\/[a-z0-9-]+\.vercel\.app$/i.test(origin);
const corsHeadersFor = (origin: string) => ({
  ...(isAllowedOrigin(origin) ? { "Access-Control-Allow-Origin": origin } : {}),
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-supabase-api-version",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
  "Vary": "Origin",
});

function ageOnToday(dateOfBirth: string): number | null {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(dateOfBirth)) return null;
  const dob = new Date(`${dateOfBirth}T00:00:00.000Z`);
  if (Number.isNaN(dob.getTime()) || dob.toISOString().slice(0, 10) !== dateOfBirth) return null;
  const parts = new Intl.DateTimeFormat("en-CA", { timeZone: "Asia/Jakarta", year: "numeric", month: "2-digit", day: "2-digit" }).formatToParts(new Date());
  const part = (type: string) => Number(parts.find((item) => item.type === type)?.value ?? 0);
  const todayYear = part("year"), todayMonth = part("month"), todayDay = part("day");
  let age = todayYear - dob.getUTCFullYear();
  const beforeBirthday = todayMonth < dob.getUTCMonth() + 1 || (todayMonth === dob.getUTCMonth() + 1 && todayDay < dob.getUTCDate());
  if (beforeBirthday) age--;
  return age;
}

Deno.serve(async (req: Request) => {
  const corsHeaders = corsHeadersFor(requestOrigin(req));
  const respond = (status: number, body: Record<string, unknown>) => new Response(JSON.stringify(body), { status, headers: corsHeaders });
  if (!isAllowedOrigin(requestOrigin(req))) return respond(403, { error: "Origin not allowed." });
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return respond(405, { error: "Method not allowed" });

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const publishableKeys = Deno.env.get("SUPABASE_PUBLISHABLE_KEYS");
    const secretKeys = Deno.env.get("SUPABASE_SECRET_KEYS");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!supabaseUrl) {
      return respond(500, { error: "Paddock Access is not configured." });
    }

    const bearer = req.headers.get("Authorization") ?? "";
    const jwt = bearer.replace(/^Bearer\s+/i, "");
    if (!jwt) return respond(401, { error: "Authentication required." });

    const publishableKey = publishableKeys ? JSON.parse(publishableKeys).default : anonKey;
    const adminKey = secretKeys ? JSON.parse(secretKeys).default : serviceRoleKey;
    if (!publishableKey || !adminKey) return respond(500, { error: "Supabase function keys are unavailable." });

    const authClient = createClient(supabaseUrl, publishableKey, {
      auth: { autoRefreshToken: false, persistSession: false },
      global: { headers: { Authorization: `Bearer ${jwt}` } },
    });
    const { data: authData, error: authError } = await authClient.auth.getUser(jwt);
    if (authError || !authData.user) return respond(401, { error: "Invalid or expired session." });
    const user = authData.user;

    const body = await req.json();
    const avatarPath = typeof body.avatarPath === "string" ? body.avatarPath : "";
    const firstName = typeof body.firstName === "string" ? body.firstName.trim() : "";
    const lastName = typeof body.lastName === "string" ? body.lastName.trim() : "";
    const dateOfBirth = typeof body.dateOfBirth === "string" ? body.dateOfBirth : "";
    const nickname = typeof body.nickname === "string" ? body.nickname.trim() : "";
    const preferredRole = typeof body.preferredRole === "string" ? body.preferredRole : "";
    const nationality = typeof body.nationality === "string" ? body.nationality.trim() : "";
    const hometown = typeof body.hometown === "string" ? body.hometown.trim() : "";
    const privacyAccepted = body.privacyAccepted === true;
    const referralCode = typeof body.referralCode === "string" ? body.referralCode.trim().toUpperCase() : "";

    if (!avatarPath || !nickname || nickname.length > 32 || !dateOfBirth || !nationality || !hometown) {
      return respond(400, { error: "Complete all required Paddock Access fields." });
    }
    if (firstName.length > 80 || lastName.length > 80 || nationality.length > 80 || hometown.length > 120) return respond(400, { error: "Profile field is too long." });
    if (!["Team Owner", "Driver"].includes(preferredRole)) {
      return respond(400, { error: "Choose a valid role preference." });
    }
    if (!privacyAccepted) return respond(400, { error: "Privacy consent is required." });
    const age = ageOnToday(dateOfBirth);
    if (age === null) return respond(400, { error: "Enter a valid date of birth." });
    if (age < 13) return respond(403, { error: "Paddock Access is unavailable for users under 13." });

    const expectedAvatarPrefix = `${user.id}/`;
    if (!avatarPath.startsWith(expectedAvatarPrefix) || avatarPath.includes("..") || avatarPath.split("/").length !== 2) {
      return respond(400, { error: "Profile photo path is not valid for this account." });
    }

    const registrationPayload = body.registrationPayload;
    if (!registrationPayload || typeof registrationPayload !== "object" || Array.isArray(registrationPayload)) {
      return respond(400, { error: "Role registration details are required." });
    }

    if (referralCode) {
      const { error: referralError } = await authClient.rpc("caleris_referral_capture", {
        p_referral_code: referralCode,
      });
      if (referralError) return respond(400, { error: referralError.message });
    }

    const adminClient = createClient(supabaseUrl, adminKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });
    const { error: saveError } = await adminClient.from("profiles").upsert({
      user_id: user.id,
      avatar_url: null,
      avatar_path: avatarPath,
      first_name: firstName || null,
      last_name: lastName || null,
      date_of_birth: dateOfBirth,
      nationality,
      hometown,
      web_nickname: nickname,
      preferred_role: preferredRole,
      privacy_accepted_at: new Date().toISOString(),
      onboarding_completed: true,
      updated_at: new Date().toISOString(),
    }, { onConflict: "user_id" });
    if (saveError) {
      console.error("Paddock Access profile save failed:", saveError.message);
      return respond(500, { error: "Unable to save Paddock Access profile." });
    }

    const requestedRole = preferredRole === "Team Owner" ? "Owner" : "Driver";
    const payload = {
      ...(registrationPayload as Record<string, unknown>),
      requested_role: requestedRole,
      nickname,
      avatar_path: avatarPath,
    };
    const { data: registration, error: registrationError } = await authClient.rpc(
      "submit_main_event_registration_v2",
      { p_payload: payload },
    );
    if (registrationError || !registration?.registration_id) {
      console.error("Paddock role registration failed:", registrationError?.message ?? "Missing registration result.");
      return respond(400, { error: registrationError?.message ?? "Role registration could not be submitted." });
    }

    return respond(200, { success: true, registration });
  } catch (error) {
    console.error("Paddock Access request failed:", error);
    return respond(500, { error: "Unexpected Paddock Access error." });
  }
});
