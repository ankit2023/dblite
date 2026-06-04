import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:dblite/theme/theme.dart';
import '../../routes/app_routes.dart';
import 'create_db_modal.dart';
import 'theme_settings_modal.dart';
import 'dashboard_state.dart';
import 'recent_db_model.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Pick and open a database file directly
  Future<void> _pickAndOpenDb(WidgetRef ref, BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any, // Let them pick any database file extension
      );
      if (result != null && result.files.single.path != null) {
        final path = result.files.single.path!;
        final name = result.files.single.name.toLowerCase();

        // Basic check for SQLite extensions
        if (context.mounted &&
            !name.endsWith('.db') &&
            !name.endsWith('.sqlite') &&
            !name.endsWith('.sqlite3') &&
            !name.endsWith('.db3')) {
          final proceed = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Warning'),
              content: const Text(
                'The chosen file does not have a standard SQLite file extension (.db, .sqlite, .sqlite3). Do you still want to open it?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Proceed'),
                ),
              ],
            ),
          );
          if (proceed != true) return;
        }

        final controller = ref.read(dashboardControllerProvider.notifier);
        await controller.openDatabaseFile(path);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Opened database: ${result.files.single.name}'),
              backgroundColor: AppTheme.accentColor,
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        _showErrorDialog(context, 'Failed to open database file: $e');
      }
    }
  }

  // Pick and import database
  Future<void> _pickAndImportDb(WidgetRef ref, BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.any);
      if (result != null && result.files.single.path != null) {
        final path = result.files.single.path!;
        final controller = ref.read(dashboardControllerProvider.notifier);
        await controller.importDatabaseFile(path);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Imported database: ${result.files.single.name}'),
              backgroundColor: AppTheme.accentColor,
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        _showErrorDialog(context, 'Failed to import database: $e');
      }
    }
  }

  void _showErrorDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // Action Dialogs
  Future<void> _showRenameDialog(BuildContext context, RecentDbModel db) async {
    final controller = TextEditingController(
      text: db.name.replaceAll(RegExp(r'\.(db|sqlite|sqlite3)$'), ''),
    );
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename Database'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'New Name',
              suffixText: '.db',
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter a name';
              }
              if (RegExp(r'[<>:"/\\|?*]').hasMatch(value)) {
                return 'Contains invalid characters';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                await ref
                    .read(dashboardControllerProvider.notifier)
                    .renameDatabase(db.path, controller.text.trim());
                if (context.mounted) Navigator.pop(context);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(e.toString()),
                      backgroundColor: AppTheme.errorColor,
                    ),
                  );
                }
              }
            },
            child: const Text('Rename'),
          ),
        ],
      ),
    );
  }

  Future<void> _showDuplicateDialog(
    BuildContext context,
    RecentDbModel db,
  ) async {
    final controller = TextEditingController(
      text: '${db.name.replaceAll(RegExp(r'\.(db|sqlite|sqlite3)$'), '')}_copy',
    );
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Duplicate Database'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Duplicate Name',
              suffixText: '.db',
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter a name';
              }
              if (RegExp(r'[<>:"/\\|?*]').hasMatch(value)) {
                return 'Contains invalid characters';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                await ref
                    .read(dashboardControllerProvider.notifier)
                    .duplicateDatabase(db.path, controller.text.trim());
                if (context.mounted) Navigator.pop(context);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(e.toString()),
                      backgroundColor: AppTheme.errorColor,
                    ),
                  );
                }
              }
            },
            child: const Text('Duplicate'),
          ),
        ],
      ),
    );
  }

  Future<void> _showDeleteConfirm(
    BuildContext context,
    RecentDbModel db,
  ) async {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Database?'),
        content: Text(
          'Are you sure you want to permanently delete "${db.name}" from storage? This action CANNOT be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );

    if (proceed == true) {
      await ref
          .read(dashboardControllerProvider.notifier)
          .deleteDatabasePermanently(db.path);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Deleted "${db.name}" permanently'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes <= 0) return '0 B';
    const suffixes = ['B', 'KB', 'MB', 'GB'];
    var i = 0;
    double size = bytes.toDouble();
    while (size >= 1024 && i < suffixes.length - 1) {
      size /= 1024;
      i++;
    }
    return '${size.toStringAsFixed(1)} ${suffixes[i]}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final recentDbs = ref.watch(filteredDatabasesProvider);
    final sortType = ref.watch(dashboardSortTypeProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Section with Gradient Card
            _buildHeader(context, isDark),

            // Search and Sort Bar
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 44.h,
                      child: TextField(
                        controller: _searchController,
                        onChanged: (val) =>
                            ref
                                    .read(dashboardSearchQueryProvider.notifier)
                                    .state =
                                val,
                        decoration: InputDecoration(
                          hintText: 'Search databases...',
                          prefixIcon: Icon(Icons.search, size: 20.r),
                          contentPadding: EdgeInsets.symmetric(vertical: 8.h),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: Icon(Icons.clear, size: 18.r),
                                  onPressed: () {
                                    _searchController.clear();
                                    ref
                                            .read(
                                              dashboardSearchQueryProvider
                                                  .notifier,
                                            )
                                            .state =
                                        '';
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  PopupMenuButton<DbSortType>(
                    icon: Icon(
                      Icons.sort,
                      color: AppTheme.primaryColor,
                      size: 24.r,
                    ),
                    tooltip: 'Sort list',
                    onSelected: (type) {
                      ref.read(dashboardSortTypeProvider.notifier).state = type;
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: DbSortType.lastOpened,
                        child: Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 18.r,
                              color: sortType == DbSortType.lastOpened
                                  ? AppTheme.primaryColor
                                  : null,
                            ),
                            SizedBox(width: 8.w),
                            const Text('Last Opened'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: DbSortType.created,
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              size: 18.r,
                              color: sortType == DbSortType.created
                                  ? AppTheme.primaryColor
                                  : null,
                            ),
                            SizedBox(width: 8.w),
                            const Text('Date Created'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: DbSortType.name,
                        child: Row(
                          children: [
                            Icon(
                              Icons.sort_by_alpha,
                              size: 18.r,
                              color: sortType == DbSortType.name
                                  ? AppTheme.primaryColor
                                  : null,
                            ),
                            SizedBox(width: 8.w),
                            const Text('Name'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: DbSortType.size,
                        child: Row(
                          children: [
                            Icon(
                              Icons.data_usage,
                              size: 18.r,
                              color: sortType == DbSortType.size
                                  ? AppTheme.primaryColor
                                  : null,
                            ),
                            SizedBox(width: 8.w),
                            const Text('File Size'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Databases List
            Expanded(
              child: recentDbs.isEmpty
                  ? _buildEmptyState(context, isDark)
                  : RefreshIndicator(
                      onRefresh: () => ref
                          .read(dashboardControllerProvider.notifier)
                          .refreshList(),
                      child: ListView.builder(
                        padding: EdgeInsets.symmetric(horizontal: 20.w),
                        itemCount: recentDbs.length,
                        itemBuilder: (context, index) {
                          final db = recentDbs[index];
                          return _buildDbCard(context, db, isDark)
                              .animate()
                              .fade(duration: 200.ms, delay: (index * 40).ms)
                              .slideY(
                                begin: 0.1,
                                end: 0,
                                duration: 250.ms,
                                curve: Curves.easeOut,
                              );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isDark) {
    return Container(
      padding: EdgeInsets.fromLTRB(24.w, 24.h, 24.w, 20.h),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : Colors.white,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28.r),
          bottomRight: Radius.circular(28.r),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'DB Lite',
                    style: GoogleFonts.dmSans(
                      fontSize: 24.sp,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  Text(
                    'SQLite Database Manager',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: isDark ? Colors.white38 : Colors.black38,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.palette_outlined),
                onPressed: () {
                  ThemeSettingsModal.show(context);
                },
              ),
            ],
          ),
          SizedBox(height: 24.h),

          // Quick Action Cards
          Row(
            children: [
              Expanded(
                child: _buildQuickActionCard(
                  context,
                  title: 'New DB',
                  subtitle: 'Create empty file',
                  icon: Icons.add_box,
                  gradient: AppTheme.primaryGradient,
                  onTap: () => CreateDbModal.show(context),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: _buildQuickActionCard(
                  context,
                  title: 'Open File',
                  subtitle: 'Pick existing DB',
                  icon: Icons.folder_open,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3B82F6), Color(0xFF60A5FA)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  onTap: () => _pickAndOpenDb(ref, context),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: _buildQuickActionCard(
                  context,
                  title: 'Import DB',
                  subtitle: 'Copy to app folder',
                  icon: Icons.file_download,
                  gradient: AppTheme.successGradient,
                  onTap: () => _pickAndImportDb(ref, context),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: _buildQuickActionCard(
                  context,
                  title: 'SQL Help',
                  subtitle: 'Offline documentation',
                  icon: Icons.menu_book,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFF59E0B), Color(0xFFFBBF24)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  onTap: () {
                    // Navigate to documentation
                    context.goToDocs();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Gradient gradient,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(12.r),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: gradient.colors.first.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8.r),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: 22.r),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13.sp,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(color: Colors.white70, fontSize: 9.sp),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDbCard(BuildContext context, RecentDbModel db, bool isDark) {
    final lastOpenedStr = DateFormat(
      'MMM dd, yyyy · HH:mm',
    ).format(db.lastOpenedAt);

    return Card(
      margin: EdgeInsets.only(bottom: 12.h),
      child: InkWell(
        onTap: () async {
          try {
            await ref
                .read(dashboardControllerProvider.notifier)
                .openDatabaseFile(db.path);
            if (context.mounted) {
              context.goToExplorer();
            }
          } catch (e) {
            if (context.mounted) {
              _showErrorDialog(context, e.toString());
            }
          }
        },
        borderRadius: BorderRadius.circular(16.r),
        child: Padding(
          padding: EdgeInsets.all(16.r),
          child: Row(
            children: [
              // DB Icon
              Container(
                width: 48.r,
                height: 48.r,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.storage,
                  color: AppTheme.primaryColor,
                  size: 24.r,
                ),
              ),
              SizedBox(width: 16.w),

              // Metadata
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            db.name,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (db.isPinned) ...[
                          SizedBox(width: 4.w),
                          Icon(
                            Icons.push_pin,
                            color: AppTheme.warningColor,
                            size: 14.r,
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      _formatFileSize(db.size),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 12.sp,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'Opened: $lastOpenedStr',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: isDark ? Colors.white38 : Colors.black38,
                        fontSize: 10.sp,
                      ),
                    ),
                  ],
                ),
              ),

              // Actions Options Menu
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, size: 20.r),
                onSelected: (value) {
                  switch (value) {
                    case 'pin':
                      ref
                          .read(dashboardControllerProvider.notifier)
                          .togglePin(db.path);
                      break;
                    case 'rename':
                      _showRenameDialog(context, db);
                      break;
                    case 'duplicate':
                      _showDuplicateDialog(context, db);
                      break;
                    case 'share':
                      Share.shareXFiles([
                        XFile(db.path),
                      ], text: 'SQLite database backup: ${db.name}');
                      break;
                    case 'remove':
                      ref
                          .read(dashboardControllerProvider.notifier)
                          .removeRecent(db.path);
                      break;
                    case 'delete':
                      _showDeleteConfirm(context, db);
                      break;
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'pin',
                    child: Row(
                      children: [
                        Icon(
                          db.isPinned ? Icons.pin_drop : Icons.push_pin,
                          size: 18.r,
                        ),
                        SizedBox(width: 8.w),
                        Text(db.isPinned ? 'Unpin' : 'Pin'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'rename',
                    child: Row(
                      children: [
                        Icon(Icons.edit, size: 18.r),
                        SizedBox(width: 8.w),
                        const Text('Rename'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'duplicate',
                    child: Row(
                      children: [
                        Icon(Icons.copy, size: 18.r),
                        SizedBox(width: 8.w),
                        const Text('Duplicate'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'share',
                    child: Row(
                      children: [
                        Icon(Icons.share, size: 18.r),
                        SizedBox(width: 8.w),
                        const Text('Export/Share'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'remove',
                    child: Row(
                      children: [
                        Icon(Icons.link_off, size: 18.r),
                        SizedBox(width: 8.w),
                        const Text('Remove from List'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_forever,
                          size: 18.r,
                          color: AppTheme.errorColor,
                        ),
                        SizedBox(width: 8.w),
                        const Text(
                          'Delete from Device',
                          style: TextStyle(color: AppTheme.errorColor),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isDark) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 40.w, vertical: 80.h),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(24.r),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.folder_off_outlined,
                size: 64.r,
                color: AppTheme.primaryColor.withValues(alpha: 0.5),
              ),
            ),
            SizedBox(height: 20.h),
            Text(
              'No Databases Found',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontSize: 18.sp),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8.h),
            Text(
              'Create a new database or select an existing SQLite file using the quick action buttons above to get started.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: isDark ? Colors.white38 : Colors.black38,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
