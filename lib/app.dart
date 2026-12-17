import 'dart:async';
import 'dart:io';

import 'package:aqloss/plugins/plugin_api.dart';
import 'package:aqloss/plugins/plugin_registry.dart';
import 'package:aqloss/services/file_open_service.dart';
import 'package:aqloss/services/tray_service.dart';
import 'package:aqloss/theme/dynamic_scheme.dart';
import 'package:aqloss/theme/material3_theme.dart';
import 'package:aqloss/theme/standalone_theme.dart';
import 'package:aqloss/theme/ui_framework.dart';
import 'package:aqloss/util/reduce_motion.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:aqloss/l10n/l10n.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart' hide ThemeMode;
import 'package:material_ui/material_ui.dart' as theme;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide
        GlobalCupertinoLocalizations,
        GlobalMaterialLocalizations,
        kCupertinoSupportedLanguages,
        kMaterialSupportedLanguages;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aqloss/providers/settings_provider.dart';
import 'package:aqloss/providers/accent_provider.dart';
import 'package:aqloss/providers/player_provider.dart';
import 'package:aqloss/providers/window_chrome_provider.dart';
import 'package:aqloss/widgets/settings_watcher.dart';
import 'package:aqloss/widgets/mini_player_window.dart';
import 'package:window_manager/window_manager.dart';

import 'screens/home_screen.dart';

bool get _isLinux => Platform.isLinux;
bool get _isDesktop =>
    Platform.isWindows || Platform.isLinux || Platform.isMacOS;

class AqlossApp extends ConsumerStatefulWidget {
  const AqlossApp({super.key});

  @override
  ConsumerState<AqlossApp> createState() => _AqlossAppState();
}

class _AqlossAppState extends ConsumerState<AqlossApp>
    with WindowListener, WidgetsBindingObserver {
  bool _isMaximize = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_isDesktop) {
      windowManager.addListener(this);
    }
    if (_isLinux) {
      bindWindowChromeChannel((flush) {
        if (!mounted) return;
        if (ref.read(windowFlushProvider) == flush) return;
        ref.read(windowFlushProvider.notifier).state = flush;
      });
      _checkMaximize();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_isDesktop) windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      PluginRegistry.instance.dispatchAppForeground(const AppForegroundEvent());
    } else if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      ref.read(playerProvider.notifier).persistPlayback();
    }
  }

  @override
  void onWindowClose() {
    unawaited(_handleWindowClose());
  }

  Future<void> _handleWindowClose() async {
    ref.read(playerProvider.notifier).persistPlayback();
    if (!_isDesktop) return;
    if (TrayService.instance.isQuitting) return;
    if (ref.read(settingsProvider).closeToTray) {
      await TrayService.instance.hideToTray();
      return;
    }
    await TrayService.instance.quitApp();
  }

  Future<void> _checkMaximize() async {
    if (!_isLinux) return;
    try {
      final fs = await windowManager.isMaximized();
      if (mounted) setState(() => _isMaximize = fs);
    } catch (_) {}
  }

  @override
  void onWindowMaximize() {
    setState(() => _isMaximize = true);
    ref.read(windowFlushProvider.notifier).state = true;
  }

  @override
  void onWindowUnmaximize() {
    setState(() => _isMaximize = false);
  }

  @override
  void onWindowEnterFullScreen() {
    ref.read(windowFlushProvider.notifier).state = true;
  }

  @override
  void onWindowFocus() {
    PluginRegistry.instance.dispatchAppForeground(const AppForegroundEvent());
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final catalog =
        ref.watch(l10nCatalogProvider).asData?.value ?? L10nCatalog.empty;
    final language = resolveLanguage(
      preference: settings.language,
      systemCode: View.of(context).platformDispatcher.locale.languageCode,
      available: catalog.codes,
    );
    final english = catalog.tableFor('en');
    AppCopy.apply(
      catalog.tableFor(language),
      english: english.isEmpty ? null : english,
    );
    final navKey = FileOpenService.instance.navigatorKey;

    final linuxFlush =
        _isLinux && (ref.watch(windowFlushProvider) || _isMaximize);
    final isWindowedLinux = _isLinux && !linuxFlush;

    Color? accent;
    if (settings.accentMode != AccentMode.off) {
      accent = ref.watch(accentColorProvider);
    }

    final useM3 = settings.uiFramework == UiFramework.material3;
    final useDynamic = useM3 && settings.materialYou;

    final app = _AqlossMaterialApp(
      settings: settings,
      accent: accent,
      navKey: navKey,
      isWindowedLinux: isWindowedLinux,
      language: language,
    );

    if (!useDynamic) return app;

    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        return _AqlossMaterialApp(
          settings: settings,
          accent: accent,
          navKey: navKey,
          isWindowedLinux: isWindowedLinux,
          language: language,
          lightDynamic: toFlutterColorScheme(lightDynamic),
          darkDynamic: toFlutterColorScheme(darkDynamic),
        );
      },
    );
  }
}

