import 'package:flutter/material.dart';

import '../config.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/widgets.dart';
import '../widgets/cat_backdrop.dart';
import 'results_screen.dart';
import 'settings_screen.dart';
import 'skill_picker_screen.dart';

/// Главная: выбор направления и кнопка «Начать подбор».
class HomeScreen extends StatelessWidget {
  final AppState state;

  const HomeScreen({super.key, required this.state});

  static const Map<String, String> _short = {
    'backend': 'Backend',
    'frontend': 'Frontend',
    'analytics': 'Аналитика',
    'qa': 'Тестирование',
    'ml': 'ML',
  };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        if (state.loading) {
          return const Center(child: CircularProgressIndicator());
        }

        final candidates = state.candidates;
        final total = candidates.length;
        final before = state.analyzer.countSuitable(state.profile.skills, candidates);
        final hasSkills = state.profile.skills.isNotEmpty;

        return LayoutBuilder(
          builder: (context, viewport) {
            final compact = viewport.maxWidth < 380;
            final horizontal = compact ? 16.0 : 22.0;
            final titleSize = compact ? 30.0 : 34.0;
            final cardPad = compact ? 16.0 : 20.0;
            final contentW = (viewport.maxWidth - 2 * horizontal).clamp(260.0, 520.0);
            final catSize = contentW * 0.62;
            final catLeft = contentW * 0.28;

            return ListView(
              padding: EdgeInsets.fromLTRB(horizontal, 10, horizontal, 24),
              children: [
                SizedBox(
                  height: compact ? 218 : 238,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: catLeft,
                        top: -4,
                        child: CatBackdrop(size: catSize),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: IconButton(
                          tooltip: 'Настройки',
                          iconSize: 28,
                          icon: const Icon(Icons.settings_outlined, color: AppColors.ink),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => SettingsScreen(state: state)),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              kAppName,
                              style: TextStyle(
                                fontSize: titleSize,
                                height: 1.08,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Выберите направление и отметьте, что вы уже умеете. Мы покажем подходящие вакансии и подскажем, что стоит освоить дальше.',
                              style: TextStyle(
                                fontSize: compact ? 14.5 : 15.5,
                                height: 1.45,
                                color: AppColors.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: EdgeInsets.fromLTRB(cardPad, 20, cardPad, 20),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.94),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppColors.border.withOpacity(0.65)),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.045),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Какое направление вас интересует?',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: compact ? 19 : 21,
                          height: 1.22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'можно выбрать несколько',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: compact ? 13 : 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(children: [
                        Expanded(child: _directionTile('backend', compact: compact)),
                        const SizedBox(width: 10),
                        Expanded(child: _directionTile('frontend', compact: compact)),
                      ]),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(child: _directionTile('analytics', compact: compact)),
                        const SizedBox(width: 10),
                        Expanded(child: _directionTile('qa', compact: compact)),
                      ]),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(child: _directionTile('ml', compact: compact)),
                        const SizedBox(width: 10),
                        Expanded(child: _clearTile(compact: compact)),
                      ]),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: PrimaryButton(
                          label: 'Начать подбор',
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => SkillPickerScreen(state: state)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasSkills) ...[
                  const SizedBox(height: 16),
                  AppCard(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => ResultsScreen(state: state)),
                    ),
                    child: Row(
                      children: [
                        RingChart(
                          value: total == 0 ? 0 : before / total,
                          size: 52,
                          color: AppColors.primary,
                          gradient: const [Color(0xFF0E8F86), Color(0xFF7FE0B0)],
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Ваш результат', style: TextStyle(fontSize: 13.5, color: AppColors.muted)),
                              Text(
                                '$before из $total вакансий подходят',
                                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.ink),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: AppColors.muted),
                      ],
                    ),
                  ),
                ],
                const Padding(
                  padding: EdgeInsets.fromLTRB(6, 18, 6, 0),
                  child: Text(
                    'Оценка по навыкам не гарантирует трудоустройства: работодатель смотрит и на другие условия.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, height: 1.5, color: AppColors.muted),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _tile({
    required Widget icon,
    required String label,
    required bool selected,
    required VoidCallback? onTap,
    bool muted = false,
    bool compact = false,
  }) {
    final fg = muted ? AppColors.muted : (selected ? AppColors.primary : AppColors.ink);
    return Material(
      color: selected ? AppColors.primarySoft : Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          constraints: BoxConstraints(minHeight: compact ? 52 : 56),
          padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 14, vertical: compact ? 9 : 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.6 : 1.1,
            ),
          ),
          child: Row(
            children: [
              IconTheme(
                data: IconThemeData(size: compact ? 24 : 27, color: fg),
                child: icon,
              ),
              SizedBox(width: compact ? 8 : 10),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: compact ? 15.5 : 17,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _directionTile(String key, {bool compact = false}) {
    return _tile(
      icon: directionIcon(key),
      label: _short[key]!,
      selected: state.profile.directions.contains(key),
      onTap: () => state.toggleDirection(key),
      compact: compact,
    );
  }

  Widget _clearTile({bool compact = false}) {
    final any = state.profile.directions.isNotEmpty;
    return Opacity(
      opacity: any ? 1 : 0.48,
      child: _tile(
        icon: const Icon(Icons.close, color: AppColors.muted),
        label: 'Очистить выбор',
        selected: false,
        muted: true,
        compact: compact,
        onTap: any ? () => state.setDirections(<String>{}) : null,
      ),
    );
  }
}
