import 'dart:io';
import 'package:dblite/core/database/database_engine.dart';
import 'package:dblite/core/utils/app_images.dart';
import 'package:dblite/core/utils/encryption_helper.dart';
import 'package:dblite/core/utils/my_toast.dart';
import 'package:dblite/features/home/models/db_history.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

DatabaseEngineType detectDatabaseEngine(DbHistory history) {
  final path = history.dbPath.toLowerCase();
  final name = history.dbName.toLowerCase();

  if (path.startsWith('postgres://') ||
      path.startsWith('postgresql://') ||
      name.contains('postgres')) {
    return DatabaseEngineType.postgresql;
  }
  if (path.startsWith('mysql://') || name.contains('mysql')) {
    return DatabaseEngineType.mysql;
  }
  if (path.startsWith('mongodb://') ||
      path.startsWith('mongodb+srv://') ||
      name.contains('mongo')) {
    return DatabaseEngineType.mongodb;
  }
  return DatabaseEngineType.sqlite;
}

String getDatabaseEngineIcon(DatabaseEngineType engine) {
  switch (engine) {
    case DatabaseEngineType.sqlite:
      return AppImages.sqlite;
    case DatabaseEngineType.postgresql:
      return AppImages.postgres;
    case DatabaseEngineType.mysql:
      return AppImages.mysql;
    case DatabaseEngineType.mongodb:
      return AppImages.mongodb;
  }
}

DatabaseConnectionConfig buildConnectionConfigFromHistory(DbHistory history) {
  final engine = detectDatabaseEngine(history);
  final uri = Uri.tryParse(history.dbPath);

  String? username;
  String? password;

  if (uri != null && uri.userInfo.isNotEmpty) {
    final parts = uri.userInfo.split(':');
    final rawUser = parts.first;
    if (rawUser.isNotEmpty) {
      username = Uri.decodeComponent(rawUser);
    }
    if (parts.length > 1) {
      final rawOrEncPass = parts.sublist(1).join(':');
      password = EncryptionHelper.decrypt(Uri.decodeComponent(rawOrEncPass));
    }
  }

  final decryptedPath = EncryptionHelper.decryptUri(history.dbPath);

  return DatabaseConnectionConfig(
    id: history.id.toString(),
    name: history.dbName,
    engineType: engine,
    host: uri?.host.isNotEmpty == true ? uri!.host : 'localhost',
    port: uri?.hasPort == true ? uri!.port : engine.defaultPort,
    databaseName: (uri?.pathSegments.isNotEmpty == true
        ? uri!.pathSegments.first
        : 'default'),
    username: username,
    password: password,
    useSsl: uri?.queryParameters['sslmode'] != 'disable',
    connectionUri: decryptedPath,
    localFilePath: engine == DatabaseEngineType.sqlite ? history.dbPath : null,
    lastAccessed: DateTime.now(),
  );
}

class DatabaseDetailsSheet extends StatelessWidget {
  final DbHistory dbHistory;
  final VoidCallback? onOpen;

  const DatabaseDetailsSheet({super.key, required this.dbHistory, this.onOpen});

  static Future<void> show(
    BuildContext context, {
    required DbHistory dbHistory,
    VoidCallback? onOpen,
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (ctx) =>
          DatabaseDetailsSheet(dbHistory: dbHistory, onOpen: onOpen),
    );
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return "$bytes B";
    if (bytes < 1024 * 1024) return "${(bytes / 1024).toStringAsFixed(1)} KB";
    if (bytes < 1024 * 1024 * 1024) {
      return "${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB";
    }
    return "${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB";
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final engine = detectDatabaseEngine(dbHistory);
    final isSqlite = engine == DatabaseEngineType.sqlite;

    int? fileSize;
    bool fileExists = false;
    DateTime? fileModified;

    if (isSqlite) {
      try {
        final file = File(dbHistory.dbPath);
        if (file.existsSync()) {
          fileExists = true;
          fileSize = file.lengthSync();
          fileModified = file.lastModifiedSync();
        }
      } catch (_) {}
    }

    final uri = !isSqlite ? Uri.tryParse(dbHistory.dbPath) : null;
    final formattedDate = DateFormat(
      'MMM dd, yyyy • hh:mm a',
    ).format(dbHistory.createdAt);

    return Container(
      padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 28.h),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36.w,
              height: 4.h,
              margin: EdgeInsets.only(bottom: 16.h),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
          ),

