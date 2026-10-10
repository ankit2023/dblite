import 'dart:io';
import 'package:dblite/config/routes/app_routes.dart';
import 'package:dblite/core/database/database_engine.dart';
import 'package:dblite/core/database/database_engine_factory.dart';
import 'package:dblite/core/utils/my_toast.dart';
import 'package:dblite/features/home/models/db_history.dart';
import 'package:dblite/features/home/providers/db_history_provider.dart';
import 'package:dblite/features/home/widgets/connect_remote_database_sheet.dart';
import 'package:dblite/features/home/widgets/database_details_sheet.dart';
import 'package:dblite/features/home/widgets/delete_database_confirmation_sheet.dart';
import 'package:dblite/features/home/widgets/remove_history_confirmation_sheet.dart';
import 'package:dblite/features/remote_db/providers/remote_db_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

class DbHistoryCard extends ConsumerWidget {
  const DbHistoryCard({
    super.key,
    required this.dbHistory,
    this.onDelete,
    this.onTap,
  });

  final DbHistory dbHistory;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;

  DatabaseConnectionConfig _buildConfigFromHistory(DbHistory history) {
    return buildConnectionConfigFromHistory(history);
  }

  Future<void> _openDatabase(BuildContext context, WidgetRef ref) async {
    final engine = detectDatabaseEngine(dbHistory);
    if (engine == DatabaseEngineType.sqlite) {
      onTap?.call();
      return;
    }

    if (ref.read(remoteDbProvider).isConnecting) return;

    final config = buildConnectionConfigFromHistory(dbHistory);
    final ok =
        await ref.read(remoteDbProvider.notifier).connectAndOpen(config);
    if (ok && context.mounted) {
      if (engine == DatabaseEngineType.mongodb) {
        context.goToMongo();
      } else {
        context.goToRemoteSql();
      }
    } else if (!ok && context.mounted) {
      final err =
          ref.read(remoteDbProvider).error ?? "Failed to connect to database";
      MyToast.error(err);
    }
  }

  Future<void> _testRemoteConnection(BuildContext context) async {
    MyToast.info("Testing connection to ${dbHistory.dbName}...");
    try {
      final config = _buildConfigFromHistory(dbHistory);
      final engine = DatabaseEngineFactory.create(config);
      final ok = await engine.testConnection();
      if (ok) {
        MyToast.success("Connection to ${dbHistory.dbName} is healthy!");
      } else {
        MyToast.error(
          "Could not reach database. Check host, port, and credentials.",
        );
      }
    } catch (e) {
      final msg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      MyToast.error("Connection failed: $msg");
    }
  }

  void _confirmRemove(BuildContext context, WidgetRef ref) {
    RemoveHistoryConfirmationSheet.show(
      context,
      dbName: dbHistory.dbName,
      onConfirm: () async {
        final success = await ref
            .read(dbHistoryProvider.notifier)
            .removeHistory(dbHistory.id);
        if (success) {
          onDelete?.call();
          MyToast.success("Removed from recent databases");
        }
      },
    );
  }

  void _confirmDeleteFile(BuildContext context, WidgetRef ref) {
    DeleteDatabaseConfirmationSheet.show(
      context,
      dbName: dbHistory.dbName,
      dbPath: dbHistory.dbPath,
      onConfirm: () async {
        try {
          final file = File(dbHistory.dbPath);
          if (await file.exists()) {
            await file.delete();
          }
          final success = await ref
              .read(dbHistoryProvider.notifier)
              .removeHistory(dbHistory.id);
          if (success) {
            onDelete?.call();
            MyToast.success("Database file permanently deleted");
          }
        } catch (e) {
          MyToast.error("Failed to delete file: $e");
        }
      },
    );
  }

