import 'package:equatable/equatable.dart';

class SqlQueryLog extends Equatable {
  final String id;
  final String query;
  final DateTime timestamp;
  final bool isSuccess;
  final int executionTimeMs;
  final int affectedRows;
  final int? rowsReturned;
  final String output;
  final String? error;

  const SqlQueryLog({
    required this.id,
    required this.query,
    required this.timestamp,
    required this.isSuccess,
    required this.executionTimeMs,
    this.affectedRows = 0,
    this.rowsReturned,
    required this.output,
    this.error,
  });

  String get formattedTime {
    final hour = timestamp.hour.toString().padLeft(2, '0');
    final minute = timestamp.minute.toString().padLeft(2, '0');
    final second = timestamp.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }

  String get formattedDateTime {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final month = months[timestamp.month - 1];
    return '$month ${timestamp.day}, $formattedTime';
  }

  @override
  List<Object?> get props => [
        id,
        query,
        timestamp,
        isSuccess,
        executionTimeMs,
        affectedRows,
        rowsReturned,
        output,
        error,
      ];
}
