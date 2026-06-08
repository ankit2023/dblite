enum DatabaseType {
  sqlite;

  factory DatabaseType.fromName(dynamic name) {
    return values.firstWhere((e) => e.name == name);
  }
}
