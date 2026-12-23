import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/recipe.dart';

class StorageService {
  static const _kApiKey = 'gemini_api_key';
  static const _kTextModel = 'gemini_text_model';
  static const _kTtsModel = 'gemini_tts_model';
  static const _kVoiceName = 'gemini_voice_name';
  static const _kSavedRecipes = 'saved_recipes_v1';
  static const _kChatHistory = 'chat_history_v1';

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return AppSettings(
      apiKey: prefs.getString(_kApiKey) ?? '',
      textModel: prefs.getString(_kTextModel) ?? 'gemini-4-hydrogen',
      ttsModel: prefs.getString(_kTtsModel) ?? 'gemini-3.8-flash-lite-tts',
      voiceName: prefs.getString(_kVoiceName) ?? 'Kore',
    );
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kApiKey, settings.apiKey.trim());
    await prefs.setString(_kTextModel, settings.textModel);
    await prefs.setString(_kTtsModel, settings.ttsModel);
    await prefs.setString(_kVoiceName, settings.voiceName);
  }

  Future<List<Recipe>> loadSavedRecipes() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kSavedRecipes);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    return Recipe.decodeList(raw);
  }

  Future<void> saveRecipes(List<Recipe> recipes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSavedRecipes, Recipe.encodeList(recipes));
  }

  Future<List<ChatMessage>> loadChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kChatHistory);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map>()
          .map((m) => ChatMessage.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveChatHistory(List<ChatMessage> messages) async {
    final prefs = await SharedPreferences.getInstance();
    // Keep last 60 messages locally
    final trimmed = messages.length > 60
        ? messages.sublist(messages.length - 60)
        : messages;
    await prefs.setString(
      _kChatHistory,
      jsonEncode(trimmed.map((m) => m.toJson()).toList()),
    );
  }

  Future<void> clearChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kChatHistory);
  }
}
