import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:dblite/theme/theme.dart';
import '../../routes/app_routes.dart';
import 'explorer_state.dart';

class ExplorerScreen extends ConsumerStatefulWidget {
  const ExplorerScreen({super.key});

  @override
  ConsumerState<ExplorerScreen> createState() => _ExplorerScreenState();
}

class _ExplorerScreenState extends ConsumerState<ExplorerScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // Dialogs
  Future<void> _showRenameTableDialog(
    BuildContext context,
    String oldName,
  ) async {
    final controller = TextEditingController(text: oldName);
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename Table'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            decoration: const InputDecoration(labelText: 'New Table Name'),
            validator: (value) {
              if (value == null || value.trim().isEmpty) return 'Enter a name';
              if (RegExp(r'\s').hasMatch(value)) return 'Spaces not allowed';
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
                    .read(explorerProvider.notifier)
                    .renameTable(oldName, controller.text.trim());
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

  Future<void> _showDropConfirm(
    BuildContext context,
    String name,
    String type,
    VoidCallback onConfirm,
  ) async {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Drop $type?'),
        content: Text(
          'Are you sure you want to permanently drop the $type "$name"? All containing data will be lost forever.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: Text('Drop $type'),
          ),
        ],
      ),
    );

    if (proceed == true) {
      try {
        onConfirm();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Dropped $type "$name"'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: $e'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    }
  }

  // Show Raw SQL in a dialog
  void _showSqlDialog(BuildContext context, String title, String sql) {
    showDialog(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          title: Text('$title Schema SQL'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Container(
                padding: EdgeInsets.all(12.r),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF020617)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(
                    color: isDark ? Colors.white10 : Colors.black12,
                  ),
                ),
                child: Text(
                  sql.isEmpty ? '-- SQL Schema not available --' : sql,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12.sp,
                    color: isDark ? Colors.greenAccent : Colors.indigo,
                  ),
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = ref.watch(explorerProvider);

    // Apply Search Filter locally
    final filteredTables = state.tables
        .where((t) => t.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
    final filteredViews = state.views
        .where((v) => v.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
    final filteredIndexes = state.indexes
        .where(
          (i) =>
              i['name']!.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              i['table']!.toLowerCase().contains(_searchQuery.toLowerCase()),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Database Explorer'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryColor,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: isDark ? Colors.white60 : Colors.black54,
          labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.sp),
          tabs: [
            Tab(text: 'Tables (${filteredTables.length})'),
            Tab(text: 'Views (${filteredViews.length})'),
            Tab(text: 'Indexes (${filteredIndexes.length})'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Go to SQL Workspace
          context.goToWorkspace();
        },
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        tooltip: 'SQL Workspace',
        child: const Icon(Icons.code),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Bar
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
              child: SizedBox(
                height: 44.h,
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'Search schema objects...',
                    prefixIcon: Icon(Icons.search, size: 20.r),
                    contentPadding: EdgeInsets.symmetric(vertical: 8.h),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear, size: 18.r),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                  ),
                ),
              ),
            ),

            // Content
            Expanded(
              child: state.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: () =>
                          ref.read(explorerProvider.notifier).refreshSchema(),
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildTablesTab(filteredTables, state, isDark),
                          _buildViewsTab(filteredViews, state, isDark),
                          _buildIndexesTab(filteredIndexes, state, isDark),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTablesTab(
    List<String> tables,
    ExplorerState state,
    bool isDark,
  ) {
    if (tables.isEmpty) {
      return _buildEmptyTabState(
        'No Tables Found',
        Icons.table_chart_outlined,
        isDark,
      );
    }

    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      itemCount: tables.length,
      itemBuilder: (context, index) {
        final table = tables[index];
        final recordCount = state.tableCounts[table] ?? 0;
        final sqlSchema = state.objectSqls[table] ?? '';

        return Card(
          margin: EdgeInsets.only(bottom: 10.h),
          child: InkWell(
            onTap: () {
              context.goToTableDetail(table);
            },
            borderRadius: BorderRadius.circular(16.r),
            child: ListTile(
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16.w,
                vertical: 4.h,
              ),
              leading: Container(
                padding: EdgeInsets.all(8.r),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.table_chart,
                  color: AppTheme.primaryColor,
                  size: 20.r,
                ),
              ),
              title: Text(
                table,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '$recordCount rows',
                style: TextStyle(
                  fontSize: 12.sp,
                  color: isDark ? Colors.white38 : Colors.black54,
                ),
              ),
              trailing: PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                onSelected: (val) {
                  switch (val) {
                    case 'sql':
                      _showSqlDialog(context, table, sqlSchema);
                      break;
                    case 'rename':
                      _showRenameTableDialog(context, table);
                      break;
                    case 'drop':
                      _showDropConfirm(context, table, 'Table', () {
                        ref.read(explorerProvider.notifier).dropTable(table);
                      });
                      break;
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'sql',
                    child: Row(
                      children: [
                        Icon(Icons.code, size: 18),
                        SizedBox(width: 8),
                        Text('Show SQL'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'rename',
                    child: Row(
                      children: [
                        Icon(Icons.edit, size: 18),
                        SizedBox(width: 8),
                        Text('Rename Table'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'drop',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_forever,
                          size: 18,
                          color: AppTheme.errorColor,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Drop Table',
                          style: TextStyle(color: AppTheme.errorColor),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildViewsTab(List<String> views, ExplorerState state, bool isDark) {
    if (views.isEmpty) {
      return _buildEmptyTabState(
        'No Views Found',
        Icons.dashboard_outlined,
        isDark,
      );
    }

    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      itemCount: views.length,
      itemBuilder: (context, index) {
        final view = views[index];
        final sqlSchema = state.objectSqls[view] ?? '';

        return Card(
          margin: EdgeInsets.only(bottom: 10.h),
          child: ListTile(
            contentPadding: EdgeInsets.symmetric(
              horizontal: 16.w,
              vertical: 4.h,
            ),
            leading: Container(
              padding: EdgeInsets.all(8.r),
              decoration: BoxDecoration(
                color: Colors.purple.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.dashboard,
                color: Colors.purple,
                size: 20,
              ),
            ),
            title: Text(
              view,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'Virtual Table',
              style: TextStyle(
                fontSize: 11.sp,
                color: isDark ? Colors.white38 : Colors.black54,
              ),
            ),
            trailing: PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (val) {
                switch (val) {
                  case 'sql':
                    _showSqlDialog(context, view, sqlSchema);
                    break;
                  case 'drop':
                    _showDropConfirm(context, view, 'View', () {
                      ref.read(explorerProvider.notifier).dropView(view);
                    });
                    break;
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'sql',
                  child: Row(
                    children: [
                      Icon(Icons.code, size: 18),
                      SizedBox(width: 8),
                      Text('Show SQL'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'drop',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_forever,
                        size: 18,
                        color: AppTheme.errorColor,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Drop View',
                        style: TextStyle(color: AppTheme.errorColor),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildIndexesTab(
    List<Map<String, String>> indexes,
    ExplorerState state,
    bool isDark,
  ) {
    if (indexes.isEmpty) {
      return _buildEmptyTabState(
        'No Indexes Found',
        Icons.tag_outlined,
        isDark,
      );
    }

    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      itemCount: indexes.length,
      itemBuilder: (context, index) {
        final idx = indexes[index];
        final name = idx['name']!;
        final table = idx['table']!;
        final sqlSchema = state.objectSqls[name] ?? '';

        return Card(
          margin: EdgeInsets.only(bottom: 10.h),
          child: ListTile(
            contentPadding: EdgeInsets.symmetric(
              horizontal: 16.w,
              vertical: 4.h,
            ),
            leading: Container(
              padding: EdgeInsets.all(8.r),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.tag, color: Colors.amber, size: 20),
            ),
            title: Text(
              name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'Indexed Table: $table',
              style: TextStyle(
                fontSize: 11.sp,
                color: isDark ? Colors.white38 : Colors.black54,
              ),
            ),
            trailing: PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (val) {
                switch (val) {
                  case 'sql':
                    _showSqlDialog(context, name, sqlSchema);
                    break;
                  case 'drop':
                    _showDropConfirm(context, name, 'Index', () {
                      ref.read(explorerProvider.notifier).dropIndex(name);
                    });
                    break;
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'sql',
                  child: Row(
                    children: [
                      Icon(Icons.code, size: 18),
                      SizedBox(width: 8),
                      Text('Show SQL'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'drop',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_forever,
                        size: 18,
                        color: AppTheme.errorColor,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Drop Index',
                        style: TextStyle(color: AppTheme.errorColor),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyTabState(String title, IconData icon, bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 48.r,
            color: isDark ? Colors.white24 : Colors.black12,
          ),
          SizedBox(height: 12.h),
          Text(
            title,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white38 : Colors.black38,
            ),
          ),
        ],
      ),
    );
  }
}
