import 'package:dblite/config/routes/app_routes.dart';
import 'package:dblite/core/layout/custom_bottom_navbar.dart';
import 'package:dblite/core/widgets/banner_ad_widget.dart';
import 'package:dblite/features/home/providers/db_history_provider.dart';
import 'package:dblite/core/services/file_intent_service.dart';
import 'package:dblite/features/sqlite/providers/sqlite_db_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BaseLayout extends ConsumerStatefulWidget {
  const BaseLayout({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<BaseLayout> createState() => _BaseLayoutState();
}

class _BaseLayoutState extends ConsumerState<BaseLayout> {
  @override
  Widget build(BuildContext context) {
    ref.listen(sqliteDbProvider, (previous, next) {
      if (next.openSqlEditor && !(previous?.openSqlEditor ?? false)) {
        context.goToSqlite();
      }
    });

    return Scaffold(
      body: widget.child,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BannerAdWidget(),
          ValueListenableBuilder(
            valueListenable: currentIndexNotifier,
            builder: (context, currentIndex, child) {
              return CustomBottomNavbar(
                currentIndex: currentIndex,
                onTap: _onBottomNavTap,
              );
            },
          ),
        ],
      ),
    );
  }

  final currentIndexNotifier = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(dbHistoryProvider.notifier).getDbHistories();
      FileIntentService.instance.initialize(
        onFileReceived: (dbName, dbPath) {
          ref.read(sqliteDbProvider.notifier).openDatabaseWithNameAndPath(
                dbName: dbName,
                dbPath: dbPath,
              );
        },
      );
    });
  }

  void _onBottomNavTap(int index) {
    currentIndexNotifier.value = index;
    if (index == 0) context.goToHome();
    if (index == 1) context.goToDocs();
  }
}
