import 'package:flutter/material.dart';

import '../models/models.dart';
import '../screens/vacancy_screen.dart';
import '../services/analysis.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'widgets.dart';

/// Карточка вакансии: компания, название, зарплата и город, теги, сердечко и процент совпадения.
class VacancyCard extends StatelessWidget {
  final AppState state;
  final MatchResult result;

  const VacancyCard({super.key, required this.state, required this.result});

  @override
  Widget build(BuildContext context) {
    final v = result.vacancy;
    final fav = state.isFavorite(v.id);
    final meta = <String>[
      if (v.salaryFrom != null) 'от ${money(v.salaryFrom!)} ₽',
      if (v.city.isNotEmpty) v.city,
    ].join(' · ');
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => VacancyScreen(state: state, vacancy: v),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      v.company,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.muted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      v.title,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16.5, color: AppColors.ink),
                    ),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(meta, style: const TextStyle(fontSize: 13.5, color: AppColors.muted)),
                    ],
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => state.toggleFavorite(v.id),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    fav ? Icons.favorite : Icons.favorite_border,
                    size: 23,
                    color: fav ? const Color(0xFFE0457B) : AppColors.greyBar,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    SmallTag(kLevels[v.level] ?? v.level, accent: true),
                    SmallTag(kFormats[v.format] ?? v.format),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PercentPill(result: result),
            ],
          ),
        ],
      ),
    );
  }
}
