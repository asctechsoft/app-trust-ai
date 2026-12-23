import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../configs/app_config.dart';
import 'schema.dart';
import 'seed.dart';

/// Mở SQLite và nạp dữ liệu mẫu của bản mẫu nghiệp vụ.
class DatabaseHelper {
  DatabaseHelper._();

  static Future<Database> open({DatabaseFactory? factory, String? path}) async {
    final f = factory ?? databaseFactory;
    final target = path ?? p.join(await f.getDatabasesPath(), 'trustmap.db');
    return f.openDatabase(
      target,
      options: OpenDatabaseOptions(
        version: Schema.version,
        onCreate: (db, _) async {
          for (final sql in Schema.create) {
            await db.execute(sql);
          }
          await seed(db, AppConfig.demoPhone, AppConfig.demoUserName);
        },
      ),
    );
  }
}
