import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../models/models.dart';
import 'errors.dart';

/// Результат регистрации или входа.
class AuthOutcome {
  /// Текст ошибки для пользователя. null — всё прошло успешно.
  final String? error;

  /// Нужно подтвердить почту (если подтверждение включено в Supabase).
  final bool needsConfirmation;

  const AuthOutcome({this.error, this.needsConfirmation = false});
}

/// Вся работа с Supabase: вход, справочник, вакансии, профиль.
class SupabaseService {
  static Future<void> init() async {
    if (!supabaseConfigured) {
      return;
    }
    await Supabase.initialize(url: kSupabaseUrl, anonKey: kSupabaseAnonKey);
  }

  static SupabaseClient get _c => Supabase.instance.client;

  static String? get email => supabaseConfigured ? _c.auth.currentUser?.email : null;

  static Stream<AuthState> get authChanges => _c.auth.onAuthStateChange;

  static Future<AuthOutcome> signIn(String email, String password) async {
    try {
      await _c.auth.signInWithPassword(email: email, password: password);
      return const AuthOutcome();
    } catch (e) {
      return AuthOutcome(error: friendlyError(e));
    }
  }

  static Future<AuthOutcome> signUp(String email, String password) async {
    try {
      final response = await _c.auth.signUp(email: email, password: password);
      // Если подтверждение почты включено, сессии пока нет.
      return AuthOutcome(needsConfirmation: response.session == null);
    } catch (e) {
      return AuthOutcome(error: friendlyError(e));
    }
  }

  static Future<void> signOut() => _c.auth.signOut();

  static Future<List<Skill>> fetchSkills() async {
    final rows = await _c.from('skills').select();
    return rows.map((r) => Skill.fromJson(r)).toList();
  }

  static Future<List<Vacancy>> fetchVacancies() async {
    final rows = await _c
        .from('vacancies')
        .select('*, vacancy_skills(skill_id)')
        .eq('is_active', true)
        .limit(2000);
    return rows.map((r) => Vacancy.fromRow(r)).toList();
  }

  /// Профиль текущего пользователя. null, если пользователь ещё ничего не сохранял.
  static Future<UserProfile?> loadProfile() async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) {
      return null;
    }
    final p = await _c.from('profiles').select().eq('user_id', uid).maybeSingle();
    final s = await _c.from('user_skills').select('skill_id').eq('user_id', uid);
    if (p == null && s.isEmpty) {
      return null;
    }
    final th = (p?['threshold'] as num?)?.toInt() ?? kDefaultThreshold;
    return UserProfile(
      direction: p?['direction'] as String? ?? 'backend',
      city: p?['city'] as String? ?? '',
      format: p?['format'] as String? ?? 'any',
      desiredSalary: (p?['desired_salary'] as num?)?.toInt(),
      threshold: th.clamp(50, 100),
      skills: s.map((r) => r['skill_id'] as String).toSet(),
    );
  }

  static Future<void> saveProfile(UserProfile profile) async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) {
      return;
    }
    await _c.from('profiles').upsert({
      'user_id': uid,
      'direction': profile.direction,
      'city': profile.city,
      'format': profile.format,
      'desired_salary': profile.desiredSalary,
      'threshold': profile.threshold,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
    await _c.from('user_skills').delete().eq('user_id', uid);
    if (profile.skills.isNotEmpty) {
      await _c.from('user_skills').insert([
        for (final id in profile.skills) {'user_id': uid, 'skill_id': id},
      ]);
    }
  }

  /// Избранные вакансии текущего пользователя.
  static Future<Set<String>> loadFavorites() async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) {
      return <String>{};
    }
    final rows = await _c.from('favorites').select('vacancy_id').eq('user_id', uid);
    return rows.map((r) => r['vacancy_id'] as String).toSet();
  }

  static Future<void> setFavorite(String vacancyId, bool on) async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) {
      return;
    }
    if (on) {
      await _c.from('favorites').upsert({'user_id': uid, 'vacancy_id': vacancyId});
    } else {
      await _c.from('favorites').delete().eq('user_id', uid).eq('vacancy_id', vacancyId);
    }
  }

  static Future<void> addFavorites(Set<String> ids) async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null || ids.isEmpty) {
      return;
    }
    await _c.from('favorites').upsert([
      for (final id in ids) {'user_id': uid, 'vacancy_id': id},
    ]);
  }

  /// Имя в профиле. Пустая строка, если не задано.
  static Future<String> loadName() async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) {
      return '';
    }
    final row = await _c.from('profiles').select('display_name').eq('user_id', uid).maybeSingle();
    return (row?['display_name'] as String?) ?? '';
  }

  static Future<void> saveName(String name) async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) {
      return;
    }
    await _c.from('profiles').upsert({'user_id': uid, 'display_name': name});
  }
}
