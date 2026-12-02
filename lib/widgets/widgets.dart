import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../config.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../services/analysis.dart';
import '../theme.dart';
import 'image_data.dart';

/// Белая карточка со скруглением.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final VoidCallback? onTap;

  /// Без тени: плоская карточка.
  final bool flat;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin = EdgeInsets.zero,
    this.onTap,
    this.flat = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(22);
    final content = Padding(padding: padding, child: child);
    return Padding(
      padding: margin,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: radius,
          border: Border.all(color: AppColors.border),
          boxShadow: flat
              ? null
              : const [
                  BoxShadow(color: Color(0x105B4FD6), blurRadius: 18, offset: Offset(0, 6)),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: onTap == null ? content : InkWell(onTap: onTap, child: content),
        ),
      ),
    );
  }
}

/// Овальная плашка (процент, прирост, метка).
class Pill extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;

  const Pill(
    this.text, {
    super.key,
    this.background = AppColors.greenSoft,
    this.foreground = AppColors.green,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        text,
        style: TextStyle(color: foreground, fontWeight: FontWeight.w700, fontSize: 13.5),
      ),
    );
  }
}

/// Плашка процента соответствия: зелёная, если вакансия подходит.
class PercentPill extends StatelessWidget {
  final MatchResult result;

  const PercentPill({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    return Pill(
      '${result.percentRounded}%',
      background: result.isSuitable ? AppColors.greenSoft : AppColors.greySoft,
      foreground: result.isSuitable ? AppColors.green : AppColors.muted,
    );
  }
}

/// Тег навыка: зелёный с галочкой, если навык есть, серый с плюсом, если нет.
class SkillTag extends StatelessWidget {
  final String name;
  final bool have;
  final VoidCallback? onTap;

  const SkillTag({super.key, required this.name, required this.have, this.onTap});

  @override
  Widget build(BuildContext context) {
    final tag = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: have ? const Color(0xFFEDF8F3) : AppColors.greySoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '${have ? '✓' : '+'} $name',
        style: TextStyle(
          color: have ? AppColors.green : const Color(0xFF697386),
          fontSize: 12.5,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
    if (onTap == null) {
      return tag;
    }
    return GestureDetector(onTap: onTap, child: tag);
  }
}

/// Горизонтальная полоса прогресса, value от 0 до 1.
class ProgressBar extends StatelessWidget {
  final double value;
  final Color color;

  const ProgressBar({super.key, required this.value, this.color = AppColors.mint});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(40),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: 10,
        backgroundColor: AppColors.track,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }
}

/// Кнопка-чип. Тёмный вариант используется на тёмной карточке.
class ChipButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool dark;
  final String? badge;

  const ChipButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.dark = false,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color border;
    Color fg;
    Color badgeColor;
    if (dark) {
      bg = selected ? AppColors.mint : const Color(0x24FFFFFF);
      border = selected ? AppColors.mint : const Color(0x26FFFFFF);
      fg = selected ? AppColors.ink : Colors.white;
      badgeColor = selected ? AppColors.ink : const Color(0xFFA6EBD6);
    } else {
      bg = selected ? AppColors.primary : const Color(0xFFEAE8FB);
      border = selected ? AppColors.primary : const Color(0xFFEAE8FB);
      fg = selected ? Colors.white : AppColors.ink;
      badgeColor = selected ? const Color(0xFFD9D5FF) : AppColors.primary;
    }
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              dark ? '${selected ? '✓' : '+'} $label' : (selected ? '✓ $label' : label),
              style: TextStyle(color: fg, fontSize: 14.5, fontWeight: FontWeight.w600),
            ),
            if (badge != null) ...[
              const SizedBox(width: 6),
              Text(
                badge!,
                style: TextStyle(color: badgeColor, fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Заголовок экрана и подсказка под ним.
class ScreenHeader extends StatelessWidget {
  final String title;
  final String hint;

  const ScreenHeader({super.key, required this.title, required this.hint});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 28,
            height: 1.15,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          hint,
          style: const TextStyle(fontSize: 14.5, height: 1.45, color: AppColors.muted),
        ),
        const SizedBox(height: 18),
      ],
    );
  }
}

/// Верхняя строка с логотипом и названием.
class BrandBar extends StatelessWidget {
  final String badge;