class _AqlossMaterialApp extends StatelessWidget {
  final SettingsState settings;
  final Color? accent;
  final GlobalKey<NavigatorState> navKey;
  final bool isWindowedLinux;
  final String language;
  final ColorScheme? lightDynamic;
  final ColorScheme? darkDynamic;

  const _AqlossMaterialApp({
    required this.settings,
    required this.accent,
    required this.navKey,
    required this.isWindowedLinux,
    required this.language,
    this.lightDynamic,
    this.darkDynamic,
  });

  @override
  Widget build(BuildContext context) {
    final materialThemeMode = switch (settings.themeMode) {
      ThemeMode.dark => theme.ThemeMode.dark,
      ThemeMode.light => theme.ThemeMode.light,
      ThemeMode.system => theme.ThemeMode.system,
    };

    final useM3 = settings.uiFramework == UiFramework.material3;
    final isDesktop =
        Platform.isWindows || Platform.isLinux || Platform.isMacOS;
    final compactDesktop = useM3 && isDesktop;

    final lightTheme = useM3
        ? buildMaterial3Theme(
            brightness: Brightness.light,
            dynamicScheme: settings.materialYou ? lightDynamic : null,
            accent: accent,
            compactDesktop: compactDesktop,
          )
        : buildStandaloneTheme(brightness: Brightness.light, accent: accent);

    final darkTheme = useM3
        ? buildMaterial3Theme(
            brightness: Brightness.dark,
            dynamicScheme: settings.materialYou ? darkDynamic : null,
            accent: accent,
            compactDesktop: compactDesktop,
          )
        : buildStandaloneTheme(brightness: Brightness.dark, accent: accent);

    return MaterialApp(
      color: Colors.transparent,
      title: 'Aqloss',
      debugShowCheckedModeBanner: false,
      locale: _materialLocale(language),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: materialThemeMode,
      theme: lightTheme,
      darkTheme: darkTheme,
      navigatorKey: navKey,
      builder: (context, child) {
        final reduce = combineReduceMotion(
          setting: settings.reduceMotion,
          system: MediaQuery.disableAnimationsOf(context),
        );
        Widget content = child ?? const SizedBox.shrink();
        if (reduce) {
          content = MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: Theme(
              data: reduceMotionTheme(Theme.of(context)),
              child: content,
            ),
          );
        }

        final radius = isWindowedLinux
            ? BorderRadius.circular(14.0)
            : BorderRadius.zero;

        if (isWindowedLinux) {
          return Container(
            padding: const EdgeInsets.all(14.0),
            color: Colors.transparent,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: radius,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.4),
                    blurRadius: 14.0,
                    spreadRadius: 1.0,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: Material(color: Colors.transparent, child: content),
              ),
            ),
          );
        }

        return ClipRRect(
          borderRadius: radius,
          child: Material(color: Colors.transparent, child: content),
        );
      },
      home: const MiniPlayerOverlay(
        child: SettingsWatcher(child: HomeScreen()),
      ),
    );
  }
}

Locale _materialLocale(String language) {
  final supported =
      kMaterialSupportedLanguages.contains(language) &&
      kCupertinoSupportedLanguages.contains(language) &&
      kWidgetsSupportedLanguages.contains(language);
  if (supported) return Locale(language);
  return const Locale('en');
}
