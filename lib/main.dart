import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'core/localization/locale_provider.dart';
import 'core/router/app_router.dart';
import 'core/services/notification_service.dart';
import 'core/widgets/notification_listener_widget.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  ).catchError((e) {
    if (e.toString().contains('duplicate-app')) return Firebase.app();
    throw e;
  });
  try {
    await NotificationService.initialize(router: AppRouter.router);
  } catch (e) {
    debugPrint('Notification init failed: $e');
  }
  runApp(const ShkarApp());
}

class ShkarApp extends StatelessWidget {
  const ShkarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
      ],
      child: Consumer2<ThemeProvider, LocaleProvider>(
        builder: (context, themeProvider, localeProvider, _) {
          return MaterialApp.router(
            title: 'Sheekar',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            locale: localeProvider.isEnglish
                ? const Locale('en')
                : const Locale('ar'),
            supportedLocales: const [
              Locale('ar'),
              Locale('en'),
            ],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            builder: (context, child) {
              return Directionality(
                textDirection: localeProvider.isRTL
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                child: NotificationListenerWidget(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [child!],
                  ),
                ),
              );
            },
            routerConfig: AppRouter.router,
          );
        },
      ),
    );
  }
}
