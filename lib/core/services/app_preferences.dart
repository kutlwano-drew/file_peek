import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences extends ChangeNotifier {
  static const _hiddenKey='include_hidden', _depthKey='max_depth', _fontKey='preview_font', _linesKey='preview_lines', _unicodeKey='unicode_tree', _shellKey='default_shell', _langKey='language', _themeKey='theme', _videoLimitKey='video_limit_mb', _firstLaunchKey='first_launch_complete';
  bool includeHidden=false, showLineNumbers=true, defaultUnicodeTree=true;
  int maxDepth=10, videoLimitMB=250;
  double previewFontSize=13;
  String defaultShell='bash', languageCode='en', themeMode='dark';
  bool firstLaunchComplete = false;

  Future<void> load() async { final p=await SharedPreferences.getInstance(); includeHidden=p.getBool(_hiddenKey)??false; maxDepth=p.getInt(_depthKey)??10; previewFontSize=p.getDouble(_fontKey)??13; showLineNumbers=p.getBool(_linesKey)??true; defaultUnicodeTree=p.getBool(_unicodeKey)??true; defaultShell=p.getString(_shellKey)??'bash'; final savedLanguage = p.getString(_langKey) ?? 'en'; languageCode = {'en','tn','hi','ar','zh'}.contains(savedLanguage) ? savedLanguage : 'en'; themeMode=p.getString(_themeKey)??'dark'; videoLimitMB=p.getInt(_videoLimitKey)??250; firstLaunchComplete=p.getBool(_firstLaunchKey) ?? p.getKeys().any((key) => key != _firstLaunchKey); notifyListeners(); }
  Future<void> setHidden(bool v) async {includeHidden=v; notifyListeners(); await _set(_hiddenKey,v);}
  Future<void> setDepth(int v) async {maxDepth=v; notifyListeners(); await _set(_depthKey,v);}
  Future<void> setFont(double v) async {previewFontSize=v; notifyListeners(); await _set(_fontKey,v);}
  Future<void> setLineNumbers(bool v) async {showLineNumbers=v; notifyListeners(); await _set(_linesKey,v);}
  Future<void> setUnicode(bool v) async {defaultUnicodeTree=v; notifyListeners(); await _set(_unicodeKey,v);}
  Future<void> setShell(String v) async {defaultShell=v; notifyListeners(); await _set(_shellKey,v);}
  Future<void> setLanguage(String v) async { if (!{'en','tn','hi','ar','zh'}.contains(v)) return; languageCode=v; notifyListeners(); await _set(_langKey,v); }
  Future<void> completeFirstLaunch() async { firstLaunchComplete=true; notifyListeners(); final p=await SharedPreferences.getInstance(); await p.setBool(_firstLaunchKey,true); }
  Future<void> setTheme(String v) async {themeMode=v; notifyListeners(); await _set(_themeKey,v);}
  Future<void> setVideoLimit(int v) async {videoLimitMB=v; notifyListeners(); await _set(_videoLimitKey,v);}
  Future<void> _set(String k, Object v) async {
    final prefs = await SharedPreferences.getInstance();
    if (v is bool) {
      await prefs.setBool(k, v);
    } else if (v is int) {
      await prefs.setInt(k, v);
    } else if (v is double) {
      await prefs.setDouble(k, v);
    } else {
      await prefs.setString(k, v.toString());
    }
  }
}
