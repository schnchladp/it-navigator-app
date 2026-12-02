import 'package:flutter/material.dart';

import '../config.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/widgets.dart';
import 'about_screen.dart';
import 'settings_screen.dart';
import 'skill_picker_screen.dart';

/// Профиль: аватар и разделы (навыки, избранное, настройки, о приложении), аккаунт.
class ProfileScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback onOpenFavorites;

  const ProfileScreen({super.key, required this.state, required this.onOpenFavorites});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final mail = state.email;
        final subtitle = mail ??
            (supabaseConfigured ? 'Вы без аккаунта' : 'Профиль хранится на этом устройстве');
        return ListView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
          children: [
            const Center(
              child: Text(
                'Профиль',
                style: TextStyle(fontSize: 18.5, fontWeight: FontWeight.w700, color: AppColors.ink),
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: Container(
                width: 84,
                height: 84,
                decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
                child: const Icon(Icons.person, size: 46, color: AppColors.primary),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: GestureDetector(
                onTap: () => _editName(context),
                behavior: HitTestBehavior.opaque,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        state.name.isEmpty ? 'Добавить имя' : state.name,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 19.5,
                          fontWeight: FontWeight.w700,
                          color: state.name.isEmpty ? AppColors.primary : AppColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.edit_outlined, size: 17, color: AppColors.muted),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 3),
            Center(
              child: Text(subtitle, style: const TextStyle(fontSize: 13.5, color: AppColors.muted)),
            ),
            const SizedBox(height: 22),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _row(
                    icon: Icons.bolt_outlined,
                    title: 'Мои навыки',
                    value: '${state.profile.skills.length}',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SkillPickerScreen(state: state, editing: true),
                      ),
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  _row(
                    icon: Icons.settings_outlined,
                    title: 'Настройки',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => SettingsScreen(state: state)),
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  _row(
                    icon: Icons.info_outline,
                    title: 'О приложении',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => AboutScreen(state: state)),
                    ),
                  ),
                ],
              ),
            ),
            if (state.syncError != null) ...[
              const SizedBox(height: 14),
              NoticeBox(text: state.syncError!),
            ],
            if (supabaseConfigured) ...[
              const SizedBox(height: 18),
              if (state.signedIn)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: state.signOut,
                  child: const Text('Выйти из аккаунта'),
                )
              else
                PrimaryButton(
                  label: 'Войти или зарегистрироваться',
                  arrow: false,
                  onPressed: state.goToLogin,
                ),
            ],
          ],
        );
      },
    );
  }

  void _editName(BuildContext context) {
    final controller = TextEditingController(text: state.name);
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Ваше имя'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 40,
            textCapitalization: TextCapitalization.words,

          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () {
                state.setName(controller.text);
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Сохранить'),
            ),
          ],
        );
      },
    );
  }

  Widget _row({
    required IconData icon,
    required String title,
    String? value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Icon(icon, size: 22, color: AppColors.primary),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: AppColors.ink),
              ),
            ),
            if (value != null)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(value, style: const TextStyle(fontSize: 14.5, color: AppColors.muted)),
              ),
            const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
