import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trustai/controller/app_controllers.dart';
import 'package:trustai/main.dart';
import 'package:trustai/services/storage/database_helper.dart';
import 'package:trustai/services/storage/pref_store.dart';
import 'package:trustai/utils/app_localize.dart';
import 'package:trustai/values/route_name.dart';

/// Nạp font thật để đo tràn chữ đúng (font test mặc định rộng gấp đôi).
Future<void> loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT']!;
  final loader = FontLoader('Roboto');
  for (final f in ['Regular', 'Medium', 'Bold']) {
    final bytes = File('$root/bin/cache/artifacts/material_fonts/Roboto-$f.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

/// Khởi động app với SQLite trong bộ nhớ và tiếng Việt.
Future<Database> boot(WidgetTester tester, {Size size = const Size(400, 2600), double textScale = 1, String initial = RouteName.splash, Map<String, Object> prefs = const {}}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  late Database db;
  await tester.runAsync(() async {
    SharedPreferences.setMockInitialValues({'language': 'vi_VN', ...prefs});
    await PrefStore.init();
    await initializeDateFormatting();
    await AppLocalize.ensureConfigured();
    await AppLocalize.loadTranslations();
    sqfliteFfiInit();
    db = await DatabaseHelper.open(factory: databaseFactoryFfiNoIsolate, path: inMemoryDatabasePath);
    await registerDependencies(db);
  });
  addTearDown(() async {
    Get.reset();
    await db.close();
  });
  await tester.pumpWidget(TrustMapApp(startup: () async {}, initialRoute: initial));
  await tester.pump();
  return db;
}

extension Drive on WidgetTester {
  Future<void> settle() async {
    for (var i = 0; i < 6; i++) {
      await runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await pump(const Duration(milliseconds: 200));
    }
    await pumpAndSettle();
  }

  /// Chạm chữ theo khóa chuỗi (hoặc chữ thường nếu không phải khóa).
  Future<void> tapText(String keyOrText, {bool last = false}) async {
    final f = find.text(keyOrText.tr);
    expect(f, findsWidgets, reason: 'không thấy "${keyOrText.tr}" ở ${Get.currentRoute}');
    final target = last ? f.last : f.first;
    await ensureVisible(target);
    await pumpAndSettle();
    await tap(target);
    await settle();
  }

  Future<void> tapKey(String key) async {
    final f = find.byKey(Key(key));
    expect(f, findsOneWidget, reason: 'không thấy key $key ở ${Get.currentRoute}');
    await ensureVisible(f);
    await pumpAndSettle();
    await tap(f);
    await settle();
  }

  Future<void> type(Finder f, String text) async {
    await ensureVisible(f);
    await enterText(f, text);
    await settle();
  }

  Future<void> go(String route, {dynamic args}) async {
    Get.toNamed(route, arguments: args);
    await settle();
  }

  Future<void> back() async {
    Get.back();
    await settle();
  }

  void see(String keyOrText) => expect(find.textContaining(keyOrText.tr), findsWidgets, reason: 'ở ${Get.currentRoute}');
}
