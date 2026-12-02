import 'package:flutter/material.dart';

import '../config.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/widgets.dart';

/// Вход и регистрация через Supabase. Можно продолжить без аккаунта.
class AuthScreen extends StatefulWidget {
  final AppState state;

  const AuthScreen({super.key, required this.state});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  static final OutlineInputBorder _errorBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: Color(0xFFD64545), width: 1.4),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final state = widget.state;
        final hasError = state.authMessage != null && state.authIsError;
        return AppScaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
              children: [
                const Text(
                  kAppName,
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Войдите, чтобы профиль и навыки сохранялись в вашем аккаунте.',
                  style: TextStyle(fontSize: 14.5, height: 1.45, color: AppColors.muted),
                ),
                const SizedBox(height: 22),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        decoration: InputDecoration(
                          labelText: 'Почта',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          enabledBorder: hasError ? _errorBorder : null,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _password,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: 'Пароль (не меньше 6 символов)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          enabledBorder: hasError ? _errorBorder : null,
                        ),
                      ),
                      if (state.authMessage != null) ...[
                        const SizedBox(height: 10),
                        NoticeBox(text: state.authMessage!, isError: state.authIsError),
                      ],
                      const SizedBox(height: 16),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        onPressed: state.authBusy
                            ? null
                            : () => state.signIn(_email.text, _password.text),
                        child: Text(state.authBusy ? 'Подождите...' : 'Войти'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        onPressed: state.authBusy
                            ? null
                            : () => state.signUp(_email.text, _password.text),
                        child: const Text('Создать аккаунт'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: state.continueAsGuest,
                  child: const Text('Продолжить без входа'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
