import 'dart:async';
import 'dart:ui';

import 'package:asc_common/asc_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'configs/locale_config.dart';
import 'controller/app_controllers.dart';
import 'controller/session_controller.dart';
import 'services/application/app_lifecycle_service.dart';
import 'services/application/firebase_bootstrap.dart';
import 'services/storage/database_helper.dart';
import 'services/storage/pref_store.dart';
import 'utils/app_localize.dart';
import 'utils/app_log.dart';
import 'utils/route_analytics.dart';
import 'values/app_pages.dart';
import 'values/app_theme.dart';
import 'values/route_name.dart';

Future<void> main() async {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    await PrefStore.init();
    await initializeDateFormatting();
    await AppLocalize.ensureConfigured();
    await AppLocalize.loadTranslations();
    Get.put(AppLifecycleService(), permanent: true);
    // StartupGate: vẽ màn đầu ngay, phần còn lại nạp trong splash (có thử lại).
    runApp(const TrustMapApp(startup: startup));
  }, (error, stack) => AppLog.error('Uncaught error', error, stack));
}

Future<void>? _started;

Future<void> startup() => _started ??= _startup().catchError((Object e, StackTrace st) {
      _started = null;
      AppLog.error('startup failed', e, st);
      throw e;
    });

Future<void> _startup() async {
  // Firebase không chặn: app vẫn dùng được khi mất mạng.
  unawaited(FirebaseBootstrap.init());
  if (Get.isRegistered<SessionController>()) return;
  final db = await DatabaseHelper.open();
  await registerDependencies(db);
}

class TrustMapApp extends StatelessWidget {
  const TrustMapApp({super.key, required this.startup, this.initialRoute = RouteName.splash});
  final Future<void> Function() startup;
  final String initialRoute;

  @override
  Widget build(BuildContext context) => GetMaterialApp(
        title: 'TrustMap',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        themeMode: ThemeMode.light,
        locale: AscLocale.getAppLocale(),
        fallbackLocale: AppLocaleConfig.fallbackLocale,
        supportedLocales: AppLocaleConfig.supportedLocales,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        initialRoute: initialRoute,
        getPages: AppPages.pages(startup),
        routingCallback: RouteAnalytics.onRouting,
        scrollBehavior: const MaterialScrollBehavior().copyWith(dragDevices: PointerDeviceKind.values.toSet()),
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(textScaler: mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.3)),
            child: child ?? const SizedBox.shrink(),
          );
        },
      );
}
