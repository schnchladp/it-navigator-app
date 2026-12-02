import 'package:flutter/material.dart';

import '../config.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/widgets.dart';

/// О приложении: что это, как считается совпадение, откуда данные.
class AboutScreen extends StatelessWidget {
  final AppState state;

  const AboutScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      state: state,
      navIndex: 3,
      appBar: pageBar('О приложении'),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
              children: [
                const Center(child: LogoMark(size: 64)),
                const SizedBox(height: 12),
                const Center(
                  child: Text(
                    kAppName,
                    style: TextStyle(fontSize: 23.5, fontWeight: FontWeight.w700, color: AppColors.ink),
                  ),
                ),
                const SizedBox(height: 4),
                const Center(
                  child: Text('Прототип, версия 0.1', style: TextStyle(fontSize: 13.5, color: AppColors.muted)),
                ),
                const SizedBox(height: 18),
                const AppCard(
                  child: Text(
                    'Приложение собирает вакансии и стажировки для начинающих IT-специалистов, '
                    'сравнивает требования с вашими навыками и показывает, сколько вакансий добавится, '
                    'если освоить новый навык.',
                    style: TextStyle(fontSize: 14.5, height: 1.5, color: AppColors.text),
                  ),
                ),
                const SizedBox(height: 12),
                const AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Как считается совпадение',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16.5, color: AppColors.ink),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Каждому навыку задан вес от 1 до 3. Совпадение вакансии — это сумма весов навыков, '
                        'которые у вас есть, поделённая на сумму весов всех требований вакансии. '
                        'Если процент не меньше порога из настроек, вакансия считается подходящей.',
                        style: TextStyle(fontSize: 14.5, height: 1.5, color: AppColors.text),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Данные',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16.5, color: AppColors.ink),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        state.sourceNote,
                        style: const TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.muted),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: state.loading ? null : () => state.reload(),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Обновить данные'),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(6, 16, 6, 0),
                  child: Text(
                    'Оценка по навыкам не гарантирует трудоустройства: работодатель смотрит и на другие условия.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, height: 1.5, color: AppColors.muted),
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
