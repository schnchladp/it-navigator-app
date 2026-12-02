import 'package:flutter/material.dart';

import '../services/analysis.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/vacancy_card.dart';
import '../widgets/widgets.dart';

/// Список вакансий: вкладки «Все / Стажировки / Junior» с количеством и поиск.
class VacanciesScreen extends StatefulWidget {
  final AppState state;

  const VacanciesScreen({super.key, required this.state});

  @override
  State<VacanciesScreen> createState() => _VacanciesScreenState();
}

class _VacanciesScreenState extends State<VacanciesScreen> {
  /// 0 — все, 1 — стажировки, 2 — junior.
  int _tab = 0;
  String _query = '';

  bool _inTab(MatchResult r, int tab) {
    switch (tab) {
      case 1:
        return r.vacancy.level == 'intern';
      case 2:
        return r.vacancy.level == 'junior';
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      state: widget.state,
      navIndex: 0,
      appBar: pageBar('Вакансии'),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.state,
          builder: (context, _) {
            final state = widget.state;
            if (state.loading) {
              return const Center(child: CircularProgressIndicator());
            }
            final ranked = state.analyzer.rank(state.effective, state.candidates);
            final counts = <int>[
              for (var t = 0; t < 3; t++) ranked.where((r) => _inTab(r, t)).length,
            ];
            final query = _query.trim().toLowerCase();
            final shown = ranked.where((r) {
              if (!_inTab(r, _tab)) {
                return false;
              }
              if (query.isEmpty) {
                return true;
              }
              return r.vacancy.title.toLowerCase().contains(query) ||
                  r.vacancy.company.toLowerCase().contains(query);
            }).toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
              children: [
                CountTabs(
                  labels: const ['Все', 'Стажировки', 'Junior'],
                  counts: counts,
                  selected: _tab,
                  onSelected: (i) => setState(() => _tab = i),
                ),
                const SizedBox(height: 12),
                TextField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: 'Поиск по названию или компании',
                    filled: true,
                    fillColor: Colors.white,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                  onChanged: (t) => setState(() => _query = t),
                ),
                const SizedBox(height: 14),
                if (shown.isEmpty)
                  EmptyState(
                    icon: query.isNotEmpty ? Icons.search_off : Icons.work_outline,
                    title: query.isNotEmpty ? 'Ничего не найдено' : 'Вакансий по этим условиям нет',
                    text: query.isNotEmpty
                        ? 'Попробуйте изменить запрос или очистить поиск.'
                        : 'Смените направление, город или формат работы в настройках.',
                  ),
                for (final r in shown) VacancyCard(state: state, result: r),
              ],
            );
          },
        ),
      ),
    );
  }
}
