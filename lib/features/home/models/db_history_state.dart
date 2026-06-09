import 'package:equatable/equatable.dart';

import 'package:dblite/features/home/models/db_history.dart';

class DbHistoryState extends Equatable {
  final List<DbHistory> histories;
  final bool isLoading;
  final String? success;
  final String? error;

  const DbHistoryState({
    this.histories = const [],
    this.isLoading = false,
    this.success,
    this.error,
  });

  @override
  List<Object?> get props => [histories, isLoading, success, error];

  DbHistoryState copyWith({
    List<DbHistory>? histories,
    bool? isLoading,
    String? success,
    String? error,
  }) {
    return DbHistoryState(
      histories: histories ?? this.histories,
      isLoading: isLoading ?? this.isLoading,
      success: success,
      error: error,
    );
  }
}
