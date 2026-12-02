import '../models/models.dart';

/// Результат сравнения профиля с одной вакансией (формула S(P, V)).
class MatchResult {
  final Vacancy vacancy;

  /// Процент соответствия, 0..100.
  final double percent;

  /// Навыки вакансии, которые есть у пользователя.
  final List<Skill> matched;

  /// Навыки вакансии, которых у пользователя нет.
  final List<Skill> missing;

  /// Сумма весов совпавших навыков и сумма весов всех требуемых навыков.
  final int matchedWeight;
  final int totalWeight;

  /// Порог соответствия (в процентах), с которым создан результат.
  final int threshold;

  const MatchResult({
    required this.vacancy,
    required this.percent,
    required this.matched,
    required this.missing,
    required this.matchedWeight,
    required this.totalWeight,
    required this.threshold,
  });

  /// Подходящая ли вакансия (целочисленное сравнение без ошибок округления).
  bool get isSuitable => totalWeight > 0 && matchedWeight * 100 >= threshold * totalWeight;

  /// Процент, округлённый до целого, для показа на экране.
  int get percentRounded => percent.round();
}

/// Результат моделирования добавления навыка: ΔN(s) = N(P ∪ {s}) − N(P).
class SimulationResult {
  final Skill skill;
  final int before;
  final int after;

  /// Вакансии, которые стали подходящими благодаря новому навыку.
  final List<MatchResult> newlySuitable;

  const SimulationResult({
    required this.skill,
    required this.before,
    required this.after,
    required this.newlySuitable,
  });

  int get delta => after - before;
}

/// Рекомендация: какой навык изучить и почему.
class Recommendation {
  final Skill skill;

  /// Прирост числа подходящих вакансий.
  final int delta;

  /// В скольких вакансиях выбранной выборки навык требуется.
  final int demand;

  /// Размер выборки (сколько вакансий проанализировано).
  final int totalVacancies;

  final int before;
  final int after;

  const Recommendation({
    required this.skill,
    required this.delta,
    required this.demand,
    required this.totalVacancies,
    required this.before,
    required this.after,
  });

  /// Объяснение для пользователя: почему предложен именно этот навык.
  String get explanation {
    final buf = StringBuffer();
    buf.write('${skill.name} требуется в $demand из $totalVacancies вакансий вашей выборки. ');
    if (delta > 0) {
      buf.write('Если освоить его, подходящих вакансий станет $after вместо $before (+$delta).');
    } else {
      buf.write('Сам по себе он пока не добавит подходящих вакансий '
          '(останется $before), но приблизит вас к требованиям работодателей.');
    }
    return buf.toString();
  }
}

/// Все расчёты приложения. Не зависит от Flutter, поэтому легко тестируется.
class Analyzer {
  final Map<String, Skill> skills;

  /// Порог соответствия в процентах: вакансия подходит, если совпало не меньше.
  final int threshold;

  Analyzer(List<Skill> list, {this.threshold = kDefaultThreshold})
      : skills = {for (final s in list) s.id: s};

  /// Отбор вакансий по настройкам профиля: направление, город, формат, зарплата.
  List<Vacancy> candidates(List<Vacancy> all, UserProfile profile) {
    return all.where((v) {
      final dirs = profile.directions;
      if (dirs.isNotEmpty && !dirs.contains(v.direction)) {
        return false;
      }
      if (profile.format != 'any' && v.format != profile.format) {
        return false;
      }
      // Удалённая вакансия подходит для любого города.
      if (profile.city.isNotEmpty && v.format != 'remote' && v.city != profile.city) {
        return false;
      }
      final wanted = profile.desiredSalary;
      if (wanted != null && wanted > 0) {
        final from = v.salaryFrom;
        // Если зарплата не указана, вакансию не скрываем.
        if (from != null && from < wanted) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  /// S(P, V) = Σ w(s ∈ P ∩ V) / Σ w(s ∈ V) × 100%.
  MatchResult match(Set<String> owned, Vacancy v) {
    var total = 0;
    var got = 0;
    final matched = <Skill>[];
    final missing = <Skill>[];
    for (final id in v.skillIds) {
      final skill = skills[id];
      if (skill == null) {
        continue; // навык, которого нет в справочнике, не учитываем
      }
      total += skill.weight;
      if (owned.contains(id)) {
        got += skill.weight;
        matched.add(skill);
      } else {
        missing.add(skill);
      }
    }
    final percent = total == 0 ? 0.0 : got * 100 / total;
    return MatchResult(
      vacancy: v,
      percent: percent,
      matched: matched,
      missing: missing,
      matchedWeight: got,
      totalWeight: total,
      threshold: threshold,
    );
  }

  /// Ранжирование: сначала самые подходящие.
  List<MatchResult> rank(Set<String> owned, List<Vacancy> vacancies) {
    final list = vacancies.map((v) => match(owned, v)).toList();
    list.sort((a, b) {
      final byPercent = b.percent.compareTo(a.percent);
      if (byPercent != 0) {
        return byPercent;
      }
      return a.vacancy.title.compareTo(b.vacancy.title);
    });
    return list;
  }

  /// N(P): число подходящих вакансий.
  int countSuitable(Set<String> owned, List<Vacancy> vacancies) {
    var n = 0;
    for (final v in vacancies) {
      if (match(owned, v).isSuitable) {
        n++;
      }
    }
    return n;
  }

  /// Моделирование: временно добавляем навык, профиль при этом не меняется.
  SimulationResult simulate(Set<String> owned, Skill skill, List<Vacancy> vacancies) {
    final withSkill = <String>{...owned, skill.id};
    final newly = <MatchResult>[];
    var before = 0;
    var after = 0;
    for (final v in vacancies) {
      final a = match(owned, v);
      final b = match(withSkill, v);
      if (a.isSuitable) {
        before++;
      }
      if (b.isSuitable) {
        after++;
        if (!a.isSuitable) {
          newly.add(b);
        }
      }
    }
    newly.sort((x, y) => y.percent.compareTo(x.percent));
    return SimulationResult(skill: skill, before: before, after: after, newlySuitable: newly);
  }

  /// Рекомендации по навыкам: по приросту вакансий, затем по востребованности.
  List<Recommendation> recommend(Set<String> owned, List<Vacancy> vacancies, {int limit = 5}) {
    final demand = <String, int>{};
    for (final v in vacancies) {
      for (final id in v.skillIds) {
        if (!owned.contains(id) && skills.containsKey(id)) {
          demand[id] = (demand[id] ?? 0) + 1;
        }
      }
    }
    final result = <Recommendation>[];
    for (final entry in demand.entries) {
      final skill = skills[entry.key]!;
      final sim = simulate(owned, skill, vacancies);
      result.add(Recommendation(
        skill: skill,
        delta: sim.delta,
        demand: entry.value,
        totalVacancies: vacancies.length,
        before: sim.before,
        after: sim.after,
      ));
    }
    result.sort((a, b) {
      if (b.delta != a.delta) {
        return b.delta.compareTo(a.delta);
      }
      if (b.demand != a.demand) {
        return b.demand.compareTo(a.demand);
      }
      return b.skill.weight.compareTo(a.skill.weight);
    });
    return result.take(limit).toList();
  }
}
