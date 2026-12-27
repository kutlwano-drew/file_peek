import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppLocalizations {
  final Locale locale;
  final Map<String, String> _translations;

  const AppLocalizations(this.locale, this._translations);

  static final Map<String, String> _englishTextKeys = {};

  static const List<Locale> supportedLocales = [
    Locale('en'), Locale('tn'), Locale('hi'), Locale('ar'), Locale('zh'),
  ];

  static const LocalizationsDelegate<AppLocalizations> delegate =
      AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        const AppLocalizations(Locale('en'), {});
  }

  bool get isRtl => locale.languageCode == 'ar';

  static Future<Map<String, String>> loadTranslations(String code) async {
    final supported = {'en', 'tn', 'hi', 'ar', 'zh'};
    final selected = supported.contains(code) ? code : 'en';
    Future<Map<String, String>> read(String language) async {
      final raw = await rootBundle.loadString('assets/translations/$language.json');
      return (jsonDecode(raw) as Map<String, dynamic>)
          .map((key, value) => MapEntry(key, value.toString()));
    }

    final english = await read('en');
    _englishTextKeys.clear();
    for (final entry in english.entries) {
      _englishTextKeys.putIfAbsent(entry.value, () => entry.key);
    }
    if (selected == 'en') return english;
    try {
      return {...english, ...await read(selected)};
    } catch (_) {
      return english;
    }
  }

  String display(String value) {
    final key = _englishTextKeys[value];
    return key == null ? value : t(key);
  }

  String t(String key, [Map<String, String>? args]) {
    var value = _translations[key] ?? key;
    args?.forEach((name, replacement) {
      value = value.replaceAll('{$name}', replacement);
    });
    return value;
  }
}

class AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => AppLocalizations.supportedLocales
      .any((supported) => supported.languageCode == locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    final values = await AppLocalizations.loadTranslations(locale.languageCode);
    return AppLocalizations(locale, values);
  }

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) =>
      false;
}


/// Text widget that resolves literal English UI labels through the active locale.
/// Dynamic content and user-provided text are left untouched.
class LText extends StatelessWidget {
  const LText(
    this.data, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaleFactor,
    this.maxLines,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.selectionColor,
  });

  final String data;
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final Locale? locale;
  final bool? softWrap;
  final TextOverflow? overflow;
  final double? textScaleFactor;
  final int? maxLines;
  final String? semanticsLabel;
  final TextWidthBasis? textWidthBasis;
  final TextHeightBehavior? textHeightBehavior;
  final Color? selectionColor;

  @override
  Widget build(BuildContext context) {
    final translated = AppLocalizations.of(context).display(data);
    return Text(
      translated, style: style, strutStyle: strutStyle, textAlign: textAlign,
      textDirection: textDirection, locale: locale, softWrap: softWrap,
      overflow: overflow, textScaleFactor: textScaleFactor, maxLines: maxLines,
      semanticsLabel: semanticsLabel, textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior, selectionColor: selectionColor,
    );
  }
}