  void _editConnection(BuildContext context) {
    showConnectRemoteDatabaseSheet(context, existingHistory: dbHistory);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final engine = detectDatabaseEngine(dbHistory);
    final isSqlite = engine == DatabaseEngineType.sqlite;
    final engineIcon = getDatabaseEngineIcon(engine);

    final targetConfig = !isSqlite ? _buildConfigFromHistory(dbHistory) : null;
    final isConnecting = !isSqlite &&
        ref.watch(remoteDbProvider).isConnecting &&
        ref.watch(remoteDbProvider).config?.name == targetConfig?.name;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openDatabase(context, ref),
          borderRadius: BorderRadius.circular(16.r),
          child: Container(
            padding: REdgeInsets.fromLTRB(10, 10, 0, 10),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF131B2E) : Colors.white,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: theme.dividerColor.withValues(alpha: isDark ? 0.4 : 0.6),
                width: 1.r,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                // Branded Engine Icon Avatar
                Container(
                  width: 44.r,
                  height: 44.r,
                  padding: EdgeInsets.all(8.r),
                  decoration: BoxDecoration(
                    color: engine.accentColor.withValues(
                      alpha: isDark ? 0.2 : 0.1,
                    ),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: engine.accentColor.withValues(alpha: 0.3),
                      width: 1.r,
                    ),
                  ),
                  child: Center(
                    child: isConnecting
                        ? SizedBox(
                            width: 20.r,
                            height: 20.r,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: engine.accentColor,
                            ),
                          )
                        : Image.asset(engineIcon, fit: BoxFit.contain),
                  ),
                ),
                Gap(12.w),

                // Name and Path
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              dbHistory.dbName,
                              style: GoogleFonts.outfit(
                                fontSize: 15.sp,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Gap(6.w),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 6.w,
                              vertical: 2.h,
                            ),
                            decoration: BoxDecoration(
                              color: engine.accentColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            child: Text(
                              engine.name,
                              style: GoogleFonts.outfit(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w700,
                                color: engine.accentColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Gap(4.h),
                      Row(
                        children: [
                          Icon(
                            isSqlite
                                ? Icons.folder_outlined
                                : Icons.link_rounded,
                            size: 13.sp,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                          Gap(4.w),
                          Expanded(
                            child: Text(
                              dbHistory.dbPath,
                              style: GoogleFonts.outfit(
                                fontSize: 12.sp,
                                color: isDark
                                    ? Colors.grey[400]
                                    : Colors.grey[600],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Popup Menu matching Home AppBar design
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded),
                  tooltip: "More Options",
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  onSelected: (val) {
                    if (val == 'details') {
                      DatabaseDetailsSheet.show(
                        context,
                        dbHistory: dbHistory,
                        onOpen: () => _openDatabase(context, ref),
                      );
                    } else if (val == 'edit') {
                      _editConnection(context);
                    } else if (val == 'test') {
                      _testRemoteConnection(context);
                    } else if (val == 'remove') {
                      _confirmRemove(context, ref);
                    } else if (val == 'delete_file') {
                      _confirmDeleteFile(context, ref);
                    }
                  },
                  itemBuilder: (context) =>
                      _itemBuilder(context: context, isSqlite: isSqlite),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<PopupMenuEntry<String>> _itemBuilder({
    required BuildContext context,
    required bool isSqlite,
  }) {
    final theme = Theme.of(context);

    return [
      PopupMenuItem(
        value: 'details',
        child: Row(
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: 18.sp,
              color: theme.primaryColor,
            ),
            Gap(10.w),
            Text("Details", style: GoogleFonts.outfit(fontSize: 13.sp)),
          ],
        ),
      ),
      if (!isSqlite) ...[
        PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(
                Icons.edit_outlined,
                size: 18.sp,
                color: Colors.blueAccent,
              ),
              Gap(10.w),
              Text("Edit Connection", style: GoogleFonts.outfit(fontSize: 13.sp)),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'test',
          child: Row(
            children: [
              const Icon(Icons.bolt_rounded, size: 18, color: Colors.amber),
              Gap(10.w),
              Text(
                "Test Connection",
                style: GoogleFonts.outfit(fontSize: 13.sp),
              ),
            ],
          ),
        ),
      ],
      const PopupMenuDivider(),
      PopupMenuItem(
        value: 'remove',
        child: Row(
          children: [
            const Icon(
              Icons.remove_circle_outline_rounded,
              size: 18,
              color: Colors.orangeAccent,
            ),
            Gap(10.w),
            Text(
              "Remove from Recent",
              style: GoogleFonts.outfit(fontSize: 13.sp),
            ),
          ],
        ),
      ),
      if (isSqlite)
        PopupMenuItem(
          value: 'delete_file',
          child: Row(
            children: [
              const Icon(
                Icons.delete_forever_rounded,
                size: 18,
                color: Colors.redAccent,
              ),
              Gap(10.w),
              Text(
                "Delete Database File",
                style: GoogleFonts.outfit(
                  fontSize: 13.sp,
                  color: Colors.redAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
    ];
  }
}