  const BrandBar({super.key, required this.badge});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 6),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF6155ED), Color(0xFF9E8FFF)],
              ),
            ),
            child: const Text(
              '↗',
              style: TextStyle(color: Colors.white, fontSize: 23.5, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            kAppName,
            style: TextStyle(fontSize: 21.5, fontWeight: FontWeight.w700, color: AppColors.ink),
          ),
          const Spacer(),
          if (badge.isNotEmpty) Pill(badge, background: AppColors.primarySoft, foreground: AppColors.primary),
        ],
      ),
    );
  }
}

/// Заголовок раздела внутри экрана.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? trailing;

  const SectionHeader(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 2, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 17.5, height: 1.25, fontWeight: FontWeight.w700, color: AppColors.ink),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 150),
              child: Text(
                trailing!,
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 12.5, height: 1.3, fontWeight: FontWeight.w600, color: AppColors.primary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Строка «компания · город · формат · зарплата».
String vacancyInfoLine(Vacancy v) {
  final parts = <String>[
    v.company,
    if (v.city.isNotEmpty) v.city,
    kFormats[v.format] ?? v.format,
    if (v.salaryFrom != null) 'от ${money(v.salaryFrom!)} ₽',
  ];
  return parts.join(' · ');
}

/// Число с пробелами между тысячами: 150000 -> «150 000».
String money(int value) {
  final digits = value.toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buf.write(' ');
    }
    buf.write(digits[i]);
  }
  return buf.toString();
}

/// Плитка рекомендации: навык, востребованность, прирост. Нажатие открывает график.
class RecommendationTile extends StatelessWidget {
  final Recommendation rec;
  final VoidCallback onTap;

