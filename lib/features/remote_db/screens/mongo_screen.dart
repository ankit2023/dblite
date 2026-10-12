import 'dart:async';
import 'dart:convert';
import 'package:dblite/config/theme/app_colors.dart';
import 'package:dblite/core/database/database_engine.dart';
import 'package:dblite/core/services/ad_service.dart';
import 'package:dblite/core/utils/my_toast.dart';
import 'package:dblite/core/widgets/banner_ad_widget.dart';
import 'package:dblite/features/remote_db/models/remote_db_state.dart';
import 'package:dblite/features/remote_db/providers/remote_db_provider.dart';
import 'package:dblite/features/remote_db/widgets/mongo_code_editor.dart';
import 'package:dblite/features/remote_db/screens/mongo_document_editor_screen.dart';
import 'package:dblite/features/remote_db/widgets/mongo_create_collection_sheet.dart';
import 'package:dblite/features/sqlite/widgets/delete_confirmation_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

enum MongoViewMode { card, tree, table }

class MongoScreen extends ConsumerStatefulWidget {
  const MongoScreen({super.key});

  @override
  ConsumerState<MongoScreen> createState() => _MongoScreenState();
}

class _MongoScreenState extends ConsumerState<MongoScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _queryEditorController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _searchDebounceTimer;

  static const Color mongoGreen = Color(0xFF13AA52);

  MongoViewMode _viewMode = MongoViewMode.card;
  bool _isExecutingMongoCommand = false;
  UniversalQueryResult? _lastCommandResult;

  late final RemoteDbNotifier _remoteDbNotifier;

  @override
  void initState() {
    super.initState();
    AdService.trackEditorOpen();
    _tabController = TabController(length: 3, vsync: this);
    _remoteDbNotifier = ref.read(remoteDbProvider.notifier);
    _queryEditorController.text = '{\n  "ping": 1\n}';
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchDebounceTimer?.cancel();
    _searchController.dispose();
    _queryEditorController.dispose();
    _scrollController.dispose();
    _remoteDbNotifier.disconnect();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        ref.read(remoteDbProvider.notifier).loadData(searchQuery: query.trim());
      }
    });
  }

  void _copyJson(Map<String, dynamic> doc) {
    try {
      final jsonStr = const JsonEncoder.withIndent(
        '  ',
        _jsonToEncodable,
      ).convert(doc);
      Clipboard.setData(ClipboardData(text: jsonStr));
      MyToast.success("Copied document JSON to clipboard");
    } catch (_) {
      MyToast.error("Failed to copy JSON");
    }
  }

  static Object? _jsonToEncodable(Object? nonEncodable) {
    return nonEncodable.toString();
  }

  void _confirmDeleteDoc(String collName, Map<String, dynamic> doc) {
    final id = doc['_id'];
    final selector = id != null
        ? jsonEncode({'_id': id.toString()})
        : jsonEncode(doc);

    DeleteConfirmationSheet.show(
      context,
      title: "Delete Document?",
      message:
          "Are you sure you want to delete this document from \"$collName\"? This action cannot be undone.",
      confirmText: "Delete Document",
      onConfirm: () async {
        final ok = await ref
            .read(remoteDbProvider.notifier)
            .deleteRecord(selector);
        if (ok) {
          MyToast.success("Document deleted");
        }
      },
    );
  }

  Future<void> _openEditModal(String collName, Map<String, dynamic> doc) async {
    final id = doc['_id'];
    final selector = id != null
        ? jsonEncode({'_id': id.toString()})
        : jsonEncode(doc);

    final ok = await MongoDocumentEditorScreen.push(
      context,
      collectionName: collName,
      initialDocument: doc,
      isEdit: true,
      onSave: (values) =>
          ref.read(remoteDbProvider.notifier).updateRecord(values, selector),
    );
    if (ok == true && mounted) {
      ref.read(remoteDbProvider.notifier).loadData();
    }
  }

  Future<void> _openCreateDocModal(String collName) async {
    final ok = await MongoDocumentEditorScreen.push(
      context,
      collectionName: collName,
      onSave: (doc) => ref.read(remoteDbProvider.notifier).insertRecord(doc),
    );
    if (ok == true && mounted) {
      ref.read(remoteDbProvider.notifier).loadData();
    }
  }

  void _showCreateCollectionSheet() {
    MongoCreateCollectionSheet.show(context);
  }

  Widget _buildDocPopupMenu({
    required Map<String, dynamic> doc,
    required String collName,
  }) {
    return Theme(
      data: Theme.of(context).copyWith(visualDensity: VisualDensity.compact),
      child: PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert_rounded, size: 18),
        tooltip: "Options",
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
        onSelected: (val) {
          if (val == 'copy') {
            _copyJson(doc);
          } else if (val == 'edit') {
            _openEditModal(collName, doc);
          } else if (val == 'delete') {
            _confirmDeleteDoc(collName, doc);
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: 'copy',
            height: 36.h,
            child: Row(
              children: [
                const Icon(Icons.copy_rounded, size: 16),
                Gap(10.w),
                Text("Copy JSON", style: GoogleFonts.outfit(fontSize: 13.sp)),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'edit',
            height: 36.h,
            child: Row(
              children: [
                const Icon(
                  Icons.edit_outlined,
                  size: 16,
                  color: Colors.blueAccent,
                ),
                Gap(10.w),
                Text(
                  "Edit Document",
                  style: GoogleFonts.outfit(fontSize: 13.sp),
                ),
              ],
            ),
          ),
          const PopupMenuDivider(),
          PopupMenuItem(
            value: 'delete',
            height: 36.h,
            child: Row(
              children: [
                const Icon(
                  Icons.delete_outline_rounded,
                  size: 16,
                  color: Colors.redAccent,
                ),
                Gap(10.w),
                Text(
                  "Delete Document",
                  style: GoogleFonts.outfit(
                    fontSize: 13.sp,
                    color: Colors.redAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDropCollection(String collName) {
    DeleteConfirmationSheet.show(
      context,
      title: "Drop Collection \"$collName\"?",
      message:
          "All documents inside \"$collName\" will be permanently deleted. This action cannot be undone.",
      confirmText: "Drop Collection",
      onConfirm: () async {
        await ref.read(remoteDbProvider.notifier).dropCollection(collName);
      },
    );
  }

  Future<void> _executeEditorCommand() async {
    final raw = _queryEditorController.text.trim();
    if (raw.isEmpty) {
      MyToast.info("Please enter a MongoDB JSON command");
      return;
    }

    setState(() {
      _isExecutingMongoCommand = true;
      _lastCommandResult = null;
    });

    try {
      final res = await ref.read(remoteDbProvider.notifier).executeQuery(raw);
      if (mounted) {
        setState(() {
          _isExecutingMongoCommand = false;
          _lastCommandResult = res;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isExecutingMongoCommand = false;
          _lastCommandResult = UniversalQueryResult(error: e.toString());
        });
      }
    }
  }

  void _formatEditorJson() {
    try {
      final decoded = jsonDecode(_queryEditorController.text);
      final formatted = const JsonEncoder.withIndent('  ').convert(decoded);
      setState(() {
        _queryEditorController.text = formatted;
      });
      MyToast.success("JSON Formatted");
    } catch (_) {
      MyToast.error("Invalid JSON syntax cannot be formatted");
    }
  }

  void _setTemplate(String template) {
    setState(() {
      _queryEditorController.text = template;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final state = ref.watch(remoteDbProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: isDark
            ? AppColors.darkBackground
            : AppColors.lightBackground,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () {
              ref.read(remoteDbProvider.notifier).disconnect();
              Navigator.of(context).pop();
            },
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      state.config?.name ?? "MongoDB Studio",
                      style: GoogleFonts.outfit(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Gap(8.w),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 6.w,
                      vertical: 2.h,
                    ),
                    decoration: BoxDecoration(
                      color: mongoGreen.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                    child: Text(
                      "NoSQL Mongo",
                      style: GoogleFonts.outfit(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w700,
                        color: mongoGreen,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                "${state.config?.host ?? 'cluster'}:${state.config?.port ?? 27017} • db: ${state.config?.databaseName.isNotEmpty == true ? state.config!.databaseName : 'admin'}",
                style: GoogleFonts.outfit(
                  fontSize: 11.sp,
                  color: isDark ? Colors.white60 : Colors.black54,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: "Refresh Data",
              onPressed: () => ref.read(remoteDbProvider.notifier).loadData(),
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: mongoGreen,
            indicatorWeight: 3,
            labelColor: mongoGreen,
            unselectedLabelColor: isDark ? Colors.grey[400] : Colors.grey[600],
            labelStyle: GoogleFonts.outfit(
              fontSize: 13.sp,
              fontWeight: FontWeight.w700,
            ),
            unselectedLabelStyle: GoogleFonts.outfit(
              fontSize: 13.sp,
              fontWeight: FontWeight.w500,
            ),
            tabs: const [
              Tab(
                icon: Icon(Icons.article_outlined, size: 20),
                text: "Documents",
              ),
              Tab(
                icon: Icon(Icons.terminal_rounded, size: 20),
                text: "Query Editor",
              ),
              Tab(
                icon: Icon(Icons.folder_copy_outlined, size: 20),
                text: "Collections",
              ),
            ],
          ),
        ),
        body: state.isConnecting
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: mongoGreen),
                    Gap(16),
                    Text(
                      "Connecting to MongoDB...",
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              )
            : state.error != null && !state.isConnected
            ? _buildErrorScreen(state, isDark)
            : TabBarView(
                controller: _tabController,
                children: [
                  // Tab 1: Documents Explorer
                  _buildDocumentsTab(context, state, isDark),
                  // Tab 2: Dedicated MongoDB NoSQL Query Editor
                  _buildQueryEditorTab(context, state, isDark),
                  // Tab 3: Collections Overview & Manager
                  _buildCollectionsTab(context, state, isDark),
                ],
              ),
        bottomNavigationBar: const BannerAdWidget(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ERROR & ATLAS WHITELIST HELPER SCREEN
  // ---------------------------------------------------------------------------
  Widget _buildErrorScreen(RemoteDbState state, bool isDark) {
    final isAtlasIpError =
        state.error != null &&
        (state.error!.contains("TLSV1_ALERT_INTERNAL_ERROR") ||
            state.error!.contains("Network Access") ||
            state.error!.contains("HandshakeException"));

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(24.r),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isAtlasIpError
                  ? Icons.shield_outlined
                  : Icons.error_outline_rounded,
              size: 54.sp,
              color: isAtlasIpError ? mongoGreen : Colors.redAccent,
            ),
            Gap(16.h),
            Text(
              isAtlasIpError
                  ? "MongoDB Atlas IP Whitelist Required"
                  : "MongoDB Connection Error",
              style: GoogleFonts.outfit(
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            Gap(12.h),
            Container(
              padding: EdgeInsets.all(14.r),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E293B)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF334155)
                      : const Color(0xFFCBD5E1),
                ),
              ),
              child: Text(
                state.error!,
                style: GoogleFonts.firaCode(
                  fontSize: 11.5.sp,
                  color: isDark ? Colors.grey[200] : Colors.grey[800],
                  height: 1.4,
                ),
              ),
            ),
            Gap(20.h),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: mongoGreen,
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
              ),
              onPressed: () {
                if (state.config != null) {
                  ref
                      .read(remoteDbProvider.notifier)
                      .connectAndOpen(state.config!);
                }
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text("Retry Connection"),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 1: DOCUMENTS EXPLORER
  // ---------------------------------------------------------------------------
  Widget _buildDocumentsTab(
    BuildContext context,
    RemoteDbState state,
    bool isDark,
  ) {
    return Column(
      children: [
        // Collection Horizontal Selector Bar
        _buildCollectionSelector(context, state, isDark),

        // Search & Mode Controls Bar
        _buildControlsBar(context, state, isDark),

        // Main Documents Area
        Expanded(child: _buildDocumentsContent(context, state, isDark)),

        // Pagination Bar
        _buildPaginationBar(context, state, isDark),
      ],
    );
  }

  Widget _buildCollectionSelector(
    BuildContext context,
    RemoteDbState state,
    bool isDark,
  ) {
    return Container(
      height: 52.h,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131B2E) : const Color(0xFFF8FAFC),
        border: Border(
          bottom: BorderSide(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
          ),
        ),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        itemCount: state.tablesOrCollections.length + 1,
        separatorBuilder: (_, _) => Gap(8.w),
        itemBuilder: (context, index) {
          if (index == state.tablesOrCollections.length) {
            return ActionChip(
              avatar: const Icon(
                Icons.add_rounded,
                size: 16,
                color: mongoGreen,
              ),
              label: Text(
                "New Collection",
                style: GoogleFonts.outfit(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: mongoGreen,
                ),
              ),
              backgroundColor: isDark
                  ? const Color(0xFF1E293B)
                  : const Color(0xFFE2E8F0),
              onPressed: _showCreateCollectionSheet,
            );
          }

          final coll = state.tablesOrCollections[index];
          final isSelected = state.activeTableOrCollection == coll;

          return ChoiceChip(
            label: Text(coll),
            showCheckmark: false,
            selected: isSelected,
            labelStyle: GoogleFonts.outfit(
              fontSize: 12.sp,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected
                  ? Colors.white
                  : (isDark ? Colors.grey[300] : Colors.grey[700]),
            ),
            selectedColor: mongoGreen,
            backgroundColor: isDark
                ? const Color(0xFF1E293B)
                : const Color(0xFFE2E8F0),
            padding: EdgeInsets.symmetric(horizontal: 4.w),
            onSelected: (val) {
              if (val) {
                ref
                    .read(remoteDbProvider.notifier)
                    .selectTableOrCollection(coll);
              }
            },
          );
        },
      ),
    );
  }

  Widget _buildControlsBar(
    BuildContext context,
    RemoteDbState state,
    bool isDark,
  ) {
    final count = state.activeTableRowCount;

    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 8.h),
      child: Row(
        children: [
          // Search Field
          Expanded(
            child: Container(
              height: 38.h,
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E293B)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF334155)
                      : const Color(0xFFCBD5E1),
                ),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                style: GoogleFonts.outfit(fontSize: 13.sp),
                decoration: InputDecoration(
                  hintText: "Filter documents...",
                  hintStyle: GoogleFonts.outfit(
                    fontSize: 12.sp,
                    color: Colors.grey,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: Colors.grey,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 16),
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged("");
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 8.h),
                ),
              ),
            ),
          ),
          Gap(8.w),

          // Total Docs Badge
          if (count != null)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E293B)
                    : const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Text(
                "$count docs",
                style: GoogleFonts.outfit(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.grey[300] : Colors.grey[700],
                ),
              ),
            ),
          Gap(8.w),

          // View Mode Selector (Card / Tree / Table)
          PopupMenuButton<MongoViewMode>(
            icon: Icon(
              _viewMode == MongoViewMode.card
                  ? Icons.view_agenda_outlined
                  : _viewMode == MongoViewMode.tree
                  ? Icons.account_tree_outlined
                  : Icons.table_chart_outlined,
              size: 20.sp,
              color: mongoGreen,
            ),
            tooltip: "Change View Mode",
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.r),
            ),
            onSelected: (mode) => setState(() => _viewMode = mode),
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: MongoViewMode.card,
                child: Row(
                  children: [
                    Icon(Icons.view_agenda_outlined, size: 18),
                    Gap(8),
                    Text("JSON Cards"),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: MongoViewMode.tree,
                child: Row(
                  children: [
                    Icon(Icons.account_tree_outlined, size: 18),
                    Gap(8),
                    Text("Field Tree View"),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: MongoViewMode.table,
                child: Row(
                  children: [
                    Icon(Icons.table_chart_outlined, size: 18),
                    Gap(8),
                    Text("Table Grid View"),
                  ],
                ),
              ),
            ],
          ),
          Gap(4.w),

          // Add Document Button
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: mongoGreen,
              padding: EdgeInsets.symmetric(horizontal: 10.w),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
            onPressed: state.activeTableOrCollection == null
                ? null
                : () => _openCreateDocModal(state.activeTableOrCollection!),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text("Doc"),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentsContent(
    BuildContext context,
    RemoteDbState state,
    bool isDark,
  ) {
    if (state.isLoadingData) {
      return const Center(child: CircularProgressIndicator(color: mongoGreen));
    }

    if (state.rows.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.description_outlined, size: 48.sp, color: Colors.grey),
            Gap(12.h),
            Text(
              state.activeTableOrCollection == null
                  ? "Select a collection to view documents"
                  : "No documents found in this collection",
              style: GoogleFonts.outfit(
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
            Gap(14.h),
            if (state.activeTableOrCollection != null)
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: mongoGreen),
                onPressed: () =>
                    _openCreateDocModal(state.activeTableOrCollection!),
                icon: const Icon(Icons.add_rounded),
                label: const Text("Insert First Document"),
              ),
          ],
        ),
      );
    }

    switch (_viewMode) {
      case MongoViewMode.card:
        return _buildCardView(context, state, isDark);
      case MongoViewMode.tree:
        return _buildTreeView(context, state, isDark);
      case MongoViewMode.table:
        return _buildTableView(context, state, isDark);
    }
  }

  // 1. JSON Cards View
  Widget _buildCardView(
    BuildContext context,
    RemoteDbState state,
    bool isDark,
  ) {
    return ListView.separated(
      controller: _scrollController,
      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 16.h),
      itemCount: state.rows.length,
      separatorBuilder: (_, _) => Gap(12.h),
      itemBuilder: (context, index) {
        final doc = state.rows[index];
        final idStr =
            doc['_id']?.toString() ?? 'Doc #${state.offset + index + 1}';
        final jsonText = const JsonEncoder.withIndent(
          '  ',
          _jsonToEncodable,
        ).convert(doc);

        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF131B2E) : Colors.white,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Bar
              Container(
                padding: EdgeInsets.fromLTRB(12.w, 9.h, 0, 8.h),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E293B)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(14.r),
                  ),
                  border: Border(
                    bottom: BorderSide(
                      color: isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 6.w,
                        vertical: 2.h,
                      ),
                      decoration: BoxDecoration(
                        color: mongoGreen.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                      child: Text(
                        "#${state.offset + index + 1}",
                        style: GoogleFonts.firaCode(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w700,
                          color: mongoGreen,
                        ),
                      ),
                    ),
                    Gap(8.w),
                    Expanded(
                      child: Text(
                        idStr,
                        style: GoogleFonts.firaCode(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.grey[300] : Colors.grey[700],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    _buildDocPopupMenu(
                      doc: doc,
                      collName: state.activeTableOrCollection ?? "Collection",
                    ),
                  ],
                ),
              ),

              // JSON Content
              Padding(
                padding: EdgeInsets.all(12.r),
                child: SelectableText(
                  jsonText,
                  style: GoogleFonts.firaCode(
                    fontSize: 12.sp,
                    height: 1.4,
                    color: isDark
                        ? const Color(0xFFE2E8F0)
                        : const Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // 2. Field Tree View
  Widget _buildTreeView(
    BuildContext context,
    RemoteDbState state,
    bool isDark,
  ) {
    return ListView.separated(
      controller: _scrollController,
      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 16.h),
      itemCount: state.rows.length,
      separatorBuilder: (_, _) => Gap(12.h),
      itemBuilder: (context, index) {
        final doc = state.rows[index];
        final idStr =
            doc['_id']?.toString() ?? 'Doc #${state.offset + index + 1}';

        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF131B2E) : Colors.white,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                color: isDark
                    ? const Color(0xFF1E293B)
                    : const Color(0xFFF8FAFC),
                child: Row(
                  children: [
                    Text(
                      "#${state.offset + index + 1} $idStr",
                      style: GoogleFonts.firaCode(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.bold,
                        color: mongoGreen,
                      ),
                    ),
                    const Spacer(),
                    _buildDocPopupMenu(
                      doc: doc,
                      collName: state.activeTableOrCollection ?? "Collection",
                    ),
                  ],
                ),
              ),
              // Field rows
              Padding(
                padding: EdgeInsets.all(12.r),
                child: Column(
                  children: doc.entries.map((entry) {
                    final type = _getBsonTypeLabel(entry.value);
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 4.h),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 5.w,
                              vertical: 1.h,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blueGrey.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(4.r),
                            ),
                            child: Text(
                              type,
                              style: GoogleFonts.firaCode(
                                fontSize: 9.sp,
                                fontWeight: FontWeight.w600,
                                color: Colors.blueGrey,
                              ),
                            ),
                          ),
                          Gap(8.w),
                          SizedBox(
                            width: 100.w,
                            child: Text(
                              entry.key,
                              style: GoogleFonts.firaCode(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? Colors.grey[300]
                                    : Colors.grey[800],
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Gap(8.w),
                          Expanded(
                            child: SelectableText(
                              entry.value.toString(),
                              style: GoogleFonts.firaCode(
                                fontSize: 11.sp,
                                color: isDark
                                    ? Colors.grey[400]
                                    : Colors.grey[700],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // 3. Table Grid View
  Widget _buildTableView(
    BuildContext context,
    RemoteDbState state,
    bool isDark,
  ) {
    final columns = state.columns;
    if (columns.isEmpty) {
      return const Center(child: Text("No field headers available"));
    }

    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      controller: _scrollController,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(
            isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
          ),
          columns: columns
              .map(
                (col) => DataColumn(
                  label: Text(
                    col,
                    style: GoogleFonts.firaCode(
                      fontWeight: FontWeight.bold,
                      fontSize: 12.sp,
                      color: mongoGreen,
                    ),
                  ),
                ),
              )
              .toList(),
          rows: state.rows.map((row) {
            return DataRow(
              cells: columns.map((col) {
                final val = row[col];
                return DataCell(
                  SelectableText(
                    val == null ? "null" : val.toString(),
                    style: GoogleFonts.firaCode(fontSize: 11.sp),
                  ),
                );
              }).toList(),
            );
          }).toList(),
        ),
      ),
    );
  }

  String _getBsonTypeLabel(dynamic val) {
    if (val == null) return "Null";
    if (val is bool) return "Bool";
    if (val is int) return "Int";
    if (val is double) return "Double";
    if (val is String) {
      if (val.startsWith("ObjectId(")) return "ObjectId";
      return "String";
    }
    if (val is List) return "Array";
    if (val is Map) return "Object";
    return "Value";
  }

  Widget _buildPaginationBar(
    BuildContext context,
    RemoteDbState state,
    bool isDark,
  ) {
    final start = state.rows.isEmpty ? 0 : state.offset + 1;
    final end = state.offset + state.rows.length;
    final canPrev = state.offset > 0;
    final canNext = state.rows.length >= state.limit;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131B2E) : const Color(0xFFF8FAFC),
        border: Border(
          top: BorderSide(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
          ),
        ),
      ),
      child: Row(
        children: [
          Text(
            "Showing $start - $end",
            style: GoogleFonts.outfit(
              fontSize: 12.sp,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: canPrev
                ? () {
                    final prevOffset = (state.offset - state.limit).clamp(
                      0,
                      999999,
                    );
                    ref
                        .read(remoteDbProvider.notifier)
                        .loadData(offset: prevOffset);
                  }
                : null,
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: canNext
                ? () {
                    final nextOffset = state.offset + state.limit;
                    ref
                        .read(remoteDbProvider.notifier)
                        .loadData(offset: nextOffset);
                  }
                : null,
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 2: DEDICATED MONGODB QUERY & COMMAND EDITOR
  // ---------------------------------------------------------------------------
  Widget _buildQueryEditorTab(
    BuildContext context,
    RemoteDbState state,
    bool isDark,
  ) {
    final activeColl = state.activeTableOrCollection ?? "users";

    return SingleChildScrollView(
      padding: EdgeInsets.all(16.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header / Instructions
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(6.r),
                decoration: BoxDecoration(
                  color: mongoGreen.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: const Icon(
                  Icons.terminal_rounded,
                  color: mongoGreen,
                  size: 20,
                ),
              ),
              Gap(10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "MongoDB Command Editor",
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        fontSize: 15.sp,
                      ),
                    ),
                    Text(
                      "Run JSON commands, filter collections, or run aggregation pipelines",
                      style: GoogleFonts.outfit(
                        fontSize: 11.5.sp,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Gap(12.h),

          // Template Quick Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _templateChip(
                  "Find All",
                  '{\n  "find": "$activeColl",\n  "limit": 20\n}',
                ),
                Gap(8.w),
                _templateChip(
                  "Filter",
                  '{\n  "find": "$activeColl",\n  "filter": {\n    "status": "active"\n  },\n  "limit": 20\n}',
                ),
                Gap(8.w),
                _templateChip("Count", '{\n  "count": "$activeColl"\n}'),
                Gap(8.w),
                _templateChip("Ping", '{\n  "ping": 1\n}'),
                Gap(8.w),
                _templateChip(
                  "Aggregate",
                  '{\n  "aggregate": "$activeColl",\n  "pipeline": [\n    { "\$match": {} },\n    { "\$limit": 10 }\n  ],\n  "cursor": {}\n}',
                ),
              ],
            ),
          ),
          Gap(12.h),

          // Code Input Area with Line Numbers & Auto-Indent
          MongoCodeEditor(
            controller: _queryEditorController,
            minLines: 8,
            maxLines: 16,
            hintText: '{\n  "find": "$activeColl"\n}',
            onFormat: _formatEditorJson,
          ),
          Gap(12.h),

          // Run Button
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: mongoGreen,
              padding: EdgeInsets.symmetric(vertical: 12.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
            onPressed: _isExecutingMongoCommand ? null : _executeEditorCommand,
            icon: _isExecutingMongoCommand
                ? SizedBox(
                    width: 18.r,
                    height: 18.r,
                    child: const CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.play_arrow_rounded),
            label: Text(
              _isExecutingMongoCommand
                  ? "Executing Command..."
                  : "Run Mongo Command",
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.bold,
                fontSize: 14.sp,
              ),
            ),
          ),
          Gap(16.h),

          // Command Results View
          if (_lastCommandResult != null)
            _buildCommandResultView(_lastCommandResult!, isDark),
        ],
      ),
    );
  }

  Widget _templateChip(String label, String template) {
    return ActionChip(
      label: Text(
        label,
        style: GoogleFonts.outfit(fontSize: 11.sp, fontWeight: FontWeight.w600),
      ),
      backgroundColor: mongoGreen.withValues(alpha: 0.1),
      side: const BorderSide(color: mongoGreen, width: 0.8),
      onPressed: () => _setTemplate(template),
    );
  }

  Widget _buildCommandResultView(UniversalQueryResult res, bool isDark) {
    final hasErr = res.hasError;
    final jsonStr = res.hasError
        ? res.error!
        : const JsonEncoder.withIndent(
            '  ',
            _jsonToEncodable,
          ).convert(res.rows.length == 1 ? res.rows.first : res.rows);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: hasErr ? Colors.redAccent : mongoGreen.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Result Header
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: hasErr
                  ? Colors.redAccent.withValues(alpha: 0.15)
                  : mongoGreen.withValues(alpha: 0.15),
              borderRadius: BorderRadius.vertical(top: Radius.circular(14.r)),
            ),
            child: Row(
              children: [
                Icon(
                  hasErr
                      ? Icons.error_outline_rounded
                      : Icons.check_circle_outline_rounded,
                  color: hasErr ? Colors.redAccent : mongoGreen,
                  size: 18,
                ),
                Gap(8.w),
                Text(
                  hasErr ? "Execution Error" : "Command Result",
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.sp,
                    color: hasErr ? Colors.redAccent : mongoGreen,
                  ),
                ),
                const Spacer(),
                Text(
                  "${res.executionTimeMs} ms",
                  style: GoogleFonts.firaCode(
                    fontSize: 11.sp,
                    color: Colors.grey,
                  ),
                ),
                Gap(10.w),
                IconButton(
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  tooltip: "Copy Result",
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: jsonStr));
                    MyToast.success("Copied result JSON");
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.all(12.r),
            child: SelectableText(
              jsonStr,
              style: GoogleFonts.firaCode(
                fontSize: 11.5.sp,
                color: hasErr
                    ? Colors.redAccent
                    : (isDark ? Colors.grey[200] : Colors.grey[800]),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 3: COLLECTIONS OVERVIEW & MANAGER
  // ---------------------------------------------------------------------------
  Widget _buildCollectionsTab(
    BuildContext context,
    RemoteDbState state,
    bool isDark,
  ) {
    final collections = state.tablesOrCollections;

    if (collections.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.folder_off_outlined, size: 48.sp, color: Colors.grey),
            Gap(12.h),
            Text(
              "No collections in database",
              style: GoogleFonts.outfit(fontSize: 14.sp, color: Colors.grey),
            ),
            Gap(16.h),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: mongoGreen),
              onPressed: _showCreateCollectionSheet,
              icon: const Icon(Icons.add_rounded),
              label: const Text("Create Collection"),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: mongoGreen,
        icon: const Icon(Icons.add_rounded),
        label: const Text("New Collection"),
        onPressed: _showCreateCollectionSheet,
      ),
      body: ListView.separated(
        padding: EdgeInsets.all(16.r),
        itemCount: collections.length,
        separatorBuilder: (_, _) => Gap(10.h),
        itemBuilder: (context, index) {
          final coll = collections[index];
          final isSelected = state.activeTableOrCollection == coll;

          return Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF131B2E) : Colors.white,
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(
                color: isSelected
                    ? mongoGreen
                    : (isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFE2E8F0)),
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: ListTile(
              contentPadding: EdgeInsets.fromLTRB(16.w, 4.h, 8.w, 4.h),
              leading: Container(
                padding: EdgeInsets.all(8.r),
                decoration: BoxDecoration(
                  color: mongoGreen.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: const Icon(
                  Icons.folder_outlined,
                  color: mongoGreen,
                  size: 22,
                ),
              ),
              title: Text(
                coll,
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.bold,
                  fontSize: 15.sp,
                ),
              ),
              subtitle: Text(
                isSelected ? "Currently active collection" : "Tap to open",
                style: GoogleFonts.outfit(
                  fontSize: 11.5.sp,
                  color: isSelected ? mongoGreen : Colors.grey,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.launch_rounded, size: 20),
                    tooltip: "Open in Documents",
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      ref
                          .read(remoteDbProvider.notifier)
                          .selectTableOrCollection(coll);
                      _tabController.animateTo(0);
                    },
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 20,
                      color: Colors.redAccent,
                    ),
                    tooltip: "Drop Collection",
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _confirmDropCollection(coll),
                  ),
                ],
              ),
              onTap: () {
                ref
                    .read(remoteDbProvider.notifier)
                    .selectTableOrCollection(coll);
                _tabController.animateTo(0);
              },
            ),
          );
        },
      ),
    );
  }
}
