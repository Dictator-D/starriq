import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/starriq_models.dart';

/// Persists multi-thread chat conversations and the user's Personal Memory profile locally.
class ChatStore {
  static const String _threadsKey = 'starriq_chat_threads_v2';
  static const String _memoryKey = 'starriq_personal_memory_v2';

  Future<List<ChatThreadModel>> loadThreads() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_threadsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => ChatThreadModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    } catch (_) {
      return [];
    }
  }

  Future<void> saveThreads(List<ChatThreadModel> threads) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = threads.take(30).toList();
    await prefs.setString(
      _threadsKey,
      jsonEncode(trimmed.map((t) => t.toJson()).toList()),
    );
  }

  Future<void> deleteThread(String threadId) async {
    final threads = await loadThreads();
    threads.removeWhere((t) => t.id == threadId);
    await saveThreads(threads);
  }

  Future<PersonalMemoryModel> loadMemory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_memoryKey);
    if (raw == null || raw.isEmpty) return PersonalMemoryModel.empty;
    try {
      return PersonalMemoryModel.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return PersonalMemoryModel.empty;
    }
  }

  Future<void> saveMemory(PersonalMemoryModel memory) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_memoryKey, jsonEncode(memory.toJson()));
  }
}
