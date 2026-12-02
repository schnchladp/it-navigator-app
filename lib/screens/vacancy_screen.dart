import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/widgets.dart';

/// Подробности вакансии и анализ соответствия навыков.
class VacancyScreen extends StatelessWidget {
  final AppState state;
  final Vacancy vacancy;

  const VacancyScreen({super.key, required this.state, required this.vacancy});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final r = state.analyzer.match(state.effective, vacancy);
        final v = vacancy;
        return AppScaffold(
          state: state,
          navIndex: 0,
          appBar: AppBar(
            centerTitle: true,
            title: const Text('Вакансия'),
            actions: [
              IconButton(
                tooltip: state.isFavorite(vacancy.id) ? 'Убрать из избранного' : 'В избранное',
                icon: Icon(
                  state.isFavorite(vacancy.id) ? Icons.favorite : Icons.favorite_border,
                  color: state.isFavorite(vacancy.id) ? const Color(0xFFE0457B) : AppColors.ink,
                ),
                onPressed: () => state.toggleFavorite(vacancy.id),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            v.title,
                            style: const TextStyle(
                              fontSize: 21.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        PercentPill(result: r),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${kLevels[v.level] ?? v.level} · ${vacancyInfoLine(v)}',
                      style: const TextStyle(fontSize: 13.5, color: AppColors.muted),
                    ),
                    const SizedBox(height: 14),
                    ProgressBar(
                      value: r.percent / 100,
                      color: r.isSuitable ? AppColors.mint : AppColors.greyBar,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      r.isSuitable
                          ? 'Вакансия подходит (порог ${r.threshold}%)'
                          : 'Пока не хватает навыков (порог ${r.threshold}%)',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Процент считается по весам навыков: ${r.matchedWeight} из ${r.totalWeight}.',
                      style: const TextStyle(fontSize: 13.5, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              const SectionHeader('Совпадающие навыки'),
              if (r.matched.isEmpty)
                const Text('Пока нет совпадений.', style: TextStyle(color: AppColors.muted))
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final s in r.matched) SkillTag(name: s.name, have: true),
                  ],
                ),
              const SectionHeader('Не хватает'),
              if (r.missing.isEmpty)
                const Text('Все требуемые навыки есть.', style: TextStyle(color: AppColors.muted))
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final s in r.missing)
                      SkillTag(name: s.name, have: false),
                  ],
                ),
              if (v.description.isNotEmpty) ...[
                const SectionHeader('Описание'),
                AppCard(
                  child: Text(
                    v.description,
                    style: const TextStyle(fontSize: 14.5, height: 1.5, color: AppColors.text),
                  ),
                ),
              ],
              const SectionHeader('Исходное предложение'),
              AppCard(child: _link(context, v)),
            ],
          ),
        );
      },
    );
  }

  Widget _link(BuildContext context, Vacancy v) {
    final url = v.url;
    if (url == null) {
      return const Text(
        'Это демо-вакансия, ссылки на исходное предложение нет.',
        style: TextStyle(fontSize: 14.5, color: AppColors.muted),
      );
    }
    return Row(
      children: [
        Expanded(child: SelectableText(url, style: const TextStyle(fontSize: 14.5))),
        IconButton(
          tooltip: 'Скопировать ссылку',
          icon: const Icon(Icons.copy),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: url));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Ссылка скопирована')),
              );
            }
          },
        ),
      ],
    );
  }
}
