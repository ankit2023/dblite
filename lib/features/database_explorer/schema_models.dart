class ColumnSchemaModel {
  final int cid;
  final String name;
  final String type;
  final bool notNull;
  final String? defaultValue;
  final bool isPrimaryKey;

  const ColumnSchemaModel({
    required this.cid,
    required this.name,
    required this.type,
    required this.notNull,
    this.defaultValue,
    required this.isPrimaryKey,
  });

  factory ColumnSchemaModel.fromMap(Map<String, dynamic> map) {
    return ColumnSchemaModel(
      cid: map['cid'] as int,
      name: map['name'] as String,
      type: (map['type'] as String? ?? 'TEXT').toUpperCase(),
      notNull: (map['notnull'] as int) == 1,
      defaultValue: map['dflt_value'] as String?,
      isPrimaryKey: (map['pk'] as int) > 0,
    );
  }
}
