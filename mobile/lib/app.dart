import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:smartplug/l10n/app_localizations.dart';
import 'core/network/api_client.dart';
import 'core/theme/app_theme.dart';
import 'routes/app_router.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/providers/locale_provider.dart';
import 'core/utils/date_formatter.dart';
import 'presentation/providers/ws_provider.dart';

class SmartPlugApp extends ConsumerWidget {
  const SmartPlugApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // P1-01 / P2-06: refresh failure must logout UI + stop WS reconnect.
    ApiClient.instance.onSessionExpired ??= () {
      unawaited(ref.read(authProvider.notifier).logout());
      unawaited(ref.read(wsProvider.notifier).disconnect());
    };

    final router = ref.watch(appRouterProvider);
    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      title: 'SmartPlug',
      theme: AppTheme.classic,
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('fa')],
      localizationsDelegates: [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      builder: (context, child) {
        appLanguageCode = Localizations.localeOf(context).languageCode;
        return child ?? const SizedBox.shrink();
      },
      debugShowCheckedModeBanner: false,
    );
  }
}