          // Header
          Row(
            children: [
              Container(
                width: 48.r,
                height: 48.r,
                padding: EdgeInsets.all(8.r),
                decoration: BoxDecoration(
                  color: engine.accentColor.withValues(
                    alpha: isDark ? 0.2 : 0.1,
                  ),
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(
                    color: engine.accentColor.withValues(alpha: 0.35),
                    width: 1.r,
                  ),
                ),
                child: Image.asset(
                  getDatabaseEngineIcon(engine),
                  fit: BoxFit.contain,
                ),
              ),
              Gap(14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dbHistory.dbName,
                      style: GoogleFonts.outfit(
                        fontSize: 17.sp,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Gap(4.h),
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 7.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: engine.accentColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6.r),
                          ),
                          child: Text(
                            engine.name,
                            style: GoogleFonts.outfit(
                              fontSize: 10.5.sp,
                              fontWeight: FontWeight.bold,
                              color: engine.accentColor,
                            ),
                          ),
                        ),
                        Gap(8.w),
                        Text(
                          isSqlite
                              ? (fileExists ? "Local Storage" : "File Missing")
                              : "Cloud / Remote",
                          style: GoogleFonts.outfit(
                            fontSize: 11.5.sp,
                            color: isSqlite && !fileExists
                                ? Colors.redAccent
                                : (isDark
                                      ? Colors.grey[400]
                                      : Colors.grey[600]),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          Gap(18.h),
          Divider(color: theme.dividerColor.withValues(alpha: 0.4), height: 1),
          Gap(14.h),

          // Details List
          _buildInfoRow(
            icon: isSqlite ? Icons.folder_outlined : Icons.link_rounded,
            title: isSqlite ? "File Path" : "Connection URI",
            value: isSqlite
                ? dbHistory.dbPath
                : EncryptionHelper.maskUri(dbHistory.dbPath),
            isDark: isDark,
            canCopy: true,
          ),
          Gap(10.h),

          if (isSqlite && fileExists && fileSize != null) ...[
            _buildInfoRow(
              icon: Icons.data_usage_rounded,
              title: "File Size",
              value: _formatFileSize(fileSize),
              isDark: isDark,
            ),
            Gap(10.h),
          ],

          if (isSqlite && fileModified != null) ...[
            _buildInfoRow(
              icon: Icons.update_rounded,
              title: "Last Modified",
              value: DateFormat('MMM dd, yyyy • hh:mm a').format(fileModified),
              isDark: isDark,
            ),
            Gap(10.h),
          ],

          if (!isSqlite && uri != null) ...[
            if (uri.host.isNotEmpty) ...[
              _buildInfoRow(
                icon: Icons.dns_rounded,
                title: "Host & Port",
                value:
                    "${uri.host}:${uri.hasPort ? uri.port : engine.defaultPort}",
                isDark: isDark,
              ),
              Gap(10.h),
            ],
            if (uri.pathSegments.isNotEmpty) ...[
              _buildInfoRow(
                icon: Icons.storage_outlined,
                title: "Database Name",
                value: uri.pathSegments.first,
                isDark: isDark,
              ),
              Gap(10.h),
            ],
            if (uri.userInfo.isNotEmpty) ...[
              _buildInfoRow(
                icon: Icons.person_outline_rounded,
                title: "Username",
                value: uri.userInfo.split(':').first,
                isDark: isDark,
              ),
              Gap(10.h),
              if (uri.userInfo.contains(':')) ...[
                _buildInfoRow(
                  icon: Icons.lock_outline_rounded,
                  title: "Password",
                  value: "•••••••• (Encrypted)",
                  isDark: isDark,
                ),
                Gap(10.h),
              ],
            ],
          ],

          _buildInfoRow(
            icon: Icons.history_rounded,
            title: "Added to Recents",
            value: formattedDate,
            isDark: isDark,
          ),

          Gap(24.h),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                  ),
                  child: Text(
                    "Close",
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5.sp,
                    ),
                  ),
                ),
              ),
              if (onOpen != null) ...[
                Gap(12.w),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onOpen!();
                    },
                    icon: const Icon(Icons.launch_rounded, size: 18),
                    label: const Text("Open Database"),
                    style: FilledButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      textStyle: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5.sp,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String title,
    required String value,
    required bool isDark,
    bool canCopy = false,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 16.sp, color: Colors.grey[500]),
          Gap(10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    fontSize: 11.sp,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
                Gap(2.h),
                Text(
                  value,
                  style: GoogleFonts.outfit(
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (canCopy)
            IconButton(
              icon: const Icon(Icons.copy_rounded, size: 16),
              tooltip: "Copy",
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                MyToast.success("Copied to clipboard");
              },
            ),
        ],
      ),
    );
  }
}
