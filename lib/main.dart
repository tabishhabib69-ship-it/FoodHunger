import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/constants.dart';
import 'core/l10n.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'features/auth/new_password_screen.dart';
import 'features/shared/app_alerts.dart';
import 'features/shared/map_guard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  await loadLanguage();
  await Supabase.initialize(url: AppConfig.supabaseUrl, anonKey: AppConfig.supabaseAnonKey);
  Supabase.instance.client.auth.onAuthStateChange.listen((s) {
    if (s.event == AuthChangeEvent.passwordRecovery) passwordRecovery.value = true;
  }, onError: (_) {});
  await initMaps();
  runApp(const ProviderScope(child: ReserveApp()));
}

class ReserveApp extends ConsumerWidget {
  const ReserveApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(langProvider);
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      // rebuilds every screen when the language changes
      key: ValueKey(lang),
      title: 'RESERVE',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
      locale: Locale(lang),
      supportedLocales: const [Locale('en'), Locale('ur')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: AppAlerts(router: router, navigatorKey: rootNavigatorKey, child: child!),
      ),
    );
  }
}
