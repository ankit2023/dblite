import 'package:dblite/core/layout/theme_config_button.dart';
import 'package:dblite/features/docs/data/sql_docs_data.dart';
import 'package:dblite/features/docs/models/sql_category.dart';
import 'package:dblite/features/docs/widgets/sql_command_categories_section.dart';
import 'package:dblite/features/docs/widgets/sql_command_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class DocsScreen extends StatefulWidget {
  const DocsScreen({super.key});

  @override
  State<DocsScreen> createState() => _DocsScreenState();
}

class _DocsScreenState extends State<DocsScreen> {
  SqlCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final filteredCommands = _selectedCategory == null
        ? SqlDocsData.commands
        : SqlDocsData.commands
              .where((cmd) => cmd.category == _selectedCategory)
              .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text("SQL Reference"),
        actions: [ThemeConfigButton()],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SqlCommandCategoriesSection(
            selectedCategory: _selectedCategory,
            onCategorySelected: (category) {
              setState(() {
                _selectedCategory = category;
              });
            },
          ),
          Expanded(
            child: filteredCommands.isEmpty
                ? Center(
                    child: Text(
                      "No commands found",
                      style: TextStyle(fontSize: 16.sp, color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 8.h,
                    ),
                    itemCount: filteredCommands.length,
                    itemBuilder: (context, index) {
                      final command = filteredCommands[index];
                      return SqlCommandTile(command: command);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
