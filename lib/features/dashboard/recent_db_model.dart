class RecentDbModel {
  final String path;
  final String name;
  final int size;
  final DateTime createdAt;
  final DateTime lastOpenedAt;
  final bool isPinned;

  const RecentDbModel({
    required this.path,
    required this.name,
    required this.size,
    required this.createdAt,
    required this.lastOpenedAt,
    this.isPinned = false,
  });

  RecentDbModel copyWith({
    String? path,
    String? name,
    int? size,
    DateTime? createdAt,
    DateTime? lastOpenedAt,
    bool? isPinned,
  }) {
    return RecentDbModel(
      path: path ?? this.path,
      name: name ?? this.name,
      size: size ?? this.size,
      createdAt: createdAt ?? this.createdAt,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
      isPinned: isPinned ?? this.isPinned,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'path': path,
      'name': name,
      'size': size,
      'createdAt': createdAt.toIso8601String(),
      'lastOpenedAt': lastOpenedAt.toIso8601String(),
      'isPinned': isPinned,
    };
  }

  factory RecentDbModel.fromJson(Map<String, dynamic> json) {
    return RecentDbModel(
      path: json['path'] as String,
      name: json['name'] as String,
      size: json['size'] as int,
      createdAt: DateTime.parse(json['createdAt'] as String),
      lastOpenedAt: DateTime.parse(json['lastOpenedAt'] as String),
      isPinned: json['isPinned'] as bool? ?? false,
    );
  }
}
