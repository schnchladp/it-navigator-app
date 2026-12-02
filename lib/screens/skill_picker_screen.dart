import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/widgets.dart';
import 'results_screen.dart';

/// Выбор навыков: поиск, популярные навыки, список выбранных.
class SkillPickerScreen extends StatefulWidget {
  final AppState state;

  /// true — открыто для правки (кнопка «Готово» возвращает назад),
  /// false — часть подбора (кнопка «Продолжить» ведёт к результатам).
  final bool editing;

  const SkillPickerScreen({super.key, required this.state, this.editing = false});

  @override
  State<SkillPickerScreen> createState() => _SkillPickerScreenState();
}

class _SkillPickerScreenState extends State<SkillPickerScreen> {
  String _query = '';
  bool _showAll = false;

  static const int _popularCount = 15;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return AppScaffold(
      state: state,
      navIndex: 0,
      appBar: pageBar('Выберите навыки'),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            final owned = state.profile.skills;
            final demand = <String, int>{};
            for (final v in state.candidates) {
              for (final id in v.skillIds) {
                demand[id] = (demand[id] ?? 0) + 1;
              }
            }
            final all = state.relevantSkills.toList()
              ..sort((a, b) {
                final byDemand = (demand[b.id] ?? 0).compareTo(demand[a.id] ?? 0);
                return byDemand != 0 ? byDemand : a.name.compareTo(b.name);
              });
            final q = _query.trim().toLowerCase();
            final List<Skill> shown;
            if (q.isEmpty) {
              shown = _showAll ? all : all.take(_popularCount).toList();
            } else {
              shown = all.where((s) => s.name.toLowerCase().contains(q)).toList();
            }
            // Выбранные навыки, которых нет среди популярных (например, найденные через поиск).
            // Остальные видны галочками в списке выше, поэтому их не дублируем.
            final popularIds = (_showAll ? all : all.take(_popularCount)).map((s) => s.id).toSet();
            final extraSkills = <Skill>[
              for (final id in owned)
                if (!popularIds.contains(id) && state.skillById(id) != null) state.skillById(id)!,
            ]..sort((a, b) => a.name.compareTo(b.name));

            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
                    children: [
                      TextField(
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search),
                          hintText: 'Поиск навыков…',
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
                      SectionHeader(
                        q.isEmpty ? (_showAll ? 'Все навыки' : 'Популярные навыки') : 'Результаты поиска',
                        trailing: owned.isEmpty ? null : 'выбрано ${owned.length}',
                      ),
                      if (shown.isEmpty)
                        const Text(
                          'Такого навыка нет в вакансиях выбранного направления.',
                          style: TextStyle(fontSize: 14.5, color: AppColors.muted),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final s in shown)
                              ChipButton(
                                label: s.name,
                                selected: owned.contains(s.id),
                                onTap: () => state.toggleSkill(s.id),
                              ),
                          ],
                        ),
                      if (q.isEmpty && all.length > _popularCount)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: () => setState(() => _showAll = !_showAll),
                            child: Text(
                              _showAll ? 'Свернуть' : 'Показать все навыки (${all.length})',
                              style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
                            ),
                          ),
                        ),
                      if (extraSkills.isNotEmpty) ...[
                        const SectionHeader('Ещё выбрано'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final s in extraSkills)
                              RemovableChip(label: s.name, onRemove: () => state.toggleSkill(s.id)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 4, 22, 16),
                  child: PrimaryButton(
                    label: widget.editing ? 'Готово' : 'Продолжить',
                    arrow: !widget.editing,
                    onPressed: () {
                      if (widget.editing) {
                        Navigator.of(context).pop();
                      } else {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => ResultsScreen(state: state)),
                        );
                      }
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
