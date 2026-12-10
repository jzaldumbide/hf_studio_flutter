import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/ai_provider_config.dart';
import '../models/ai_task_models.dart';

/// Persists active provider configuration and recent AI task history locally
/// across Android, iOS, and Web.
class SettingsStorage {
  const SettingsStorage();

  static const String _configKey = 'hf_studio_provider_config_v1';
  static const String _historyKey = 'hf_studio_history_v1';
  static const int _maxHistory = 20;

  Future<AiProviderConfig> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_configKey);
    return AiProviderConfig.decodeJson(raw) ?? AiProviderConfig.defaultConfig;
  }

  Future<void> saveConfig(AiProviderConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_configKey, config.encodeJson());
  }

  Future<List<HistoryEntry>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(HistoryEntry.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<HistoryEntry>> addHistoryEntry(HistoryEntry entry) async {
    final existing = await loadHistory();
    final updated = [entry, ...existing].take(_maxHistory).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _historyKey,
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
    return updated;
  }

  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }
}
