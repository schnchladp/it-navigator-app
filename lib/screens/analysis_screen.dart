import 'package:flutter/material.dart';

import '../services/analysis.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/widgets.dart';
import 'results_screen.dart';
import 'skill_picker_screen.dart';

/// Анализ навыков: вкладка «Навыки» (кольцо совпадения, совет) и вкладка «Рекомендации» (примерка).
class AnalysisScreen extends StatefulWidget {
  final AppState state;

  const AnalysisScreen({super.key, required this.state});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  int _tab = 0;

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        if (state.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
          children: [
            const Center(
              child: Text(
                'Анализ навыков',
                style: TextStyle(fontSize: 18.5, fontWeight: FontWeight.w700, color: AppColors.ink),
              ),
            ),
            const SizedBox(height: 16),
            _switcher(),
            const SizedBox(height: 18),
            if (_tab == 0) ..._skillsTab() else ..._recommendationsTab(),
          ],
        );
      },
    );
  }

  Widget _switcher() {
    Widget item(int index, String label) {
      final on = _tab == index;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _tab = index),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: on ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: on ? Colors.white : AppColors.text,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(children: [item(0, 'Навыки'), item(1, 'Рекомендации')]),
    );
  }


  List<Widget> _skillsTab() {
    final owned = state.profile.skills;
    final candidates = state.candidates;

    var avg = 0.0;
    if (candidates.isNotEmpty) {
      var sum = 0.0;
      for (final v in candidates) {
        sum += state.analyzer.match(owned, v).percent;
      }
      avg = sum / candidates.length;
    }
    final closed = avg.round();
    final all = state.analyzer.recommend(owned, candidates, limit: 200);
    final Recommendation? best = all.isEmpty ? null : all.first;
    Recommendation? topDemand;
    for (final r in all) {
      if (topDemand == null || r.demand > topDemand.demand) {
        topDemand = r;
      }
    }

    return [
      Row(
        children: [
          Expanded(
            child: Text(
              'Навыков в профиле: ${owned.length}',
              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: AppColors.ink),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SkillPickerScreen(state: state, editing: true),
              ),
            ),
            child: const Text('Изменить'),
          ),
        ],
      ),
      const SizedBox(height: 6),
      if (owned.isEmpty)
        const EmptyState(
          icon: Icons.code,
          title: 'Здесь появится ваш разбор',
          text: 'Нажмите «Изменить» и отметьте технологии, которыми вы уже владеете.',
        )
      else ...[
        AppCard(
          child: Column(
            children: [
              RingChart(
                value: avg / 100,
                size: 150,
                color: AppColors.primary,
                gradient: const [Color(0xFF0E8F86), Color(0xFF7FE0B0)],
                center: Text(
                  '$closed%',
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Совпадение с вакансиями',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.ink),
              ),
              const SizedBox(height: 3),
              Text(
                'в среднем по ${candidates.length} вакансиям направления',
                style: const TextStyle(fontSize: 13.5, color: AppColors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            children: [
              _fact(
                'Подходят вам сейчас',
                '${state.analyzer.countSuitable(owned, candidates)} из ${candidates.length} вакансий',
              ),
              if (topDemand != null) ...[
                const Divider(height: 22, color: AppColors.border),
                _fact(
                  'Чаще всего требуют, а у вас этого нет',
                  '${topDemand.skill.name}: в ${topDemand.demand} вакансиях',
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (best != null && best.delta > 0)
          AdviceCard(
            text: 'Попробуйте освоить ${best.skill.name}: тогда вам будет подходить '
                '${best.after} вакансий вместо ${best.before}.',
            note: 'Это не обязательно самый частый навык. Мы мысленно добавляем вам каждый недостающий навык '
                'по очереди и выбираем тот, после которого больше всего вакансий становятся подходящими.',
            actionLabel: 'Показать на графике',
            onAction: () => _openGraph(best.skill.id),
          )
        else
          const AdviceCard(
            text: 'Ни один отдельный навык сейчас не добавляет вакансий. '
                'Посмотрите список на вкладке «Рекомендации».',
          ),
      ],
    ];
  }

  void _openGraph(String skillId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultsScreen(state: state, initialPickId: skillId),
      ),
    );
  }

  Widget _fact(String label, String value) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14.5, color: AppColors.muted),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17.5, fontWeight: FontWeight.w700, color: AppColors.ink),
          ),
        ],
      ),
    );
  }


  List<Widget> _recommendationsTab() {
    final recs = state.analyzer.recommend(state.profile.skills, state.candidates, limit: 10);
    return [
      const Text(
        'Что освоить в первую очередь',
        style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w700, color: AppColors.ink),
      ),
      const SizedBox(height: 4),
      const Text(
        'Число справа показывает, на сколько вакансий станет больше. Нажмите на навык, чтобы увидеть это на графике.',
        style: TextStyle(fontSize: 13.5, height: 1.45, color: AppColors.muted),
      ),
      const SizedBox(height: 14),
      if (recs.isEmpty)
        const EmptyState(
          icon: Icons.check_circle_outline,
          title: 'Рекомендаций нет',
          text: 'Все навыки из вакансий этого направления у вас уже есть.',
        )
      else
        for (final rec in recs)
          RecommendationTile(rec: rec, onTap: () => _openGraph(rec.skill.id)),
    ];
  }
}
