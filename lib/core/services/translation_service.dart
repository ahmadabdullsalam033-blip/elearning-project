import 'package:translator/translator.dart';

class TranslationService {
  static final _translator = GoogleTranslator();
  static final Map<String, Map<String, String>> _cache = {};

  static Future<String> translate(String text, String targetLang) async {
    if (text.isEmpty || targetLang == 'ku') return text;
    
    final cacheKey = '$text-$targetLang';
    if (_cache[cacheKey] != null) return _cache[cacheKey]!['text']!;

    try {
      final result = await _translator.translate(text, to: targetLang);
      _cache[cacheKey] = {'text': result.text};
      return result.text;
    } catch (e) {
      return text;
    }
  }
}
