import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/prism_ui.dart';

import '../api/komari_exception.dart';
import '../features/lock/lock_gate.dart';
import '../l10n/l10n.dart';
import '../shell/root_page.dart';
import '../state/settings.dart';

ThemeData buildTheme(AppSettings settings, Brightness brightness) => ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: Color(settings.seedColor),
    brightness: brightness,
    style: settings.colorStyle,
  ),
);

class KomariApp extends ConsumerWidget {
  const KomariApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return PrismApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: rootNavigatorKey,
      title: 'Komari',
      theme: buildTheme(settings, Brightness.light),
      darkTheme: buildTheme(settings, Brightness.dark),
      themeMode: settings.themeMode,
      locale: settings.localeValue,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        AppUiLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      liquidGlass: settings.liquidGlass ? LiquidGlassQuality.standard : null,
      builder: (context, child) {
        final size = MediaQuery.sizeOf(context);
        KomariException.unsupportedText = context.l10n.serverUnsupported;
        return ViewScope(
          size: size,
          isMobile: size.width < 600,
          child: LockGate(child: child!),
        );
      },
      onGenerateRoute: (routeSettings) => HomeRoute(settings: routeSettings, builder: (_) => const AppRoot()),
    );
  }
}
