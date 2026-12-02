import 'package:flutter_test/flutter_test.dart';
import 'package:it_navigator/models/models.dart';
import 'package:it_navigator/services/analysis.dart';

Skill skill(String id, int weight, [List<String> aliases = const []]) => Skill(
      id: id,
      name: id,
      category: 'Тест',
      weight: weight,
      aliases: aliases,
    );

Vacancy vacancy(String id, List<String> skills,
        {String direction = 'backend',
        String city = 'Москва',
        String format = 'office',
        int? salary}) =>
    Vacancy(
      id: id,
      title: id,
      company: 'Компания',
      direction: direction,
      level: 'junior',
      city: city,
      format: format,
      salaryFrom: salary,
      skillIds: skills,
      description: '',
      url: null,
    );

void main() {
  final skillList = [
    skill('python', 3),
    skill('sql', 3),
    skill('git', 1),
    skill('django', 2),
    skill('rest', 2),
    skill('docker', 2),
  ];
  // Порог 60 % для расчётов в тестах; порог по умолчанию (70 %) проверяется отдельно.
  final analyzer = Analyzer(skillList, threshold: 60);
  final owned = <String>{'python', 'sql', 'git'};

  final v1 = vacancy('v1', ['python', 'sql', 'git', 'django', 'rest']); // вес 11
  final v2 = vacancy('v2', ['python', 'django', 'rest', 'docker']); // вес 9
  final v3 = vacancy('v3', ['python', 'django']); // вес 5
  final v4 = vacancy('v4', ['python', 'django', 'docker']); // вес 7

  test('формула S(P, V): 7 из 11 = 63,6 %', () {
    final r = analyzer.match(owned, v1);
    expect(r.percent, closeTo(63.636, 0.01));
    expect(r.matched.length, 3);
    expect(r.missing.map((s) => s.id), ['django', 'rest']);
    expect(r.isSuitable, isTrue);
  });

  test('вакансия без совпадений не подходит', () {
    final r = analyzer.match(<String>{}, v1);
    expect(r.percent, 0);
    expect(r.isSuitable, isFalse);
  });

  test('граница порога: ровно 60 % считается подходящей', () {
    final r = analyzer.match(owned, v3); // 3 из 5
    expect(r.percent, closeTo(60, 0.0001));
    expect(r.isSuitable, isTrue);
  });

  test('N(P): считаем подходящие вакансии', () {
    expect(analyzer.countSuitable(owned, [v1, v2, v4]), 1);
  });

  test('моделирование Django: прирост +1, профиль не меняется', () {
    final before = <String>{...owned};
    final sim = analyzer.simulate(owned, analyzer.skills['django']!, [v1, v2, v4]);
    expect(sim.before, 1);
    expect(sim.after, 2);
    expect(sim.delta, 1);
    expect(sim.newlySuitable.map((r) => r.vacancy.id), ['v4']);
    expect(owned, before);
  });

  test('рекомендации: сначала больший прирост, затем востребованность', () {
    final recs = analyzer.recommend(owned, [v1, v2, v4]);
    expect(recs.first.skill.id, 'django');
    expect(recs[1].skill.id, 'docker');
    expect(recs.last.skill.id, 'rest');
    expect(recs.last.delta, 0);
  });

  test('фильтры профиля: направление, формат, город, зарплата', () {
    final a = vacancy('a', ['python'], salary: 50000);
    final b = vacancy('b', ['python'], direction: 'qa');
    final c = vacancy('c', ['python'], format: 'remote', city: 'Казань');
    final d = vacancy('d', ['python'], city: 'Казань');
    final all = [a, b, c, d];

    UserProfile profile(
            {String direction = 'backend',
            String city = '',
            String format = 'any',
            int? salary}) =>
        UserProfile(
          direction: direction,
          city: city,
          format: format,
          desiredSalary: salary,
          skills: const <String>{},
        );

    expect(analyzer.candidates(all, profile()).map((v) => v.id), ['a', 'c', 'd']);
    // удалённая вакансия подходит для любого города
    expect(analyzer.candidates(all, profile(city: 'Москва')).map((v) => v.id), ['a', 'c']);
    expect(analyzer.candidates(all, profile(format: 'remote')).map((v) => v.id), ['c']);
    // зарплата не указана: вакансию не скрываем; указана и ниже желаемой: скрываем
    expect(analyzer.candidates(all, profile(salary: 60000)).map((v) => v.id), ['c', 'd']);
    expect(analyzer.candidates(all, profile(direction: 'all')).length, 4);
  });

  test('порог по умолчанию 70 %: 63,6 % уже не подходит, при пороге 60 % подходит', () {
    final strict = Analyzer(skillList);
    expect(strict.threshold, 70);
    expect(strict.match(owned, v1).isSuitable, isFalse);
    expect(analyzer.match(owned, v1).isSuitable, isTrue);
  });

  test('профиль: сохранение в JSON и ограничение порога 50..100', () {
    const profile = UserProfile(
      direction: 'qa',
      city: 'Казань',
      format: 'remote',
      desiredSalary: 70000,
      threshold: 80,
      skills: <String>{'python'},
    );
    final back = UserProfile.fromJson(profile.toJson());
    expect(back.direction, 'qa');
    expect(back.city, 'Казань');
    expect(back.format, 'remote');
    expect(back.desiredSalary, 70000);
    expect(back.threshold, 80);
    expect(back.skills, {'python'});
    expect(UserProfile.fromJson({'threshold': 10}).threshold, 50);
    expect(UserProfile.fromJson({'threshold': 500}).threshold, 100);
    expect(UserProfile.fromJson(<String, dynamic>{}).threshold, kDefaultThreshold);
  });

  test('вакансия из строки Supabase с вложенными vacancy_skills', () {
    final v = Vacancy.fromRow({
      'id': 'hh-1',
      'title': 'Стажёр QA',
      'company': 'Компания',
      'direction': 'qa',
      'level': 'intern',
      'city': 'Москва',
      'format': 'remote',
      'salary_from': 50000,
      'description': 'Описание',
      'url': 'https://hh.ru/vacancy/1',
      'source': 'hh',
      'vacancy_skills': [
        {'skill_id': 'python'},
        {'skill_id': 'sql'},
      ],
    });
    expect(v.skillIds, ['python', 'sql']);
    expect(v.salaryFrom, 50000);
    expect(v.source, 'hh');
    expect(v.url, 'https://hh.ru/vacancy/1');
  });
}
