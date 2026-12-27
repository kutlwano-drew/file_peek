import 'dart:ffi' hide Size;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/widgets.dart' as flutter;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';
import 'package:media_kit/media_kit.dart';
import 'package:country_flags/country_flags.dart';
import 'package:easy_localization/easy_localization.dart';

import 'app/routes.dart';
import 'app/theme/app_theme.dart';
import 'core/services/app_preferences.dart';
import 'core/widgets/app_dialogs.dart';

import 'app/localization/app_localizations.dart';
void _applyLinuxLocaleFix() {
  if (Platform.isLinux) {
    try {
      final ffi = DynamicLibrary.process();
      final setlocale = ffi
          .lookupFunction<
            Pointer Function(Int32 category, Pointer locale),
            Pointer Function(int category, Pointer locale)
          >('setlocale');

      setlocale(15, nullptr);
    } catch (_) {}
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  _applyLinuxLocaleFix();

  MediaKit.ensureInitialized();

  await windowManager.ensureInitialized();

  final prefs = AppPreferences();
  await prefs.load();

  const options = WindowOptions(center: true, minimumSize: Size(720, 480));

  await windowManager.waitUntilReadyToShow(options, () async {
    await windowManager.setPreventClose(true);
    await windowManager.show();
    await windowManager.focus();
    await windowManager.maximize();
  });

  runApp(
    EasyLocalization(
      supportedLocales: AppLocalizations.supportedLocales,
      fallbackLocale: const Locale('en'),
      startLocale: Locale(prefs.languageCode),
      path: 'assets/translations',
      assetLoader: _FilePeekAssetLoader(),
      child: ChangeNotifierProvider.value(
        value: prefs,
        child: const FilePeekApp(),
      ),
    ),
  );
}

class FilePeekApp extends StatefulWidget {
  const FilePeekApp({super.key});

  @override
  State<FilePeekApp> createState() => _FilePeekAppState();
}

class _FilePeekAppState extends State<FilePeekApp> with WindowListener {
  @override
  void initState() {
    super.initState();

    windowManager.addListener(this);

    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _showFirstLaunchLanguage(),
    );
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  Future<void> _showFirstLaunchLanguage() async {
    if (!mounted) return;

    final preferences = context.read<AppPreferences>();

    if (preferences.firstLaunchComplete) return;

    final navContext = AppRoutes.rootNavigatorKey.currentContext;
    if (navContext == null) return;

    const options = [
      ('en', 'US', 'English'),
      ('tn', 'BW', 'Setswana'),
      ('hi', 'IN', 'हिन्दी'),
      ('ar', 'SA', 'العربية'),
      ('zh', 'CN', '中文'),
    ];

    var selected = preferences.languageCode;

    await showDialog<void>(
      context: navContext,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: LText(AppLocalizations.of(dialogContext).t('chooseLanguage')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LText(AppLocalizations.of(dialogContext).t('changeLater')),
              const SizedBox(height: 16),
              for (final option in options)
                RadioListTile<String>(
                  value: option.$1,
                  groupValue: selected,
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => selected = value);
                    }
                  },
                  title: Row(
                    children: [
                      CountryFlag.fromCountryCode(
                        option.$2,
                        theme: const ImageTheme(width: 28, height: 19),
                      ),
                      const SizedBox(width: 12),
                      LText(option.$3),
                    ],
                  ),
                ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () async {
                await preferences.setLanguage(selected);
                await dialogContext.setLocale(Locale(selected));
                await preferences.completeFirstLaunch();

                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
              },
              child: LText(AppLocalizations.of(dialogContext).t('continue')),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // WINDOW CLOSE
  // ---------------------------------------------------------------------------

  @override
  void onWindowClose() async {
    if (!mounted) return;

    final dialogContext = AppRoutes.rootNavigatorKey.currentContext;
    if (dialogContext == null) return;

    await AppDialogs.requestExit(dialogContext);
  }

  // ---------------------------------------------------------------------------
  // APP
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Consumer<AppPreferences>(
      builder: (context, preferences, _) {
        final languageCode = switch (preferences.languageCode) {
          'en' => 'en',
          'tn' => 'tn',
          'hi' => 'hi',
          'ar' => 'ar',
          'zh' => 'zh',
          _ => 'en',
        };

        // Arabic RTL support.
        final isArabic = languageCode == 'ar';

        return MaterialApp.router(
          title: 'File Peek',
          debugShowCheckedModeBanner: false,

          // THEME
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,

          themeMode: preferences.themeMode == 'light'
              ? ThemeMode.light
              : ThemeMode.dark,

          // LOCALIZATION
          locale: context.locale,
          supportedLocales: AppLocalizations.supportedLocales,

          localizationsDelegates: [
            AppLocalizations.delegate,
            _AppMaterialLocalizationsDelegate(),
            _AppWidgetsLocalizationsDelegate(),
            _AppCupertinoLocalizationsDelegate(),
            ...context.localizationDelegates.where(
              (delegate) =>
                  delegate.runtimeType.toString().contains('EasyLocalization'),
            ),
          ],

          // RTL / LTR
          builder: (context, child) {
            return Directionality(
              textDirection: isArabic
                  ? flutter.TextDirection.rtl
                  : flutter.TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
            );
          },

          // ROUTING
          routerConfig: AppRoutes.router,
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// LOCALIZATION DELEGATES
// -----------------------------------------------------------------------------
// Setswana is provided by File Peek's AppLocalizations.
// Flutter framework chrome falls back to English for Setswana.

class _AppMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  @override
  bool isSupported(Locale locale) => AppLocalizations.supportedLocales.any(
    (l) => l.languageCode == locale.languageCode,
  );

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      GlobalMaterialLocalizations.delegate.load(
        locale.languageCode == 'tn' ? const Locale('en') : locale,
      );

  @override
  bool shouldReload(
    covariant LocalizationsDelegate<MaterialLocalizations> old,
  ) => false;
}

class _AppWidgetsLocalizationsDelegate
    extends LocalizationsDelegate<WidgetsLocalizations> {
  @override
  bool isSupported(Locale locale) => AppLocalizations.supportedLocales.any(
    (l) => l.languageCode == locale.languageCode,
  );

  @override
  Future<WidgetsLocalizations> load(Locale locale) => GlobalWidgetsLocalizations
      .delegate
      .load(locale.languageCode == 'tn' ? const Locale('en') : locale);

  @override
  bool shouldReload(
    covariant LocalizationsDelegate<WidgetsLocalizations> old,
  ) => false;
}

class _AppCupertinoLocalizationsDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  @override
  bool isSupported(Locale locale) => AppLocalizations.supportedLocales.any(
    (l) => l.languageCode == locale.languageCode,
  );

  @override
  Future<CupertinoLocalizations> load(Locale locale) =>
      GlobalCupertinoLocalizations.delegate.load(
        locale.languageCode == 'tn' ? const Locale('en') : locale,
      );

  @override
  bool shouldReload(
    covariant LocalizationsDelegate<CupertinoLocalizations> old,
  ) => false;
}

// -----------------------------------------------------------------------------
// EASY LOCALIZATION ASSET LOADER
// -----------------------------------------------------------------------------

class _FilePeekAssetLoader extends AssetLoader {
  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      await AppLocalizations.loadTranslations(locale.languageCode);
}

