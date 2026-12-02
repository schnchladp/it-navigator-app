import 'package:flutter/material.dart';

import '../services/analysis.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/vacancy_card.dart';
import '../widgets/widgets.dart';
import 'skill_picker_screen.dart';
import 'vacancies_screen.dart';

/// Результаты подбора: прирост вакансий от нового навыка, столбцы «сейчас / после», подходящие вакансии.
class ResultsScreen extends StatefulWidget {
  final AppState state;

  /// Навык, для которого нужно показать график. null — самый полезный.
  final String? initialPickId;

  const ResultsScreen({super.key, required this.state, this.initialPickId});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  /// Навык, для которого показан график.
  String? _pickId;

  @override
  void initState() {
    super.initState();
    _pickId = widget.initialPickId;
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return AppScaffold(
      state: state,
      navIndex: 0,
      appBar: pageBar('Результаты подбора'),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            final candidates = state.candidates;
            final owned = state.profile.skills;
            final before = state.analyzer.countSuitable(owned, candidates);
            final recs = state.analyzer.recommend(owned, candidates, limit: 200);

            Recommendation? found;
            for (final r in recs) {
              if (r.skill.id == _pickId) {
                found = r;
              }
            }
            final Recommendation? picked = found ?? (recs.isEmpty ? null : recs.first);

            final chipRecs = <Recommendation>[...recs.take(6)];
            if (picked != null && !chipRecs.any((r) => r.skill.id == picked.skill.id)) {
              chipRecs.add(picked);
            }

            final ownedSkills = [
              for (final id in owned)
                if (state.skillById(id) != null) state.skillById(id)!,
            ]..sort((a, b) => a.name.compareTo(b.name));

            final suitable = state.analyzer
                .rank(owned, candidates)
                .where((r) => r.isSuitable)
                .toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 24),
              children: [
                _gainCard(before, picked),
                const SizedBox(height: 16),
                _sentence(candidates.length, before, picked),
                const SizedBox(height: 16),
                if (picked != null) _bars(before, picked),
                if (recs.length > 1) ...[
                  const SectionHeader('Примерить другой навык', trailing: 'число — прирост вакансий'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final r in chipRecs)
                        ChipButton(
                          label: r.skill.name,
                          badge: '+${r.delta}',
                          selected: picked != null && r.skill.id == picked.skill.id,
                          onTap: () => setState(() => _pickId = r.skill.id),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                if (picked != null) ...[
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primaryBorder),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      state.addSkill(picked.skill.id);
                      setState(() => _pickId = null);
                    },
                    child: Text('Я уже освоил ${picked.skill.name}'),
                  ),
                ],
                SectionHeader('Ваши навыки', trailing: ownedSkills.isEmpty ? null : '${ownedSkills.length}'),
                if (ownedSkills.isEmpty)
                  const Text(
                    'Навыки не выбраны.',
                    style: TextStyle(fontSize: 14.5, color: AppColors.muted),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in ownedSkills)
                        SmallTag(s.name, accent: true),
                    ],
                  ),
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SkillPickerScreen(state: state, editing: true),
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Изменить навыки'),
                ),
                const SectionHeader('Подходящие вакансии'),
                if (suitable.isEmpty)
                  const EmptyState(
                    icon: Icons.work_outline,
                    title: 'Пока ничего не подошло',
                    text: 'Это нормально. Отметьте ещё несколько навыков или чуть снизьте порог соответствия в настройках.',
                  )
                else
                  for (final r in suitable.take(5)) VacancyCard(state: state, result: r),
                const SizedBox(height: 6),
                PrimaryButton(
                  label: 'Все вакансии (${candidates.length})',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => VacanciesScreen(state: state)),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _gainCard(int before, Recommendation? picked) {
    final String big;
    final String caption;
    if (picked == null) {
      big = '—';
      caption = 'все нужные навыки у вас уже есть';
    } else if (before == 0) {
      big = '+${picked.delta}';
      caption = 'подходящих вакансий появится, если освоить ${picked.skill.name}';
    } else {
      final pct = (picked.delta * 100 / before).round();
      big = '+$pct%';
      caption = 'вакансий станет больше, если освоить ${picked.skill.name}';
    }
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: AppColors.primaryBorder),
      ),
      child: Row(
        children: [
          const GrowthIcon(size: 68),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  big,
                  style: const TextStyle(
                    fontSize: 36,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(caption, style: const TextStyle(fontSize: 13.5, height: 1.4, color: AppColors.text)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sentence(int total, int before, Recommendation? picked) {
    final String text;
    if (picked == null) {
      text = 'Сейчас вам подходит $before из $total вакансий.';
    } else {
      text = 'Сейчас вам подходит $before из $total вакансий. '
          'Если освоить ${picked.skill.name}, их станет ${picked.after}.';
    }
    return Text(
      text,
      style: const TextStyle(fontSize: 17.5, height: 1.45, fontWeight: FontWeight.w700, color: AppColors.ink),
    );
  }

  Widget _bars(int before, Recommendation picked) {
    final maxValue = picked.after > before ? picked.after : before;
    const maxHeight = 130.0;
    double h(int v) => maxValue == 0 ? 6 : 6 + (maxHeight - 6) * v / maxValue;

    Widget bar(int value, String label, Color color) {
      return Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              '$value',
              style: const TextStyle(fontSize: 19.5, fontWeight: FontWeight.w700, color: AppColors.ink),
            ),
            const SizedBox(height: 6),
            Container(
              height: h(value),
              margin: const EdgeInsets.symmetric(horizontal: 26),
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
              ),
            ),
            Container(height: 1.5, color: AppColors.border),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontSize: 13.5, color: AppColors.muted)),
          ],
        ),
      );
    }

    return AppCard(
      flat: true,
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 14),
      child: SizedBox(
        height: maxHeight + 70,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            bar(before, 'Без ${picked.skill.name}', const Color(0xFFCFCAF8)),
            bar(picked.after, 'С ${picked.skill.name}', const Color(0xFF7D70EA)),
          ],
        ),
      ),
    );
  }
}
