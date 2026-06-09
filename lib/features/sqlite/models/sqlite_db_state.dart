import 'package:equatable/equatable.dart';

import 'package:dblite/features/sqlite/models/sqlite_config.dart';

class SqliteDbState extends Equatable {
  final SqliteConfig? config;
  final String? success;
  final String? error;
  final bool isLoading;
  final bool isDbLoading;
  final bool openSqlEditor;

  const SqliteDbState({
    this.config,
    this.success,
    this.error,
    this.isLoading = false,
    this.isDbLoading = false,
    this.openSqlEditor = false,
  });

  SqliteDbState copyWith({
    SqliteConfig? config,
    String? success,
    String? error,
    bool? isLoading,
    bool? isDbLoading,
    bool? openSqlEditor,
    int? historyId,
  }) {
    return SqliteDbState(
      config: config ?? this.config,
      success: success,
      error: error,
      isLoading: isLoading ?? this.isLoading,
      isDbLoading: isDbLoading ?? this.isDbLoading,
      openSqlEditor: openSqlEditor ?? false,
    );
  }

  @override
  List<Object?> get props {
    return [
      config,
      success,
      error,
      isDbLoading,
      isLoading,
      openSqlEditor,
    ];
  }
}
