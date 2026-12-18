import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'data/providers.dart';
import 'features/home/home_shell.dart';
import 'features/settings/settings_screen.dart';

/// Raiz do aplicativo.
class AppMyMarcado extends StatelessWidget {
  const AppMyMarcado({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MyMarcado',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const _Inicio(),
    );
  }
}

/// Abre a configuração no primeiro acesso; depois, as abas do app.
class _Inicio extends ConsumerWidget {
  const _Inicio();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return settings.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => const SettingsScreen(primeiroAcesso: true),
      data: (s) => s == null ? const SettingsScreen(primeiroAcesso: true) : const HomeShell(),
    );
  }
}
