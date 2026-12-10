// পুশ নোটিফিকেশন পাঠায়। শুধু অ্যাডমিন চালাতে পারে।
// body: { title, body?, user_id? }  user_id না দিলে সব গ্রাহককে।
// গোপন চাবি FCM_SERVICE_ACCOUNT (Firebase সার্ভিস অ্যাকাউন্টের JSON) Supabase Secrets-এ থাকে।
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};
const json = (o: unknown, status = 200) =>
  new Response(JSON.stringify(o), { status, headers: { ...cors, "Content-Type": "application/json" } });

const b64url = (b: ArrayBuffer | string) => {
  const bytes = typeof b === "string" ? new TextEncoder().encode(b) : new Uint8Array(b);
  let s = "";
  bytes.forEach((x) => (s += String.fromCharCode(x)));
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
};

async function accessToken(sa: { client_email: string; private_key: string; token_uri?: string }) {
  const now = Math.floor(Date.now() / 1000);
  const header = b64url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claim = b64url(JSON.stringify({
    iss: sa.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: sa.token_uri ?? "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  }));
  const pem = sa.private_key.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey(
    "pkcs8", der, { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"]);
  const sig = await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(`${header}.${claim}`));
  const jwt = `${header}.${claim}.${b64url(sig)}`;
  const res = await fetch(sa.token_uri ?? "https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({ grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion: jwt }),
  });
  if (!res.ok) throw new Error("token_failed");
  return (await res.json()).access_token as string;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "method" }, 405);

  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

  // ডাকনেওয়ালা কে, অ্যাডমিন কি না
  const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
  const { data: u } = await admin.auth.getUser(jwt);
  if (!u?.user) return json({ error: "unauthorized" }, 401);
  const { data: row } = await admin.from("app_admins").select("user_id").eq("user_id", u.user.id).maybeSingle();
  if (!row) return json({ error: "forbidden" }, 403);

  let input: { title?: string; body?: string; user_id?: string };
  try { input = await req.json(); } catch { return json({ error: "bad_json" }, 400); }
  const title = (input.title ?? "").trim();
  const body = (input.body ?? "").trim();
  if (!title || title.length > 120 || body.length > 1000) return json({ error: "invalid" }, 400);

  const saRaw = Deno.env.get("FCM_SERVICE_ACCOUNT");
  if (!saRaw) return json({ error: "not_configured" }, 503);
  let sa;
  try { sa = JSON.parse(saRaw); } catch { return json({ error: "not_configured" }, 503); }

  let q = admin.from("device_tokens").select("token").limit(10000);
  if (input.user_id) q = q.eq("user_id", input.user_id);
  const { data: tokens, error } = await q;
  if (error) return json({ error: "db" }, 500);
  if (!tokens || tokens.length === 0) return json({ sent: 0, failed: 0, devices: 0 });

  let at: string;
  try { at = await accessToken(sa); } catch { return json({ error: "auth_failed" }, 502); }

  const url = `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`;
  let sent = 0, failed = 0;
  const dead: string[] = [];
  const list = tokens.map((t) => t.token as string);
  for (let i = 0; i < list.length; i += 20) {
    await Promise.all(list.slice(i, i + 20).map(async (token) => {
      try {
        const r = await fetch(url, {
          method: "POST",
          headers: { Authorization: `Bearer ${at}`, "Content-Type": "application/json" },
          body: JSON.stringify({
            message: {
              token,
              notification: { title, body: body || undefined },
              android: { priority: "HIGH" },
              data: { type: "notice" },
            },
          }),
        });
        if (r.ok) sent++;
        else {
          failed++;
          const t = await r.text();
          if (r.status === 404 || t.includes("UNREGISTERED") || t.includes("INVALID_ARGUMENT")) dead.push(token);
        }
      } catch { failed++; }
    }));
  }
  if (dead.length) await admin.from("device_tokens").delete().in("token", dead);
  return json({ sent, failed, devices: list.length });
});
