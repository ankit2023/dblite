import 'package:dblite/config/theme/app_colors.dart';
import 'package:dblite/features/docs/models/sql_category.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class SqlCommandCategoriesSection extends StatelessWidget {
  const SqlCommandCategoriesSection({
    super.key,
    this.selectedCategory,
    required this.onCategorySelected,
  });

  final SqlCategory? selectedCategory;
  final void Function(SqlCategory? category) onCategorySelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48.h,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        children: [
          Padding(
            padding: EdgeInsets.only(right: 8.w),
            child: ChoiceChip(
              checkmarkColor: AppColors.white,
              label: const Text("All"),
              selected: selectedCategory == null,
              onSelected: (selected) {
                if (selected) onCategorySelected(null);
              },
            ),
          ),
          ...SqlCategory.values.map((cat) {
            return Padding(
              padding: EdgeInsets.only(right: 8.w),
              child: ChoiceChip(
                checkmarkColor: AppColors.white,
                label: Text(cat.label),
                selected: selectedCategory == cat,
                onSelected: (selected) {
                  if (selected) onCategorySelected(cat);
                },
              ),
            );
          }),
        ],
      ),
    );
  }
}
