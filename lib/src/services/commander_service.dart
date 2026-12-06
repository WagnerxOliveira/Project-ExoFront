import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CommanderProfile {
  final String id;
  final String callsign;
  final String preferredFaction;
  final int eloRating;
  final int matchesPlayed;
  final int matchesWon;

  const CommanderProfile({
    required this.id,
    required this.callsign,
    required this.preferredFaction,
    required this.eloRating,
    required this.matchesPlayed,
    required this.matchesWon,
  });

  factory CommanderProfile.fromMap(Map<String, dynamic> map) {
    return CommanderProfile(
      id: map['id'] as String,
      callsign: map['callsign'] as String,
      preferredFaction: (map['preferred_faction'] as String?) ?? 'solarHuman',
      eloRating: (map['elo_rating'] as num?)?.toInt() ?? 1000,
      matchesPlayed: (map['matches_played'] as num?)?.toInt() ?? 0,
      matchesWon: (map['matches_won'] as num?)?.toInt() ?? 0,
    );
  }
}

class CommanderService {
  SupabaseClient? get _clientOrNull {
    try {
      return Supabase.instance.client;
    } on Object {
      return null;
    }
  }

  User? get currentUser => _clientOrNull?.auth.currentUser;

  Future<CommanderProfile?> fetchCurrentProfile() async {
    final client = _clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return null;
    try {
      final data = await client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();
      if (data == null) return null;
      return CommanderProfile.fromMap(data);
    } on Object {
      return null;
    }
  }

  Future<List<CommanderProfile>> fetchLeaderboard() async {
    final client = _clientOrNull;
    if (client == null) return const <CommanderProfile>[];
    try {
      final rows = await client.from('leaderboard_view').select().limit(15);
      return rows
          .map((e) => CommanderProfile.fromMap(e))
          .toList(growable: false);
    } on Object {
      return const <CommanderProfile>[];
    }
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final client = _clientOrNull;
    if (client == null) throw StateError('Supabase indisponivel offline.');
    await client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    final client = _clientOrNull;
    if (client == null) throw StateError('Supabase indisponivel offline.');
    await client.auth.signUp(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOut() async {
    await _clientOrNull?.auth.signOut();
  }

  Future<void> updateCallsign(String newCallsign) async {
    final client = _clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    await client
        .from('profiles')
        .update({'callsign': newCallsign.trim()})
        .eq('id', user.id);
  }

  /// Submits authoritative post-match deterministic summary to the Edge Function.
  Future<bool> submitMatchResult({
    String mode = 'skirmish_ai',
    String mapId = 'terra_3021_nexus',
    required String faction,
    required bool won,
    required int rngSeed,
    required String catalogChecksum,
    required int finalTick,
    required String finalStateHash,
    required int unitsTrained,
    required int enemiesEliminated,
  }) async {
    final client = _clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null || finalTick < 100) return false;

    final rawIdempotency =
        '${user.id}:$mode:$mapId:$rngSeed:$finalTick:$finalStateHash:${DateTime.now().millisecondsSinceEpoch}';
    final idempotencyKey =
        sha256.convert(utf8.encode(rawIdempotency)).toString().substring(0, 32);

    try {
      final response = await client.functions.invoke(
        'submit-match-result',
        body: <String, dynamic>{
          'mode': mode,
          'map_id': mapId,
          'faction': faction,
          'won': won,
          'rng_seed': rngSeed,
          'catalog_checksum': catalogChecksum,
          'final_tick': finalTick,
          'final_state_hash': finalStateHash,
          'units_trained': unitsTrained,
          'enemies_eliminated': enemiesEliminated,
          'idempotency_key': idempotencyKey,
        },
      );
      return response.status == 200;
    } on Object {
      return false;
    }
  }
}
