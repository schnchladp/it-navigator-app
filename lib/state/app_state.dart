import 'dart:async';

import 'package:flutter/foundation.dart';

import '../config.dart';
import '../models/models.dart';
import '../services/analysis.dart';
import '../services/data_source.dart';
import '../services/storage.dart';
import '../services/errors.dart';
import '../services/supabase_service.dart';

/// Состояние приложения: справочник, вакансии, профиль, вход.
class AppState extends ChangeNotifier {
  final ProfileStorage _storage = ProfileStorage();

  List<Skill> skills = <Skill>[];
  List<Vacancy> vacancies = <Vacancy>[];
  UserProfile profile = UserProfile.empty();

  /// Навыки, которые пользователь «примеряет». В профиль они не попадают.
  final Set<String> trial = <String>{};

  /// Избранные вакансии (на устройстве).
  Set<String> favorites = <String>{};

  /// Активная вкладка нижнего меню: 0 — главная, 1 — анализ, 2 — избранное, 3 — профиль.
  int tab = 0;

  void setTab(int index) {
    tab = index;
    notifyListeners();
  }

  /// Имя в профиле (необязательное, на устройстве).
  String name = '';

  bool ready = false;
  bool loading = true;
  bool guest = false;
  bool authBusy = false;
  String? authMessage;
  bool authIsError = false;
  String? syncError;
  String sourceNote = '';
  String? email;

  Analyzer _analyzer = Analyzer(<Skill>[]);
  Analyzer get analyzer => _analyzer;

  StreamSubscription<dynamic>? _authSub;
  Future<void> _saveChain = Future<void>.value();

  bool get signedIn => email != null;

  /// Нужно ли показать экран входа: Supabase подключён, пользователь не вошёл и не выбрал гостевой режим.
  bool get needsAuth => supabaseConfigured && !signedIn && !guest;

