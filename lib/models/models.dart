/// Модели данных «IT Навигатора».
///
/// Соответствуют таблицам базы (supabase/schema.sql):
/// skills, vacancies + vacancy_skills, profiles + user_skills.

/// Порог соответствия по умолчанию: вакансия «подходит», если совпало не меньше 70 % по весам навыков.
const int kDefaultThreshold = 70;

/// Направления вакансий. 'all' означает «любое».
const Map<String, String> kDirections = {
  'backend': 'Backend-разработчик',
  'frontend': 'Frontend-разработчик',
  'qa': 'Тестировщик (QA)',
  'analytics': 'Аналитик данных',
  'ml': 'ML / Data Science',
  'all': 'Любое направление',
};

/// Формат работы. 'any' означает «любой».
const Map<String, String> kFormats = {
  'any': 'Любой формат',
  'office': 'Офис',
  'remote': 'Удалённо',
  'hybrid': 'Гибрид',
};

/// Уровень вакансии.
const Map<String, String> kLevels = {
  'intern': 'Стажировка',
  'junior': 'Junior',
};

/// Навык из справочника. Вес (1 — базовый, 3 — ключевой) задаёт администратор.
class Skill {
  final String id;
  final String name;
  final String category;
  final int weight;
  final List<String> aliases;

  const Skill({
    required this.id,
    required this.name,
    required this.category,
    required this.weight,
    required this.aliases,
  });

  factory Skill.fromJson(Map<String, dynamic> json) {
    final rawAliases = json['aliases'] as List<dynamic>? ?? <dynamic>[];
    return Skill(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      weight: (json['weight'] as num).toInt(),
      aliases: rawAliases.map((e) => e as String).toList(),
    );
  }
}

/// Вакансия или стажировка.
class Vacancy {
  final String id;
  final String title;
  final String company;
  final String direction;
  final String level;
  final String city;
  final String format;
  final int? salaryFrom;
  final List<String> skillIds;
  final String description;

  /// Ссылка на исходное предложение. У демо-вакансий её нет.
  final String? url;

  /// Откуда вакансия: 'demo' или 'hh'.
  final String source;

  const Vacancy({
    required this.id,
    required this.title,
    required this.company,
    required this.direction,
    required this.level,
    required this.city,
    required this.format,
    required this.salaryFrom,
    required this.skillIds,
    required this.description,
    required this.url,
    this.source = 'demo',
  });

  /// Из встроенного файла assets/data/vacancies.json.
  factory Vacancy.fromJson(Map<String, dynamic> json) {
    final rawSkills = json['skills'] as List<dynamic>? ?? <dynamic>[];
    return Vacancy(
      id: json['id'] as String,
      title: json['title'] as String,
      company: json['company'] as String,
      direction: json['direction'] as String,
      level: json['level'] as String,
      city: json['city'] as String,
      format: json['format'] as String,
      salaryFrom: (json['salaryFrom'] as num?)?.toInt(),
      skillIds: rawSkills.map((e) => e as String).toList(),
      description: json['description'] as String? ?? '',
      url: json['url'] as String?,
    );
  }

  /// Из строки таблицы vacancies Supabase вместе с вложенными vacancy_skills.
  factory Vacancy.fromRow(Map<String, dynamic> row) {
    final links = row['vacancy_skills'] as List<dynamic>? ?? <dynamic>[];
    return Vacancy(
      id: row['id'] as String,
      title: row['title'] as String,
      company: row['company'] as String,
      direction: row['direction'] as String,
      level: row['level'] as String,
      city: row['city'] as String? ?? '',
      format: row['format'] as String,
      salaryFrom: (row['salary_from'] as num?)?.toInt(),
      skillIds: links.map((e) => (e as Map<String, dynamic>)['skill_id'] as String).toList(),
      description: row['description'] as String? ?? '',
      url: row['url'] as String?,
      source: row['source'] as String? ?? 'demo',
    );
  }
}

/// Профиль пользователя.
class UserProfile {
  /// Ключ из [kDirections].
  /// Выбранные направления одной строкой через запятую («backend,qa») или 'all' — любое.
  /// Так хранится в базе без изменения таблицы.
  final String direction;

  /// Выбранные направления. Пустое множество означает «любое».
  Set<String> get directions {
    if (direction == 'all' || direction.trim().isEmpty) {
      return <String>{};
    }
    return direction.split(',').where((e) => kDirections.containsKey(e) && e != 'all').toSet();
  }

  /// Пустая строка означает «любой город».
  final String city;

  /// Ключ из [kFormats].
  final String format;

  /// Желаемая зарплата (от). null — не задана.
  final int? desiredSalary;

  /// Порог соответствия, 50..100.
  final int threshold;

  /// Идентификаторы реально освоенных навыков.
  final Set<String> skills;

  const UserProfile({
    required this.direction,
    required this.city,
    required this.format,
    required this.desiredSalary,
    required this.threshold,
    required this.skills,
  });

  factory UserProfile.empty() => const UserProfile(
        direction: 'backend',
        city: '',
        format: 'any',
        desiredSalary: null,
        threshold: kDefaultThreshold,
        skills: <String>{},
      );

  UserProfile copyWith({
    String? direction,
    String? city,
    String? format,
    int? desiredSalary,
    bool clearSalary = false,
    int? threshold,
    Set<String>? skills,
  }) {
    return UserProfile(
      direction: direction ?? this.direction,
      city: city ?? this.city,
      format: format ?? this.format,
      desiredSalary: clearSalary ? null : (desiredSalary ?? this.desiredSalary),
      threshold: threshold ?? this.threshold,
      skills: skills ?? this.skills,
    );
  }

  Map<String, dynamic> toJson() => {
        'direction': direction,
        'city': city,
        'format': format,
        'desiredSalary': desiredSalary,
        'threshold': threshold,
        'skills': skills.toList(),
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawSkills = json['skills'] as List<dynamic>? ?? <dynamic>[];
    final th = (json['threshold'] as num?)?.toInt() ?? kDefaultThreshold;
    return UserProfile(
      direction: json['direction'] as String? ?? 'backend',
      city: json['city'] as String? ?? '',
      format: json['format'] as String? ?? 'any',
      desiredSalary: (json['desiredSalary'] as num?)?.toInt(),
      threshold: th.clamp(50, 100),
      skills: rawSkills.map((e) => e as String).toSet(),
    );
  }
}

/// Направления -> строка для хранения: пусто означает 'all'.
String encodeDirections(Set<String> set) {
  if (set.isEmpty) {
    return 'all';
  }
  final list = set.toList()..sort();
  return list.join(',');
}

/// Направления -> текст для экрана.
String describeDirections(Set<String> set) {
  if (set.isEmpty) {
    return 'Любое направление';
  }
  final names = [
    for (final e in kDirections.entries)
      if (set.contains(e.key)) e.value,
  ];
  return names.join(', ');
}