  const RecommendationTile({super.key, required this.rec, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rec.skill.name,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Нужен в ${rec.demand} из ${rec.totalVacancies} вакансий',
                      style: const TextStyle(fontSize: 13.5, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              Text(
                '+${rec.delta}',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: rec.delta > 0 ? AppColors.green : AppColors.muted,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            rec.explanation,
            style: const TextStyle(fontSize: 13.5, height: 1.45, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

/// Заметное сообщение: ошибка (красное) или подсказка (фиолетовое), с иконкой.
class NoticeBox extends StatelessWidget {
  final String text;
  final bool isError;

  const NoticeBox({super.key, required this.text, this.isError = true});

  /// Сообщение обычным текстом, без рамки и фона: ошибка красная, подсказка приглушённая.
  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 14,
        height: 1.4,
        color: isError ? const Color(0xFFD64545) : AppColors.muted,
      ),
    );
  }
}


/// Кольцевая диаграмма: value от 0 до 1, в центре произвольный виджет.
class RingChart extends StatelessWidget {
  final double value;
  final double size;
  final Color color;
  final Color trackColor;
  final Widget? center;

  /// Если задан, дуга красится градиентом из этих цветов вместо одного цвета.
  final List<Color>? gradient;

  const RingChart({
    super.key,
    required this.value,
    this.size = 96,
    this.color = AppColors.mint,
    this.trackColor = AppColors.track,
    this.center,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(value.clamp(0.0, 1.0), color, trackColor, gradient),
        child: Center(child: center),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final Color color;
  final Color trackColor;
  final List<Color>? gradient;

  _RingPainter(this.value, this.color, this.trackColor, this.gradient);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.11;
    final rect = Offset(stroke / 2, stroke / 2) & Size(size.width - stroke, size.height - stroke);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = trackColor;
    canvas.drawArc(rect, 0, math.pi * 2, false, track);
    if (value > 0) {
      final arc = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = color;
      final colors = gradient;
      if (colors != null && colors.length > 1) {
        // Градиент по всему кругу: после конца дуги цвет возвращается к начальному,
        // поэтому скруглённый начальный край не окрашивается в конечный цвет.
        final end = value.clamp(0.02, 0.98);
        arc.shader = SweepGradient(
          startAngle: 0,
          endAngle: math.pi * 2,
          colors: [colors.first, colors.last, colors.first],
          stops: [0.0, end, 1.0],
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(rect);
      }
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, arc);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value ||
      old.color != color ||
      old.trackColor != trackColor ||
      old.gradient != gradient;
}

/// Аватар компании: первая буква названия на мягком цветном фоне.
class CompanyAvatar extends StatelessWidget {
  final String name;
  final double size;

  const CompanyAvatar({super.key, required this.name, this.size = 44});

  static const List<List<Color>> _palette = [
    [Color(0xFFEDEBFF), Color(0xFF5B4FE0)],
    [Color(0xFFE3F7F0), Color(0xFF12906F)],
    [Color(0xFFFFF0E1), Color(0xFFC46A12)],
    [Color(0xFFE4F1FF), Color(0xFF2D74C4)],
    [Color(0xFFFFE9EF), Color(0xFFC23B62)],
    [Color(0xFFF1F2F6), Color(0xFF59627A)],
  ];

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final letter = trimmed.isEmpty ? '?' : String.fromCharCode(trimmed.runes.first).toUpperCase();
    var sum = 0;
    for (final r in trimmed.runes) {
      sum += r;
    }
    final colors = _palette[sum % _palette.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors[0],
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Text(
        letter,
        style: TextStyle(fontSize: size * 0.42, fontWeight: FontWeight.w700, color: colors[1]),
      ),
    );
  }
}

/// Пустое состояние: что здесь будет и что сделать дальше.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 28),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
            child: Icon(icon, size: 30, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17.5, fontWeight: FontWeight.w700, color: AppColors.ink),
          ),
          const SizedBox(height: 6),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14.5, height: 1.5, color: AppColors.muted),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Вкладки с количеством: «Все (223)», «Стажировки (45)».
class CountTabs extends StatelessWidget {
  final List<String> labels;
  final List<int> counts;
  final int selected;
  final ValueChanged<int> onSelected;

  const CountTabs({
    super.key,
    required this.labels,
    required this.counts,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            GestureDetector(
              onTap: () => onSelected(i),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                decoration: BoxDecoration(
                  color: i == selected ? AppColors.primary : const Color(0xFFEAE8FB),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  '${labels[i]} (${counts[i]})',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: i == selected ? Colors.white : AppColors.text,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

/// Карточка «Совет»: одна понятная рекомендация словами.
class AdviceCard extends StatelessWidget {
  final String text;
  final String? note;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AdviceCard({super.key, required this.text, this.note, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: AppColors.primaryBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.lightbulb_outline, size: 20, color: AppColors.primary),
              SizedBox(width: 8),
              Text(
                'Совет',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16.5, color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(text, style: const TextStyle(fontSize: 15.5, height: 1.5, color: AppColors.ink)),
          if (note != null) ...[
            const SizedBox(height: 8),
            Text(note!, style: const TextStyle(fontSize: 13.5, height: 1.45, color: AppColors.muted)),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                backgroundColor: Colors.white,
                side: const BorderSide(color: AppColors.primaryBorder),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}


/// Логотип приложения: фиолетовая плитка со стрелкой.
class LogoMark extends StatelessWidget {
  final double size;

  const LogoMark({super.key, this.size = 48});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF5B4FD6), Color(0xFF8E80F5)],
        ),
      ),
      child: Icon(Icons.near_me, color: Colors.white, size: size * 0.55),
    );
  }
}

/// Главная кнопка экрана: фиолетовая, на всю ширину, со стрелкой.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool arrow;

  const PrimaryButton({super.key, required this.label, required this.onPressed, this.arrow = true});

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: enabled
              ? const [Color(0xFF5B4FD6), Color(0xFF7468EA)]
              : const [Color(0xFFC9C6E8), Color(0xFFC9C6E8)],
        ),
        boxShadow: enabled
            ? const [BoxShadow(color: Color(0x335B4FD6), blurRadius: 16, offset: Offset(0, 6))]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 17),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: Colors.white),
                ),
                if (arrow) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward, size: 20, color: Colors.white),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Маленький тег: уровень, формат.
class SmallTag extends StatelessWidget {
  final String text;
  final bool accent;

  const SmallTag(this.text, {super.key, this.accent = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: accent ? AppColors.primarySoft : AppColors.greySoft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: accent ? AppColors.primary : const Color(0xFF59627A),
        ),
      ),
    );
  }
}

