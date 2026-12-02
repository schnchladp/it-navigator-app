import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

/// Хранение профиля на устройстве.
class ProfileStorage {
  static const String _key = 'it_navigator_profile_v1';

  Future<UserProfile> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) {
        return UserProfile.empty();
      }
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return UserProfile.empty();
    }
  }

  Future<void> save(UserProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(profile.toJson()));
    } catch (_) {
      // Профиль не сохранился, но работа приложения от этого не зависит.
    }
  }

  static const String _favKey = 'it_navigator_favorites_v1';

  /// Избранные вакансии (хранятся на устройстве).
  Future<Set<String>> loadFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (prefs.getStringList(_favKey) ?? <String>[]).toSet();
    } catch (_) {
      return <String>{};
    }
  }

  Future<void> saveFavorites(Set<String> ids) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_favKey, ids.toList());
    } catch (_) {
      // Избранное не сохранилось, работа приложения от этого не зависит.
    }
  }

  static const String _nameKey = 'it_navigator_name_v1';

  /// Отображаемое имя в профиле (хранится на устройстве).
  Future<String> loadName() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_nameKey) ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<void> saveName(String name) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_nameKey, name);
    } catch (_) {
      // Имя не сохранилось, работа приложения от этого не зависит.
    }
  }
}
