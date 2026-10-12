import 'package:dblite/core/database/database_engine.dart';
import 'package:dblite/core/database/engines/mongo_engine.dart';
import 'package:dblite/core/database/engines/mysql_engine.dart';
import 'package:dblite/core/database/engines/postgres_engine.dart';
import 'package:dblite/core/database/engines/sqlite_engine.dart';

class DatabaseEngineFactory {
  DatabaseEngineFactory._();

  static DatabaseEngine create(DatabaseConnectionConfig config) {
    switch (config.engineType) {
      case DatabaseEngineType.sqlite:
        return SqliteEngine(config);
      case DatabaseEngineType.postgresql:
        return PostgresEngine(config);
      case DatabaseEngineType.mysql:
        return MySqlEngine(config);
      case DatabaseEngineType.mongodb:
        return MongoEngine(config);
    }
  }
}
