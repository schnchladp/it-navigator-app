import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/direction_sheet.dart';
import '../widgets/widgets.dart';

/// Настройки поиска: направление, город, формат, зарплата, порог соответствия.
class SettingsScreen extends StatefulWidget {
  final AppState state;

  const SettingsScreen({super.key, required this.state});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _salaryController;

  @override
  void initState() {
    super.initState();
    final salary = widget.state.profile.desiredSalary;
    _salaryController = TextEditingController(text: salary == null ? '' : '$salary');
  }

  @override
  void dispose() {
    _salaryController.dispose();
    super.dispose();
  }

  static const Color _fieldFill = Color(0xFFF8F8FC);

  /// Единый вид полей: скруглённая рамка, мелкая подпись сверху и значение.
  Widget _field({required String label, required String value, VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: _fieldFill,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          splashColor: AppColors.primarySoft,
          highlightColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border, width: 1.2),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
                      const SizedBox(height: 2),
                      Text(
                        value,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.expand_more, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Выбор из списка в нижнем окне с закруглёнными краями.
  Future<void> _pick({
    required String title,
    required Map<String, String> items,
    required String current,
    required ValueChanged<String> onChanged,
  }) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 10, 22, 8),
                child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink)),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 12),
                  children: [
                    for (final e in items.entries)
                      InkWell(
                        onTap: () => Navigator.of(ctx).pop(e.key),
                        splashColor: AppColors.primarySoft,
                        highlightColor: Colors.transparent,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  e.value,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: e.key == current ? FontWeight.w700 : FontWeight.w500,
                                    color: e.key == current ? AppColors.primary : AppColors.ink,
                                  ),
                                ),
                              ),
                              if (e.key == current) const Icon(Icons.check, color: AppColors.primary, size: 22),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (result != null) {
      onChanged(result);
    }
  }

  Widget _dropdown({
    required String label,
    required String value,
    required Map<String, String> items,
    required ValueChanged<String> onChanged,
  }) {
    return _field(
      label: label,
      value: items[value] ?? value,
      onTap: () => _pick(title: label, items: items, current: value, onChanged: onChanged),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return AppScaffold(
      state: state,
      navIndex: 3,
      appBar: pageBar('Настройки'),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            final profile = state.profile;
            final cityItems = <String, String>{'': 'Любой город'};
            for (final c in state.cities) {
              cityItems[c] = c;
            }
            if (profile.city.isNotEmpty && !cityItems.containsKey(profile.city)) {
              cityItems[profile.city] = profile.city;
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Параметры поиска',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17.5, color: AppColors.ink),
                      ),
                      _field(
                        label: 'Направления',
                        value: describeDirections(profile.directions),
                        onTap: () => showDirectionsSheet(context, state),
                      ),
                      _dropdown(
                        label: 'Город',
                        value: profile.city,
                        items: cityItems,
                        onChanged: (v) => state.updateProfile(profile.copyWith(city: v)),
                      ),
                      _dropdown(
                        label: 'Формат работы',
                        value: profile.format,
                        items: kFormats,
                        onChanged: (v) => state.updateProfile(profile.copyWith(format: v)),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _salaryController,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink),
                        decoration: InputDecoration(
                          labelText: 'Желаемая зарплата от, ₽',
                          hintText: 'необязательно',
                          filled: true,
                          fillColor: _fieldFill,
                          labelStyle: const TextStyle(color: AppColors.muted),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: const BorderSide(color: AppColors.border, width: 1.2),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: const BorderSide(color: AppColors.border, width: 1.2),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                          ),
                        ),
                        onChanged: (text) {
                          final value = int.tryParse(text.trim());
                          state.updateProfile(
                            profile.copyWith(desiredSalary: value, clearSalary: value == null),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Порог соответствия',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17.5, color: AppColors.ink),
                          ),
                          Text(
                            '${profile.threshold}%',
                            style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
                          ),
                        ],
                      ),
                      Slider(
                        min: 50,
                        max: 100,
                        divisions: 10,
                        value: profile.threshold.toDouble(),
                        onChanged: (v) => state.updateProfile(profile.copyWith(threshold: v.round())),
                      ),
                      const Text(
                        'Вакансия считается подходящей, если совпало не меньше выбранного процента требований '
                        'по весам навыков. Это не гарантирует, что она подойдёт по всем условиям работодателя.',
                        style: TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.muted),
                      ),
                    ],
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
