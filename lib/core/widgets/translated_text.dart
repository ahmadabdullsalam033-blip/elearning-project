import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../localization/locale_provider.dart';
import '../services/translation_service.dart';

class TranslatedText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final String? sourceLanguage;

  const TranslatedText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.sourceLanguage = 'en',
  });

  @override
  State<TranslatedText> createState() => _TranslatedTextState();
}

class _TranslatedTextState extends State<TranslatedText> {
  String _translatedText = '';
  String _lastLocale = '';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _translatedText = widget.text;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = context.watch<LocaleProvider>();
    final currentLocale = locale.locale.languageCode;

    if (currentLocale != _lastLocale) {
      _lastLocale = currentLocale;
      _translate(currentLocale);
    }
  }

  Future<void> _translate(String targetLang) async {
    if (widget.text.isEmpty) return;

    // If same as source, no need to translate
    if (targetLang == widget.sourceLanguage) {
      setState(() => _translatedText = widget.text);
      return;
    }

    setState(() => _isLoading = true);

    final translated = await TranslationService.translate(
      widget.text,
      targetLang: targetLang,
      sourceLang: widget.sourceLanguage ?? 'en',
    );

    if (mounted) {
      setState(() {
        _translatedText = translated;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _isLoading ? widget.text : _translatedText,
      style: widget.style,
      textAlign: widget.textAlign,
      maxLines: widget.maxLines,
      overflow: widget.overflow,
    );
  }
}
