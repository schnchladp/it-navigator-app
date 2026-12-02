import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../config.dart';
import '../models/models.dart';
import 'errors.dart';
import 'supabase_service.dart';

/// Результат загрузки данных.
class LoadedData {
  final List<Skill> skills;
  final List<Vacancy> vacancies;

  /// Текст для интерфейса: откуда взяты вакансии.
  final String sourceNote;

  const LoadedData({
    required this.skills,
    required this.vacancies,
    required this.sourceNote,
  });
}

Future<List<Skill>> _loadSkillsAsset() async {
  final raw = await rootBundle.loadString('assets/data/skills.json');
  final list = jsonDecode(raw) as List<dynamic>;
  return list.map((e) => Skill.fromJson(e as Map<String, dynamic>)).toList();
}

Future<List<Vacancy>> _loadDemoVacancies() async {
  final raw = await rootBundle.loadString('assets/data/vacancies.json');
  final list = jsonDecode(raw) as List<dynamic>;
  return list.map((e) => Vacancy.fromJson(e as Map<String, dynamic>)).toList();
}

/// Загрузка справочника и вакансий.
///
/// Если Supabase подключён, данные берутся из базы (туда вакансии с hh.ru записывает
/// скрипт backend/hh_sync.py). При пустой базе или ошибке показываем встроенный набор вакансий.
Future<LoadedData> loadData() async {
  final demoSkills = await _loadSkillsAsset();
  final demo = await _loadDemoVacancies();

  if (!supabaseConfigured) {
    return LoadedData(
      skills: demoSkills,
      vacancies: demo,
      sourceNote: 'Встроенный набор вакансий. '
          'Чтобы получать вакансии из базы, подключите Supabase.',
    );
  }

  try {
    final skills = await SupabaseService.fetchSkills();
    final vacancies = await SupabaseService.fetchVacancies();
    if (skills.isEmpty || vacancies.isEmpty) {
      return LoadedData(
        skills: demoSkills,
        vacancies: demo,
        sourceNote: 'База Supabase пуста (выполните supabase/seed.sql). Показан встроенный набор вакансий.',
      );
    }
    final demoCount = vacancies.where((v) => v.source == 'demo').length;
    final real = vacancies.length - demoCount;
    return LoadedData(
      skills: skills,
      vacancies: vacancies,
      sourceNote: 'База Supabase: ${vacancies.length} вакансий '
          '(реальных: $real, демо: $demoCount).',
    );
  } catch (e) {
    return LoadedData(
      skills: demoSkills,
      vacancies: demo,
      sourceNote: 'Не удалось получить данные из облака. ${friendlyError(e)} Показан встроенный набор вакансий.',
    );
  }
}
