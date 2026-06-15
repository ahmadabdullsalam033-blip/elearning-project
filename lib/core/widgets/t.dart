import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../localization/locale_provider.dart';
import '../services/translation_service.dart';

class T extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  const T(this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  @override
  State<T> createState() => _TState();
}

class _TState extends State<T> {
  String _translated = '';
  String _lastLang = '';

  @override
  void initState() {
    super.initState();
    _translated = widget.text;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = context.watch<LocaleProvider>();
    final lang = locale.locale.languageCode;
    
    if (lang != _lastLang) {
      _lastLang = lang;
      if (lang == 'ku') {
        setState(() => _translated = widget.text);
      } else {
        _translate(lang);
      }
    }
  }

  Future<void> _translate(String lang) async {
    final result = await TranslationService.translate(widget.text, lang);
    if (mounted) setState(() => _translated = result);
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _translated,
      style: widget.style,
      textAlign: widget.textAlign,
      maxLines: widget.maxLines,
      overflow: widget.overflow,
    );
  }
}
