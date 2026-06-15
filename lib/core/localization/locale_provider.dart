import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_strings.dart';

class LocaleProvider extends ChangeNotifier {
  Locale _locale = const Locale('ku');
  static const String _key = 'app_language';

  LocaleProvider() {
    _loadSavedLocale();
  }

  Locale get locale => _locale;
  bool get isArabic => _locale.languageCode == 'ar';
  bool get isKurdish => _locale.languageCode == 'ku';
  bool get isEnglish => _locale.languageCode == 'en';
  bool get isRTL => _locale.languageCode == 'ku' || _locale.languageCode == 'ar';

  String tr(String key) {
    if (_locale.languageCode == 'en') {
      return AppStrings.en[key] ?? key;
    }
    if (_locale.languageCode == 'ar') {
      return AppStrings.ar[key] ?? AppStrings.en[key] ?? key;
    }
    return AppStrings.ku[key] ?? AppStrings.en[key] ?? key;
  }

  Future<void> _loadSavedLocale() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_key) ?? 'ku';
      _locale = Locale(['ku', 'en', 'ar'].contains(saved) ? saved : 'ku');
      notifyListeners();
    } catch (e) {
      _locale = const Locale('ku');
    }
  }

  Future<void> setLocale(Locale locale) async {
    final code = ['ku', 'en', 'ar'].contains(locale.languageCode)
        ? locale.languageCode
        : 'ku';
    _locale = Locale(code);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, code);
    } catch (e) {}
  }

  String get currentLanguageName {
    switch (_locale.languageCode) {
      case 'ku': return 'کوردی';
      case 'ar': return 'العربية';
      default: return 'English';
    }
  }
}
