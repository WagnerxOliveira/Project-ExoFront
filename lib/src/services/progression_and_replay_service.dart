import 'package:exofront_core/exofront_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProgressionAndReplayService {
  static const String _completedActsKey = 'exofront_completed_acts_v1';
  static const String _savedReplaysKey = 'exofront_saved_replays_v1';
  static const int _maxSavedReplays = 8;

  Future<Set<String>> loadCompletedCampaignActs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_completedActsKey) ?? const <String>[];
      return list.toSet();
    } on Object {
      return <String>{};
    }
  }

  Future<void> markCampaignActCompleted(String actId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final current =
          (prefs.getStringList(_completedActsKey) ?? const <String>[]).toSet();
      current.add(actId);
      await prefs.setStringList(_completedActsKey, current.toList());
    } on Object {
      // Ignore storage errors in restricted environments
    }
  }

  Future<List<MatchReplay>> loadSavedReplays() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawList = prefs.getStringList(_savedReplaysKey) ?? const <String>[];
      final result = <MatchReplay>[];
      for (final raw in rawList) {
        try {
          result.add(MatchReplay.fromJsonString(raw));
        } on Object {
          // Skip malformed legacy entries
        }
      }
      return result;
    } on Object {
      return const <MatchReplay>[];
    }
  }

  Future<void> saveReplay(MatchReplay replay) async {
    if (replay.finalTick < 20) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final existing =
          List<String>.from(prefs.getStringList(_savedReplaysKey) ?? const []);
      existing.insert(0, replay.toJsonString());
      if (existing.length > _maxSavedReplays) {
        existing.removeRange(_maxSavedReplays, existing.length);
      }
      await prefs.setStringList(_savedReplaysKey, existing);
    } on Object {
      // Ignore storage errors in restricted environments
    }
  }
}
