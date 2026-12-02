import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/vacancy_card.dart';
import '../widgets/widgets.dart';
import 'vacancies_screen.dart';

/// Избранные вакансии.
class FavoritesScreen extends StatelessWidget {
  final AppState state;

  const FavoritesScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        if (state.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        final saved = state.vacancies.where((v) => state.isFavorite(v.id)).toList();
        final results = [for (final v in saved) state.analyzer.match(state.effective, v)];
        return ListView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Избранные вакансии',
                  style: TextStyle(fontSize: 18.5, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
                if (saved.isNotEmpty) Pill('${saved.length}', background: AppColors.primarySoft, foreground: AppColors.primary),
              ],
            ),
            const SizedBox(height: 16),
            if (results.isEmpty) ...[
              const EmptyState(
                icon: Icons.bookmark_border,
                title: 'Пока здесь пусто',
                text: 'Нажмите на сердечко у понравившейся вакансии, и она появится здесь. Так её легко найти позже.',
              ),
              PrimaryButton(
                label: 'Перейти к поиску',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => VacanciesScreen(state: state)),
                ),
              ),
            ] else
              for (final r in results) VacancyCard(state: state, result: r),
          ],
        );
      },
    );
  }
}
