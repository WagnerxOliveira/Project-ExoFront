import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.49.1";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type, x-idempotency-key",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const VALID_MODES = new Set([
  "campaign",
  "skirmish_ai",
  "ranked_1v1",
  "custom_lobby",
]);
const VALID_MAPS = new Set([
  "terra_3021_nexus",
  "sector_cinza_01",
  "fissura_nove_02",
  "cratera_helion_03",
]);
const VALID_FACTIONS = new Set([
  "solarHuman",
  "axiomMachine",
  "chromeCyborg",
  "astralAlien",
  "gaiaMonster",
  "phageVirus",
  "vanguard",
  "synapse",
]);

interface SubmitMatchPayload {
  mode: "campaign" | "skirmish_ai" | "ranked_1v1" | "custom_lobby";
  map_id?: string;
  faction: string;
  won: boolean;
  rng_seed: number;
  catalog_checksum: string;
  final_tick: number;
  final_state_hash: string;
  units_trained: number;
  enemies_eliminated: number;
  idempotency_key: string;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), {
      status: 405,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }

  const authHeader = req.headers.get("Authorization");
  if (!authHeader) {
    return new Response(JSON.stringify({ error: "Missing Authorization" }), {
      status: 401,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authHeader } },
  });

  const {
    data: { user },
    error: authError,
  } = await userClient.auth.getUser();

  if (authError || !user) {
    return new Response(JSON.stringify({ error: "Invalid session token" }), {
      status: 401,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }

  const adminClient = createClient(supabaseUrl, serviceRoleKey);

  let body: SubmitMatchPayload;
  try {
    body = await req.json();
  } catch {
    return new Response(JSON.stringify({ error: "Malformed JSON payload" }), {
      status: 400,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }

  const rawMapId = (body.map_id ?? "").trim();
  const mapId = rawMapId !== "" ? rawMapId : "terra_3021_nexus";

  // 1. Pre-insert Rate Limiting (15s cooldown across submissions AND rejected/tampered probes to block log-flood DoS)
  const fifteenSecAgo = new Date(Date.now() - 15_000).toISOString();
  const { data: recentLogs } = await adminClient
    .from("security_audit_logs")
    .select("id")
    .eq("user_id", user.id)
    .in("event_type", [
      "match_submitted",
      "rejected_match_bounds",
      "tampered_catalog_checksum",
    ])
    .gte("created_at", fifteenSecAgo)
    .limit(1);

  if (recentLogs && recentLogs.length > 0) {
    return new Response(
      JSON.stringify({ error: "Rate limit exceeded. Try again shortly." }),
      {
        status: 429,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }

  // 2. Validate mathematical & anti-cheat invariants
  const hex8 = /^[a-f0-9]{8}$/;
  if (
    !VALID_MODES.has(body.mode) ||
    !VALID_MAPS.has(mapId) ||
    !VALID_FACTIONS.has(body.faction) ||
    !body.idempotency_key ||
    body.idempotency_key.length < 12 ||
    !hex8.test(body.catalog_checksum ?? "") ||
    !hex8.test(body.final_state_hash ?? "") ||
    typeof body.final_tick !== "number" ||
    body.final_tick < 100 ||
    body.units_trained < 0 ||
    body.units_trained > 2000 ||
    body.enemies_eliminated < 0 ||
    body.enemies_eliminated > 5000
  ) {
    await adminClient.from("security_audit_logs").insert({
      user_id: user.id,
      event_type: "rejected_match_bounds",
      severity: "warning",
      metadata: {
        map_id: mapId,
        final_tick: body.final_tick,
        catalog: body.catalog_checksum,
        mode: body.mode,
      },
    });
    return new Response(
      JSON.stringify({
        error: "Match telemetry failed server sanity checks.",
        code: !VALID_MAPS.has(mapId)
            ? "UNSUPPORTED_THEATER_MAP"
            : "INVALID_MATCH_BOUNDS",
      }),
      {
        status: 422,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }

  // 3. Verify authoritative catalog checksum
  const { data: validCatalog } = await adminClient
    .from("game_catalog_versions")
    .select("id")
    .eq("checksum_hex", body.catalog_checksum)
    .eq("is_active", true)
    .maybeSingle();

  if (!validCatalog) {
    await adminClient.from("security_audit_logs").insert({
      user_id: user.id,
      event_type: "tampered_catalog_checksum",
      severity: "critical",
      metadata: { submitted_checksum: body.catalog_checksum },
    });
    return new Response(
      JSON.stringify({ error: "Modified or outdated game object catalog." }),
      {
        status: 403,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }

  // 4. Enforce idempotency key (blocks replay attacks)
  const { error: idemError } = await adminClient
    .from("security_audit_logs")
    .insert({
      user_id: user.id,
      event_type: "match_submitted",
      severity: "info",
      idempotency_key: body.idempotency_key,
      metadata: {
        mode: body.mode,
        map_id: mapId,
        final_tick: body.final_tick,
        final_state_hash: body.final_state_hash,
      },
    });

  if (idemError) {
    return new Response(
      JSON.stringify({ error: "Duplicate idempotency key rejected." }),
      {
        status: 409,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }

  // 5. Record match & update commander ELO authoritatively
  const { data: matchRow, error: matchErr } = await adminClient
    .from("matches")
    .insert({
      mode: body.mode,
      map_id: mapId,
      status: "completed",
      rng_seed: body.rng_seed | 0,
      catalog_checksum: body.catalog_checksum,
      final_tick: body.final_tick | 0,
      final_state_hash: body.final_state_hash,
      winner_user_id: body.won ? user.id : null,
      created_by: user.id,
      ended_at: new Date().toISOString(),
    })
    .select("id")
    .single();

  if (matchErr || !matchRow) {
    return new Response(JSON.stringify({ error: "Failed to persist match." }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }

  await adminClient.from("match_players").insert({
    match_id: matchRow.id,
    user_id: user.id,
    team_slot: 0,
    faction: body.faction,
    units_trained: body.units_trained | 0,
    enemies_eliminated: body.enemies_eliminated | 0,
  });

  const { data: profile } = await adminClient
    .from("profiles")
    .select("elo_rating, matches_played, matches_won")
    .eq("id", user.id)
    .single();

  if (profile) {
    const delta = body.won ? 18 : -8;
    const nextElo = Math.max(100, Math.min(5000, profile.elo_rating + delta));
    await adminClient
      .from("profiles")
      .update({
        elo_rating: nextElo,
        matches_played: profile.matches_played + 1,
        matches_won: profile.matches_won + (body.won ? 1 : 0),
      })
      .eq("id", user.id);
  }

  return new Response(
    JSON.stringify({ ok: true, match_id: matchRow.id }),
    {
      status: 200,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    },
  );
});
