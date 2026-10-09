import 'package:dblite/config/routes/app_routes.dart';
import 'package:dblite/core/utils/my_toast.dart';
import 'package:dblite/core/widgets/custom_explorer/custom_explorer.dart';

import 'package:dblite/features/home/providers/db_history_provider.dart';
import 'package:dblite/features/home/widgets/connect_remote_database_sheet.dart';
import 'package:dblite/features/home/widgets/create_database_bottom_sheet.dart';
import 'package:dblite/features/home/widgets/db_history_card.dart';
import 'package:dblite/features/sqlite/providers/sqlite_db_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as p;


class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final dbHistoryState = ref.watch(dbHistoryProvider);
    final dbHistories = dbHistoryState.histories;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    ref.listen(dbHistoryProvider, (prev, next) {
      if (next.success != null) {
        MyToast.success(next.success!);
      } else if (next.error != null) {
        MyToast.error(next.error!);
      }
    });

    ref.listen(sqliteDbProvider, (previous, next) {
      if (next.success != null) {
        MyToast.success(next.success!);
      } else if (next.error != null) {
        MyToast.error(next.error!);
      }
      if (next.openSqlEditor) {
        context.goToSqlite();
      }
    });

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showActionSheet(context),
        backgroundColor: theme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
        icon: const Icon(Icons.add_rounded),
        label: Text(
          "New DB",
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
      ),

      body: RefreshIndicator(
        onRefresh: () async {
          ref.read(dbHistoryProvider.notifier).getDbHistories();
        },
        child: CustomScrollView(
          slivers: [
            // Quick Studio Actions Row
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 8.h),
                child: Row(
                  children: [
                    Expanded(
                      child: _QuickActionButton(
                        icon: Icons.create_new_folder_rounded,
                        label: "New SQLite",
                        color: const Color(0xFF0284C7),
                        onTap: () => showCreateDatabaseSheet(context),
                      ),
                    ),
                    Gap(10.w),
                    Expanded(
                      child: _QuickActionButton(
                        icon: Icons.folder_open_rounded,
                        label: "Open .db",
                        color: theme.primaryColor,
                        onTap: () => _openExistingDb(context),
                      ),
                    ),
                    Gap(10.w),
                    Expanded(
                      child: _QuickActionButton(
                        icon: Icons.cloud_sync_rounded,
                        label: "Connect",
                        color: const Color(0xFF10B981),
                        onTap: () => showConnectRemoteDatabaseSheet(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Section Header
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 8.h),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Recent Databases (${dbHistories.length})",
                      style: GoogleFonts.outfit(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    if (dbHistories.isNotEmpty)
                      Text(
                        "Tap to open",
                        style: GoogleFonts.outfit(
                          fontSize: 11.sp,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Content Area
            if (dbHistoryState.isLoading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (dbHistories.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.all(24.r),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 72.r,
                          height: 72.r,
                          decoration: BoxDecoration(
                            color: theme.primaryColor.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.storage_rounded,
                            size: 36.sp,
                            color: theme.primaryColor,
                          ),
                        ),
                        Gap(16.h),
                        Text(
                          "No Databases Yet",
                          style: GoogleFonts.outfit(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Gap(6.h),
                        Text(
                          "Create a new SQLite database, open a file from storage, or connect to Postgres, MySQL, and Mongo.",
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            fontSize: 13.sp,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                            height: 1.4,
                          ),
                        ),

                        Gap(20.h),
                        FilledButton.icon(
                          onPressed: () => _openExistingDb(context),
                          icon: const Icon(Icons.folder_open_rounded),
                          label: const Text("Open Existing Database"),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverList.builder(
                itemCount: dbHistories.length,
                itemBuilder: (context, index) {
                  final history = dbHistories[index];
                  return DbHistoryCard(
                    dbHistory: history,
                    onTap: () {
                      ref
                          .read(sqliteDbProvider.notifier)
                          .openDatabaseWithNameAndPath(
                            dbName: history.dbName,
                            dbPath: history.dbPath,
                          );
                    },
                    onDelete: () {
                      ref
                          .read(dbHistoryProvider.notifier)
                          .removeHistory(history.id);
                    },
                  );
                },
              ),

            SliverToBoxAdapter(child: Gap(40.h)),
          ],
        ),
      ),
    );
  }

  void _openExistingDb(BuildContext context) async {
    final path = await showCustomExplorer(
      context: context,
      onlyFolder: false,
      allowedExtensions: ['db', 'sqlite', 'sqlite3'],
    );
    if (path != null) {
      final dbName = p.basenameWithoutExtension(path);
      ref
          .read(sqliteDbProvider.notifier)
          .openDatabaseWithNameAndPath(dbName: dbName, dbPath: path);
    }
  }

  void _showActionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.add_circle_outline_rounded),
                  title: const Text("New SQLite Database"),
                  subtitle: const Text("Create a fresh local database"),
                  onTap: () {
                    Navigator.pop(context);
                    showCreateDatabaseSheet(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.folder_open_rounded),
                  title: const Text("Open File (.db, .sqlite)"),
                  subtitle: const Text("Browse device storage"),
                  onTap: () {
                    Navigator.pop(context);
                    _openExistingDb(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.cloud_sync_rounded),
                  title: const Text("Connect Remote Database"),
                  subtitle: const Text("PostgreSQL, MySQL, MongoDB"),
                  onTap: () {
                    Navigator.pop(context);
                    showConnectRemoteDatabaseSheet(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14.r),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 8.w),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF131B2E) : Colors.white,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(
              color: theme.dividerColor.withValues(alpha: isDark ? 0.4 : 0.6),
              width: 1.r,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(8.r),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20.sp),
              ),
              Gap(6.h),
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),

            ],
          ),
        ),
      ),
    );
  }
}