/// Навык в «Ваших навыках»: название и крестик для удаления.
class RemovableChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const RemovableChip({super.key, required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onRemove,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 9, 10, 9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: AppColors.primaryBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: AppColors.ink),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.close, size: 16, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

/// Заголовок страницы по центру.
PreferredSizeWidget pageBar(String title, {List<Widget>? actions}) {
  return AppBar(
    centerTitle: true,
    title: Text(title, style: const TextStyle(fontSize: 18.5, fontWeight: FontWeight.w700)),
    actions: actions,
  );
}


/// Значок направления вакансии вместо логотипа компании.
class DirectionIcon extends StatelessWidget {
  final String direction;
  final double size;

  const DirectionIcon({super.key, required this.direction, this.size = 48});

  static const Map<String, IconData> _icons = {
    'backend': Icons.dns_outlined,
    'frontend': Icons.web,
    'qa': Icons.bug_report_outlined,
    'analytics': Icons.insights,
    'ml': Icons.psychology_outlined,
  };

  static const Map<String, List<Color>> _colors = {
    'backend': [Color(0xFFEDEBFF), Color(0xFF5B4FD6)],
    'frontend': [Color(0xFFE4F1FF), Color(0xFF2D74C4)],
    'qa': [Color(0xFFFFF0E1), Color(0xFFC46A12)],
    'analytics': [Color(0xFFE3F7F0), Color(0xFF12906F)],
    'ml': [Color(0xFFFFE9EF), Color(0xFFC23B62)],
  };

  @override
  Widget build(BuildContext context) {
    final colors = _colors[direction] ?? const [Color(0xFFF1F2F6), Color(0xFF59627A)];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors[0],
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(_icons[direction] ?? Icons.work_outline, size: size * 0.5, color: colors[1]),
    );
  }
}

/// Зелёная диаграмма роста: столбцы и стрелка вверх.
class GrowthIcon extends StatelessWidget {
  final double size;

  const GrowthIcon({super.key, this.size = 64});

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: size, height: size, child: CustomPaint(painter: _GrowthPainter()));
  }
}

class _GrowthPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final barW = w * 0.17;
    final gap = w * 0.07;
    final heights = [0.22, 0.34, 0.46];
    final colors = [const Color(0xFF7DDDB8), const Color(0xFF3CC79B), const Color(0xFF149A78)];
    var x = w * 0.08;
    for (var i = 0; i < 3; i++) {
      final barH = h * heights[i];
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, h * 0.92 - barH, barW, barH),
        Radius.circular(barW * 0.3),
      );
      canvas.drawRRect(rect, Paint()..color = colors[i]);
      x += barW + gap;
    }
    final line = Paint()
      ..color = const Color(0xFF149A78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.06
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(w * 0.12, h * 0.42)
      ..lineTo(w * 0.42, h * 0.24)
      ..lineTo(w * 0.58, h * 0.34)
      ..lineTo(w * 0.90, h * 0.08);
    canvas.drawPath(path, line);
    final head = Path()
      ..moveTo(w * 0.74, h * 0.07)
      ..lineTo(w * 0.91, h * 0.07)
      ..lineTo(w * 0.91, h * 0.25);
    canvas.drawPath(head, line);
  }

  @override
  bool shouldRepaint(_GrowthPainter old) => false;
}


/// Фон страницы: лёгкий лавандовый градиент и мягкие цветные пятна.
class AppBackground extends StatelessWidget {
  final Widget child;

  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF3F2FE), Color(0xFFECE9FC), Color(0xFFF7F6FD)],
                stops: [0, 0.55, 1],
              ),
            ),
          ),
        ),
        const Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _BgPainter()))),
        Positioned(top: -70, right: -80, child: _blob(260, const Color(0x34A99BFF))),
        Positioned(top: 260, left: -120, child: _blob(280, const Color(0x288DB4FF))),
        Positioned(bottom: -100, right: -60, child: _blob(260, const Color(0x24B69BFF))),
        child,
      ],
    );
  }

  Widget _blob(double size, Color color) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withAlpha(0)]),
        ),
      ),
    );
  }
}