  Future<void> init() async {
    if (supabaseConfigured) {
      email = SupabaseService.email;
      _authSub = SupabaseService.authChanges.listen((_) => _onAuthChanged());
    }
    await _loadProfile();
    await _loadFavorites();
    await _loadName();
    await reload();
    ready = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  void _rebuildAnalyzer() {
    _analyzer = Analyzer(skills, threshold: profile.threshold);
  }

  /// Загрузка (или повторная загрузка) справочника и вакансий.
  Future<void> reload() async {
    loading = true;
    notifyListeners();
    final data = await loadData();
    skills = data.skills;
    vacancies = data.vacancies;
    sourceNote = data.sourceNote;
    _rebuildAnalyzer();
    loading = false;
    notifyListeners();
  }

  Future<void> _loadProfile() async {
    if (supabaseConfigured && email != null) {
      try {
        final remote = await SupabaseService.loadProfile();
        profile = remote ?? UserProfile.empty();
        syncError = null;
        _rebuildAnalyzer();
        return;
      } catch (e) {
        syncError = 'Не удалось загрузить профиль из облака, показан локальный. ${friendlyError(e)}';
      }
    }
    profile = await _storage.load();
    _rebuildAnalyzer();
  }

  Future<void> _onAuthChanged() async {
    final now = SupabaseService.email;
    if (now == email) {
      return;
    }
    final wasSignedIn = email != null;
    email = now;
    trial.clear();
    if (now != null) {
      guest = false;
    }
    await _loadProfile();
    if (now == null && wasSignedIn) {
      // Вышли из аккаунта: избранное и имя остаются в облаке, на устройстве очищаем.
      favorites = <String>{};
      name = '';
      await _storage.saveFavorites(favorites);
      await _storage.saveName('');
    } else {
      await _loadFavorites();
      await _loadName();
    }
    notifyListeners();
  }

  bool get _cloud => supabaseConfigured && signedIn;

  /// Избранное: в облаке для вошедшего пользователя, иначе на устройстве.
  /// Что накопилось на устройстве до входа, переносится в облако.
  Future<void> _loadFavorites() async {
    final local = await _storage.loadFavorites();
    if (!_cloud) {
      favorites = local;
      return;
    }
    try {
      final remote = await SupabaseService.loadFavorites();
      final missing = local.difference(remote);
      if (missing.isNotEmpty) {
        try {
          await SupabaseService.addFavorites(missing);
        } catch (_) {
          // Часть вакансий могла исчезнуть из базы: не мешаем остальному.
        }
      }
      favorites = {...remote, ...local};
      await _storage.saveFavorites(favorites);
    } catch (e) {
      favorites = local;
      syncError = 'Не удалось загрузить избранное из облака. ${friendlyError(e)}';
    }
  }

  Future<void> _loadName() async {
    final local = await _storage.loadName();
    if (!_cloud) {
      name = local;
      return;
    }
    try {
      final remote = await SupabaseService.loadName();
      if (remote.isNotEmpty) {
        name = remote;
        await _storage.saveName(remote);
      } else {
        name = local;
        if (local.isNotEmpty) {
          await SupabaseService.saveName(local);
        }
      }
    } catch (_) {
      name = local;
    }
  }

  /// Выбрать направления (пустое множество — любое).
  void setDirections(Set<String> set) {
    trial.clear();
    updateProfile(profile.copyWith(direction: encodeDirections(set)));
  }

  void toggleDirection(String key) {
    final next = <String>{...profile.directions};
    if (!next.add(key)) {
      next.remove(key);
    }
    setDirections(next);
  }

  void setName(String value) {
    name = value.trim();
    _storage.saveName(name);
    if (_cloud) {
      SupabaseService.saveName(name).catchError((Object e) {
        syncError = 'Имя не сохранилось в облаке. ${friendlyError(e)}';
        notifyListeners();
      });
    }
    notifyListeners();
  }

  bool isFavorite(String vacancyId) => favorites.contains(vacancyId);

  void toggleFavorite(String vacancyId) {
    final next = <String>{...favorites};
    if (!next.add(vacancyId)) {
      next.remove(vacancyId);
    }
    favorites = next;
    _storage.saveFavorites(next);
    if (_cloud) {
      SupabaseService.setFavorite(vacancyId, next.contains(vacancyId)).catchError((Object e) {
        syncError = 'Избранное не сохранилось в облаке. ${friendlyError(e)}';
        notifyListeners();
      });
    }
    notifyListeners();
  }


  /// Проверка полей до обращения к серверу. Возвращает текст ошибки или null.
  String? _checkCredentials(String mail, String password) {
    final m = mail.trim();
    if (m.isEmpty || password.isEmpty) {
      return 'Введите почту и пароль.';
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(m)) {
      return 'Проверьте адрес почты: он указан неверно.';
    }
    return null;
  }

  Future<void> signIn(String mail, String password) async {
    final problem = _checkCredentials(mail, password);
    if (problem != null) {
      authMessage = problem;
      authIsError = true;
      notifyListeners();
      return;
    }
    authBusy = true;
    authMessage = null;
    notifyListeners();
    final outcome = await SupabaseService.signIn(mail.trim(), password);
    authMessage = outcome.error;
    authIsError = outcome.error != null;
    authBusy = false;
    await _onAuthChanged();
    notifyListeners();
  }

  Future<void> signUp(String mail, String password) async {
    final problem = _checkCredentials(mail, password);
    if (problem != null) {
      authMessage = problem;
      authIsError = true;
      notifyListeners();
      return;
    }
    if (password.length < 6) {
      authMessage = 'Пароль слишком короткий: нужно не меньше 6 символов.';
      authIsError = true;
      notifyListeners();
      return;
    }
    authBusy = true;
    authMessage = null;
    notifyListeners();
    final outcome = await SupabaseService.signUp(mail.trim(), password);
    authIsError = outcome.error != null;
    if (outcome.error != null) {
      authMessage = outcome.error;
    } else if (outcome.needsConfirmation) {
      authMessage = 'Мы отправили письмо. Подтвердите почту и затем войдите.';
    }
    authBusy = false;
    await _onAuthChanged();
    notifyListeners();
  }

  Future<void> signOut() async {
    await SupabaseService.signOut();
    guest = false;
    await _onAuthChanged();
    notifyListeners();
  }

  void continueAsGuest() {
    guest = true;
    authMessage = null;
    notifyListeners();
  }

  /// Вернуться к экрану входа из гостевого режима.
  void goToLogin() {
    guest = false;
    notifyListeners();
  }


  void updateProfile(UserProfile next) {
    profile = next;
    _rebuildAnalyzer();
    _persist();
    notifyListeners();
  }

  void _persist() {
    final snapshot = profile;
    final remote = supabaseConfigured && signedIn;
    _saveChain = _saveChain.then((_) async {
      try {
        if (remote) {
          await SupabaseService.saveProfile(snapshot);
        } else {
          await _storage.save(snapshot);
        }
        if (syncError != null) {
          syncError = null;
          notifyListeners();
        }
      } catch (e) {
        syncError = 'Изменения не сохранены в облаке. ${friendlyError(e)}';
        notifyListeners();
      }
    });
  }

  void toggleSkill(String id) {
    final next = <String>{...profile.skills};
    if (!next.add(id)) {
      next.remove(id);
    }
    trial.remove(id);
    updateProfile(profile.copyWith(skills: next));
  }

  void addSkill(String id) {
    trial.remove(id);
    updateProfile(profile.copyWith(skills: <String>{...profile.skills, id}));
  }

  void toggleTrial(String id) {
    if (!trial.add(id)) {
      trial.remove(id);
    }
    notifyListeners();
  }

  void clearTrial() {
    trial.clear();
    notifyListeners();
  }


  Skill? skillById(String id) => _analyzer.skills[id];

  /// Вакансии, отобранные по настройкам профиля.
  List<Vacancy> get candidates => _analyzer.candidates(vacancies, profile);

  /// Навыки профиля вместе с примеряемыми.
  Set<String> get effective => <String>{...profile.skills, ...trial};

  int get beforeCount => _analyzer.countSuitable(profile.skills, candidates);

  int get afterCount => _analyzer.countSuitable(effective, candidates);

  /// Среднее совпадение с учётом примеряемых навыков, в процентах.
  double get averagePercent {
    final list = candidates;
    if (list.isEmpty) {
      return 0;
    }
    final skillsNow = effective;
    var sum = 0.0;
    for (final v in list) {
      sum += _analyzer.match(skillsNow, v).percent;
    }
    return sum / list.length;
  }

  /// Рекомендации относительно текущего набора (с учётом примеряемых навыков).
  List<Recommendation> recommendations({int limit = 5}) {
    return _analyzer.recommend(effective, candidates, limit: limit);
  }

  /// Навыки, которые встречаются в отобранных вакансиях, плюс уже освоенные.
  List<Skill> get relevantSkills {
    final ids = <String>{...profile.skills};
    for (final v in candidates) {
      ids.addAll(v.skillIds);
    }
    final list = <Skill>[];
    for (final id in ids) {
      final s = _analyzer.skills[id];
      if (s != null) {
        list.add(s);
      }
    }
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  /// Прирост подходящих вакансий от одного навыка (относительно профиля).
  int gainOf(Skill s) {
    final list = candidates;
    return _analyzer.countSuitable(<String>{...profile.skills, s.id}, list) -
        _analyzer.countSuitable(profile.skills, list);
  }

  /// Города из загруженных вакансий.
  List<String> get cities {
    final set = <String>{};
    for (final v in vacancies) {
      if (v.city.isNotEmpty) {
        set.add(v.city);
      }
    }
    final list = set.toList()..sort();
    return list;
  }
}
