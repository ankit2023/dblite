import 'package:dblite/features/home/services/db_history_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final dbHistoryServiceProvider = Provider((ref) {
  return DbHistoryService();
});