/// Мягкие светлые волны, кольца и блики для фона.
class _BgPainter extends CustomPainter {
  const _BgPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // широкая светлая лента через верхнюю часть экрана
    final ribbon = Path()
      ..moveTo(w * 1.1, h * 0.10)
      ..cubicTo(w * 0.75, h * 0.20, w * 0.45, h * 0.40, -w * 0.1, h * 0.34)
      ..lineTo(-w * 0.1, h * 0.50)
      ..cubicTo(w * 0.40, h * 0.54, w * 0.80, h * 0.34, w * 1.1, h * 0.26)
      ..close();
    canvas.drawPath(
      ribbon,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x00FFFFFF), Color(0x40FFFFFF), Color(0x00FFFFFF)],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.5))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 10),
    );

    // лавандовая волна внизу справа
    final wave = Path()
      ..moveTo(w * 1.1, h * 0.60)
      ..cubicTo(w * 0.80, h * 0.66, w * 0.50, h * 0.84, -w * 0.1, h * 0.80)
      ..lineTo(-w * 0.1, h * 1.1)
      ..lineTo(w * 1.1, h * 1.1)
      ..close();
    canvas.drawPath(
      wave,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0x24B7A9FF), Color(0x0CB7A9FF)],
        ).createShader(Rect.fromLTWH(0, h * 0.6, w, h * 0.5))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 14),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Страница с общим фоном и нижним меню. Меню есть на всех экранах,
/// нажатие возвращает на нужную вкладку.
class AppScaffold extends StatelessWidget {
  final AppState? state;
  final int? navIndex;
  final PreferredSizeWidget? appBar;
  final Widget body;

  const AppScaffold({super.key, this.state, this.navIndex, this.appBar, required this.body});

  @override
  Widget build(BuildContext context) {
    final st = state;
    final bar = appBar;
    // Фон растягивается и под заголовок, поэтому между ними нет полоски.
    final Widget content = bar == null
        ? body
        : MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: Padding(
              padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + bar.preferredSize.height),
              child: body,
            ),
          );
    return Scaffold(
      backgroundColor: const Color(0xFFF0EEFC),
      extendBodyBehindAppBar: true,
      appBar: bar,
      body: AppBackground(child: content),
      bottomNavigationBar: st == null ? null : AppNavBar(state: st, selected: navIndex),
    );
  }
}

/// Нижнее меню: Главная, Анализ, Избранное, Профиль.
class AppNavBar extends StatelessWidget {
  final AppState state;
  final int? selected;

  const AppNavBar({super.key, required this.state, required this.selected});

  static const List<IconData> _icons = [
    Icons.home_outlined,
    Icons.bar_chart_outlined,
    Icons.bookmark_border,
    Icons.person_outline,
  ];
  static const List<IconData> _iconsOn = [
    Icons.home,
    Icons.bar_chart,
    Icons.bookmark,
    Icons.person,
  ];
  static const List<String> _labels = ['Главная', 'Анализ', 'Избранное', 'Профиль'];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: AppColors.border),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              for (var i = 0; i < 4; i++)
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      state.setTab(i);
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          selected == i ? _iconsOn[i] : _icons[i],
                          size: 28,
                          color: selected == i ? AppColors.primary : AppColors.muted,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _labels[i],
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: selected == i ? FontWeight.w700 : FontWeight.w500,
                            color: selected == i ? AppColors.primary : AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}


final Uint8List _backendIconBytes = base64Decode(kBackendIconPng);
final Uint8List _frontendIconBytes = base64Decode(kFrontendIconPng);
final Uint8List _mlIconBytes = base64Decode(kMlIconPng);

/// Одноцветный значок-картинка: цвет задаётся при показе.
class PngIcon extends StatelessWidget {
  final Uint8List bytes;
  final double size;
  final Color color;

  const PngIcon({super.key, required this.bytes, this.size = 28, this.color = AppColors.primary});

  @override
  Widget build(BuildContext context) {
    return Image.memory(
      bytes,
      width: size,
      height: size,
      color: color,
      colorBlendMode: BlendMode.srcIn,
      filterQuality: FilterQuality.high,
      gaplessPlayback: true,
    );
  }
}

/// Значок направления для главного экрана. Для backend, frontend и ML — свои значки,
/// для остальных стандартные.
Widget directionIcon(String key, {double size = 28}) {
  switch (key) {
    case 'backend':
      return PngIcon(bytes: _backendIconBytes, size: size);
    case 'frontend':
      return PngIcon(bytes: _frontendIconBytes, size: size);
    case 'ml':
      return PngIcon(bytes: _mlIconBytes, size: size);
    case 'analytics':
      return Icon(Icons.insights, size: size, color: AppColors.primary);
    case 'qa':
      return Icon(Icons.bug_report_outlined, size: size, color: AppColors.primary);
    default:
      return Icon(Icons.work_outline, size: size, color: AppColors.primary);
  }
}
