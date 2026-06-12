import 'package:dblite/config/routes/app_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final routerProvider = Provider((ref) => AppRouter(ref));
