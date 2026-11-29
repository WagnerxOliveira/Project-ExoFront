import 'package:exofront_core/exofront_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LockstepLobbyTicket {
  final String matchId;
  final String mapId;
  final int rngSeed;
  final int assignedTeam;
  final String status;

  const LockstepLobbyTicket({
    required this.matchId,
    required this.mapId,
    required this.rngSeed,
    required this.assignedTeam,
    required this.status,
  });

  String get shortRoomCode => matchId.substring(0, 8).toUpperCase();
}

/// Manages authoritative PvP 1v1 room creation/joining via Edge Function
/// and synchronizes deterministic [CommandIntent] packets over private Supabase Realtime channels.
class LockstepRoomService {
  RealtimeChannel? _activeChannel;
  final Map<int, String> _peerHashesByTick = <int, String>{};
  bool desyncDetected = false;

  SupabaseClient? get _clientOrNull {
    try {
      return Supabase.instance.client;
    } on Object {
      return null;
    }
  }

  Future<LockstepLobbyTicket> createLobby({
    required String mapId,
    required String faction,
    required String catalogChecksum,
  }) async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentUser == null) {
      throw StateError('Conecte sua Conta de Comandante primeiro.');
    }
    final resp = await client.functions.invoke(
      'matchmaking-lobby',
      body: <String, dynamic>{
        'action': 'create',
        'map_id': mapId,
        'faction': faction,
        'catalog_checksum': catalogChecksum,
      },
    );
    final data = resp.data as Map<String, dynamic>?;
    if (resp.status != 200 || data == null) {
      throw StateError(
        (data?['error'] as String?) ?? 'Falha ao criar sala multiplayer.',
      );
    }
    return LockstepLobbyTicket(
      matchId: data['match_id'] as String,
      mapId: data['map_id'] as String,
      rngSeed: (data['rng_seed'] as num).toInt(),
      assignedTeam: (data['team_slot'] as num).toInt(),
      status: data['status'] as String,
    );
  }

  Future<LockstepLobbyTicket> joinLobby({
    required String matchIdOrPrefix,
    required String faction,
    required String catalogChecksum,
  }) async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentUser == null) {
      throw StateError('Conecte sua Conta de Comandante primeiro.');
    }
    final resp = await client.functions.invoke(
      'matchmaking-lobby',
      body: <String, dynamic>{
        'action': 'join',
        'room_code': matchIdOrPrefix.trim(),
        'faction': faction,
        'catalog_checksum': catalogChecksum,
      },
    );
    final data = resp.data as Map<String, dynamic>?;
    if (resp.status != 200 || data == null) {
      throw StateError(
        (data?['error'] as String?) ?? 'Sala nao encontrada ou ja preenchida.',
      );
    }
    return LockstepLobbyTicket(
      matchId: data['match_id'] as String,
      mapId: data['map_id'] as String,
      rngSeed: (data['rng_seed'] as num).toInt(),
      assignedTeam: (data['team_slot'] as num).toInt(),
      status: data['status'] as String,
    );
  }

  Future<void> connectPrivateChannel({
    required String matchId,
    required void Function(CommandIntent cmd) onPeerCommand,
    void Function()? onPeerReady,
  }) async {
    await disconnect();
    final client = _clientOrNull;
    if (client == null) return;

    desyncDetected = false;
    _peerHashesByTick.clear();

    final channel = client.channel(
      'match:$matchId',
      opts: const RealtimeChannelConfig(private: true),
    );

    channel
        .onBroadcast(
          event: 'lockstep_cmd',
          callback: (payload) {
            final cmdMap = payload['cmd'];
            if (cmdMap is Map<String, dynamic>) {
              onPeerCommand(CommandIntent.fromJson(cmdMap));
            }
          },
        )
        .onBroadcast(
          event: 'peer_ready',
          callback: (_) => onPeerReady?.call(),
        )
        .onBroadcast(
          event: 'state_hash',
          callback: (payload) {
            final tick = (payload['tick'] as num?)?.toInt();
            final hash = payload['hash'] as String?;
            if (tick != null && hash != null) {
              _peerHashesByTick[tick] = hash;
            }
          },
        )
        .subscribe((status, _) {
          if (status == RealtimeSubscribeStatus.subscribed) {
            channel.sendBroadcastMessage(
              event: 'peer_ready',
              payload: <String, dynamic>{
                'ts': DateTime.now().millisecondsSinceEpoch,
              },
            );
          }
        });

    _activeChannel = channel;
  }

  void broadcastCommand(CommandIntent cmd) {
    _activeChannel?.sendBroadcastMessage(
      event: 'lockstep_cmd',
      payload: <String, dynamic>{'cmd': cmd.toJson()},
    );
  }

  void verifyOrBroadcastStateHash(int tick, String localHash) {
    final peerHash = _peerHashesByTick.remove(tick);
    if (peerHash != null && peerHash != localHash) {
      desyncDetected = true;
    }
    _activeChannel?.sendBroadcastMessage(
      event: 'state_hash',
      payload: <String, dynamic>{'tick': tick, 'hash': localHash},
    );
  }

  Future<void> disconnect() async {
    final ch = _activeChannel;
    _activeChannel = null;
    if (ch != null) {
      await _clientOrNull?.removeChannel(ch);
    }
  }
}
