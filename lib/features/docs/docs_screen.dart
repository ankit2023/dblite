import 'package:dblite/features/docs/data/sql_reference_catalog.dart';
import 'package:dblite/features/docs/models/sql_category.dart';
import 'package:dblite/features/docs/widgets/sql_command_categories_section.dart';
import 'package:dblite/features/docs/widgets/sql_command_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

class DocsScreen extends StatefulWidget {
  const DocsScreen({super.key});

  @override
  State<DocsScreen> createState() => _DocsScreenState();
}

class _DocsScreenState extends State<DocsScreen> {
  SqlCategory? _selectedCategory;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var docs = SqlReferenceCatalog.all;

    if (_selectedCategory != null) {
      docs = docs.where((cmd) => cmd.category == _selectedCategory).toList();
    }
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      docs = docs.where((doc) {
        return doc.name.toLowerCase().contains(q) ||
            doc.description.toLowerCase().contains(q) ||
            doc.tags.any((t) => t.toLowerCase().contains(q)) ||
            doc.syntax.toLowerCase().contains(q);
      }).toList();
    }

    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // 1. Search Field (scrolls away, not sticky)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 6.h),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val.trim()),
                decoration: InputDecoration(
                  hintText: "Search commands, syntax, or keywords...",
                  hintStyle: GoogleFonts.outfit(fontSize: 13.sp),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 10.h,
                  ),
                ),
              ),
            ),
          ),

          // 2. Filter Header (scrolls with content, then sticks at top)
          SliverPersistentHeader(
            pinned: true,
            delegate: _StickyCategoryHeaderDelegate(
              selectedCategory: _selectedCategory,
              onCategorySelected: (category) {
                setState(() {
                  _selectedCategory = category;
                });
              },
              backgroundColor: theme.scaffoldBackgroundColor,
            ),
          ),

          // 3. Commands List or Empty State
          if (docs.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.search_off_rounded,
                      size: 48.sp,
                      color: Colors.grey,
                    ),
                    Gap(12.h),
                    Text(
                      "No commands found",
                      style: GoogleFonts.outfit(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.symmetric(
                horizontal: 16.w,
                vertical: 8.h,
              ),
              sliver: SliverList.builder(
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  return SqlCommandTile(command: docs[index]);
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _StickyCategoryHeaderDelegate extends SliverPersistentHeaderDelegate {
  final SqlCategory? selectedCategory;
  final ValueChanged<SqlCategory?> onCategorySelected;
  final Color backgroundColor;

  const _StickyCategoryHeaderDelegate({
    required this.selectedCategory,
    required this.onCategorySelected,
    required this.backgroundColor,
  });

  @override
  double get minExtent => 52.h;

  @override
  double get maxExtent => 52.h;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: backgroundColor,
      alignment: Alignment.centerLeft,
      padding: EdgeInsets.symmetric(vertical: 2.h),
      child: SqlCommandCategoriesSection(
        selectedCategory: selectedCategory,
        onCategorySelected: onCategorySelected,
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _StickyCategoryHeaderDelegate oldDelegate) {
    return oldDelegate.selectedCategory != selectedCategory ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}
