import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';

/// Окно выбора направлений: можно отметить несколько, выбор можно очистить.
void showDirectionsSheet(BuildContext context, AppState state) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            final selected = state.profile.directions;
            return Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Какие направления вас интересуют?',
                    style: TextStyle(fontSize: 18.5, fontWeight: FontWeight.w700, color: AppColors.ink),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Можно выбрать несколько. Если ничего не выбрано, показываем все.',
                    style: TextStyle(fontSize: 13.5, height: 1.4, color: AppColors.muted),
                  ),
                  const SizedBox(height: 12),
                  for (final e in kDirections.entries)
                    if (e.key != 'all')
                      _row(e.value, selected.contains(e.key), () => state.toggleDirection(e.key)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primaryBorder),
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: selected.isEmpty ? null : () => state.setDirections(<String>{}),
                          child: const Text('Очистить выбор'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          child: const Text('Готово'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      );
    },
  );
}

Widget _row(String title, bool checked, VoidCallback onTap) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w500, color: AppColors.ink),
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: checked ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: checked ? AppColors.primary : const Color(0xFFC9C6E8),
                width: 1.8,
              ),
            ),
            child: checked ? const Icon(Icons.check, size: 19, color: Colors.white) : null,
          ),
        ],
      ),
    ),
  );
}
