import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.49.1";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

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

interface LobbyRequest {
  action: "create" | "join";
  map_id?: string;
  room_code?: string;
  faction: string;
  catalog_checksum: string;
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
    return new Response(JSON.stringify({ error: "Sessao invalida." }), {
      status: 401,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }

  const adminClient = createClient(supabaseUrl, serviceRoleKey);

  let body: LobbyRequest;
  try {
    body = await req.json();
  } catch {
    return new Response(JSON.stringify({ error: "Payload JSON invalido." }), {
      status: 400,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }

  if (
    !VALID_FACTIONS.has(body.faction) ||
    !/^[a-f0-9]{8}$/.test(body.catalog_checksum ?? "")
  ) {
    return new Response(
      JSON.stringify({ error: "Parametros de faccao ou catalogo invalidos." }),
      {
        status: 422,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }

  // Verify authoritative catalog checksum
  const { data: validCatalog } = await adminClient
    .from("game_catalog_versions")
    .select("id")
    .eq("checksum_hex", body.catalog_checksum)
    .eq("is_active", true)
    .maybeSingle();

  if (!validCatalog) {
    return new Response(
      JSON.stringify({ error: "Catalogo de objetos desatualizado ou modificado." }),
      {
        status: 403,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }

  // Rate-limit lobby actions & rejected map probes (max 1 action every 5s per user)
  const fiveSecAgo = new Date(Date.now() - 5_000).toISOString();
  const { data: recent } = await adminClient
    .from("security_audit_logs")
    .select("id")
    .eq("user_id", user.id)
    .in("event_type", ["lobby_action", "rejected_lobby_map"])
    .gte("created_at", fiveSecAgo)
    .limit(1);

  if (recent && recent.length > 0) {
    return new Response(
      JSON.stringify({ error: "Aguarde alguns segundos antes de criar outra sala." }),
      {
        status: 429,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }

  if (body.action === "create") {
    const rawMapId = (body.map_id ?? "").trim();
    if (rawMapId !== "" && !VALID_MAPS.has(rawMapId)) {
      await adminClient.from("security_audit_logs").insert({
        user_id: user.id,
        event_type: "rejected_lobby_map",
        severity: "warning",
        metadata: { map_id: rawMapId },
      });
      return new Response(
        JSON.stringify({
          error: "Mapa invalido ou nao autorizado.",
          code: "UNSUPPORTED_THEATER_MAP",
        }),
        {
          status: 422,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }
    const mapId = rawMapId !== "" ? rawMapId : "terra_3021_nexus";
    const seedBytes = new Uint32Array(1);
    crypto.getRandomValues(seedBytes);
    const rngSeed = (seedBytes[0] & 0x7fffffff) || 44201;

    const { data: matchRow, error: matchErr } = await adminClient
      .from("matches")
      .insert({
        mode: "custom_lobby",
        status: "lobby",
        map_id: mapId,
        rng_seed: rngSeed,
        catalog_checksum: body.catalog_checksum,
        created_by: user.id,
      })
      .select("id, map_id, rng_seed, status")
      .single();

    if (matchErr || !matchRow) {
      return new Response(
        JSON.stringify({ error: "Falha ao criar sala no banco." }),
        {
          status: 500,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    await adminClient.from("match_players").insert({
      match_id: matchRow.id,
      user_id: user.id,
      team_slot: 0,
      faction: body.faction,
    });

    await adminClient.from("security_audit_logs").insert({
      user_id: user.id,
      event_type: "lobby_action",
      severity: "info",
      metadata: { action: "create", match_id: matchRow.id },
    });

    return new Response(
      JSON.stringify({
        match_id: matchRow.id,
        map_id: matchRow.map_id,
        rng_seed: matchRow.rng_seed,
        team_slot: 0,
        status: matchRow.status,
      }),
      {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }

  if (body.action === "join") {
    const code = (body.room_code ?? "").trim().toLowerCase();
    if (code.length < 6 || !/^[a-f0-9-]+$/.test(code)) {
      return new Response(
        JSON.stringify({ error: "Informe um codigo de sala valido (minimo 6 caracteres)." }),
        {
          status: 422,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    // Search recent open lobbies matching room code prefix
    const { data: openLobbies } = await adminClient
      .from("matches")
      .select("id, map_id, rng_seed, catalog_checksum, created_by, status")
      .eq("status", "lobby")
      .eq("catalog_checksum", body.catalog_checksum)
      .order("started_at", { ascending: false })
      .limit(30);

    const target = (openLobbies ?? []).find((m) =>
      (m.id as string).toLowerCase().startsWith(code)
    );

    if (!target) {
      return new Response(
        JSON.stringify({ error: "Sala nao encontrada ou ja em andamento." }),
        {
          status: 404,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    if (target.created_by === user.id) {
      return new Response(
        JSON.stringify({
          match_id: target.id,
          map_id: target.map_id,
          rng_seed: target.rng_seed,
          team_slot: 0,
          status: target.status,
        }),
        {
          status: 200,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const { error: joinErr } = await adminClient.from("match_players").insert({
      match_id: target.id,
      user_id: user.id,
      team_slot: 1,
      faction: body.faction,
    });

    if (joinErr) {
      return new Response(
        JSON.stringify({ error: "Sala ja esta cheia." }),
        {
          status: 409,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    await adminClient
      .from("matches")
      .update({ status: "active" })
      .eq("id", target.id);

    await adminClient.from("security_audit_logs").insert({
      user_id: user.id,
      event_type: "lobby_action",
      severity: "info",
      metadata: { action: "join", match_id: target.id },
    });

    return new Response(
      JSON.stringify({
        match_id: target.id,
        map_id: target.map_id,
        rng_seed: target.rng_seed,
        team_slot: 1,
        status: "active",
      }),
      {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }

  return new Response(JSON.stringify({ error: "Acao desconhecida." }), {
    status: 400,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
});
