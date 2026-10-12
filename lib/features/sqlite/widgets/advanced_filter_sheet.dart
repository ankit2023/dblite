import 'package:dblite/config/theme/app_colors.dart';
import 'package:dblite/core/database/database_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

enum LogicalOperator { and, or }

extension LogicalOperatorExt on LogicalOperator {
  String get label => this == LogicalOperator.and ? 'AND' : 'OR';
}

enum FilterOperator {
  contains,
  equals,
  notEquals,
  startsWith,
  endsWith,
  greaterThan,
  lessThan,
  greaterThanOrEqual,
  lessThanOrEqual,
  isNull,
  isNotNull,
}

extension FilterOperatorExt on FilterOperator {
  String get label {
    switch (this) {
      case FilterOperator.contains:
        return 'Contains';
      case FilterOperator.equals:
        return 'Equals (=)';
      case FilterOperator.notEquals:
        return 'Not Equals (!=)';
      case FilterOperator.startsWith:
        return 'Starts With';
      case FilterOperator.endsWith:
        return 'Ends With';
      case FilterOperator.greaterThan:
        return 'Greater Than (>)';
      case FilterOperator.lessThan:
        return 'Less Than (<)';
      case FilterOperator.greaterThanOrEqual:
        return 'Greater or Equal (>=)';
      case FilterOperator.lessThanOrEqual:
        return 'Less or Equal (<=)';
      case FilterOperator.isNull:
        return 'Is NULL';
      case FilterOperator.isNotNull:
        return 'Is NOT NULL';
    }
  }

  bool get requiresValue =>
      this != FilterOperator.isNull && this != FilterOperator.isNotNull;
}

class FilterCondition {
  String column;
  FilterOperator operator;
  String value;
  LogicalOperator logicalOp;

  FilterCondition({
    required this.column,
    this.operator = FilterOperator.contains,
    this.value = '',
    this.logicalOp = LogicalOperator.and,
  });

  FilterCondition copy() => FilterCondition(
        column: column,
        operator: operator,
        value: value,
        logicalOp: logicalOp,
      );

  String toSqlWhere({DatabaseEngineType? engineType}) {
    final isMysql = engineType == DatabaseEngineType.mysql;
    final quote = isMysql ? '`' : '"';
    final col = '$quote$column$quote';
    final escapedVal = value.replaceAll("'", "''");

    switch (operator) {
      case FilterOperator.contains:
        final castType = isMysql ? 'CHAR' : 'TEXT';
        return 'CAST($col AS $castType) LIKE \'%$escapedVal%\'';
      case FilterOperator.equals:
        final numVal = num.tryParse(value);
        return numVal != null ? '$col = $numVal' : '$col = \'$escapedVal\'';
      case FilterOperator.notEquals:
        final numVal = num.tryParse(value);
        return numVal != null ? '$col != $numVal' : '$col != \'$escapedVal\'';
      case FilterOperator.startsWith:
        final castType = isMysql ? 'CHAR' : 'TEXT';
        return 'CAST($col AS $castType) LIKE \'$escapedVal%\'';
      case FilterOperator.endsWith:
        final castType = isMysql ? 'CHAR' : 'TEXT';
        return 'CAST($col AS $castType) LIKE \'%$escapedVal\'';
      case FilterOperator.greaterThan:
        final numVal = num.tryParse(value);
        return numVal != null ? '$col > $numVal' : '$col > \'$escapedVal\'';
      case FilterOperator.lessThan:
        final numVal = num.tryParse(value);
        return numVal != null ? '$col < $numVal' : '$col < \'$escapedVal\'';
      case FilterOperator.greaterThanOrEqual:
        final numVal = num.tryParse(value);
        return numVal != null ? '$col >= $numVal' : '$col >= \'$escapedVal\'';
      case FilterOperator.lessThanOrEqual:
        final numVal = num.tryParse(value);
        return numVal != null ? '$col <= $numVal' : '$col <= \'$escapedVal\'';
      case FilterOperator.isNull:
        return '$col IS NULL';
      case FilterOperator.isNotNull:
        return '$col IS NOT NULL';
    }
  }
}

class AdvancedFilterCriteria {
  final List<FilterCondition> conditions;
  final String? sortByColumn;
  final bool isAscending;
  final int limit;
  final bool matchAll;

  const AdvancedFilterCriteria({
    this.conditions = const [],
    this.sortByColumn,
    this.isAscending = true,
    this.limit = 100,
    this.matchAll = true,
  });

  bool get hasActiveFilters =>
      conditions.isNotEmpty ||
      (sortByColumn != null && sortByColumn!.isNotEmpty);

  int get activeCount =>
      conditions.length +
      ((sortByColumn != null && sortByColumn!.isNotEmpty) ? 1 : 0);

  String? buildWhereClause({DatabaseEngineType? engineType}) {
    if (conditions.isEmpty) return null;
    final validConditions = conditions
        .where((c) => !c.operator.requiresValue || c.value.trim().isNotEmpty)
        .toList();
    if (validConditions.isEmpty) return null;

    final buffer = StringBuffer();
    for (int i = 0; i < validConditions.length; i++) {
      final cond = validConditions[i];
      final sql = cond.toSqlWhere(engineType: engineType);
      if (i == 0) {
        buffer.write('($sql)');
      } else {
        final op = cond.logicalOp == LogicalOperator.or ? 'OR' : 'AND';
        buffer.write(' $op ($sql)');
      }
    }
    return buffer.toString();
  }

  String? buildOrderByClause({DatabaseEngineType? engineType}) {
    if (sortByColumn == null || sortByColumn!.trim().isEmpty) return null;
    final quote = engineType == DatabaseEngineType.mysql ? '`' : '"';
    return '$quote$sortByColumn$quote ${isAscending ? 'ASC' : 'DESC'}';
  }
}

class AdvancedFilterSheet extends StatefulWidget {
  final List<String> columns;
  final AdvancedFilterCriteria? initialCriteria;
  final DatabaseEngineType? engineType;
  final ValueChanged<AdvancedFilterCriteria> onApply;
  final VoidCallback onReset;

  const AdvancedFilterSheet({
    super.key,
    required this.columns,
    this.initialCriteria,
    this.engineType,
    required this.onApply,
    required this.onReset,
  });

  static Future<void> show(
    BuildContext context, {
    required List<String> columns,
    AdvancedFilterCriteria? initialCriteria,
    DatabaseEngineType? engineType,
    required ValueChanged<AdvancedFilterCriteria> onApply,
    required VoidCallback onReset,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AdvancedFilterSheet(
        columns: columns,
        initialCriteria: initialCriteria,
        engineType: engineType,
        onApply: onApply,
        onReset: onReset,
      ),
    );
  }

  @override
  State<AdvancedFilterSheet> createState() => _AdvancedFilterSheetState();
}

class _AdvancedFilterSheetState extends State<AdvancedFilterSheet> {
  late List<FilterCondition> _conditions;
  String? _sortByColumn;
  bool _isAscending = true;
  int _limit = 100;
  bool _matchAll = true;

  final List<int> _limitOptions = [25, 50, 100, 250, 500];

  @override
  void initState() {
    super.initState();
    final initial = widget.initialCriteria;
    if (initial != null) {
      _conditions = initial.conditions.map((c) => c.copy()).toList();
      _sortByColumn = initial.sortByColumn;
      _isAscending = initial.isAscending;
      _limit = initial.limit;
      _matchAll = initial.matchAll;
    } else {
      _conditions = [];
    }

    // Default to at least one condition if none exists
    if (_conditions.isEmpty && widget.columns.isNotEmpty) {
      _conditions.add(
        FilterCondition(
          column: widget.columns.first,
          operator: FilterOperator.contains,
          value: '',
          logicalOp: LogicalOperator.and,
        ),
      );
    }
  }

  Future<void> _addCondition() async {
    if (widget.columns.isEmpty) return;

    LogicalOperator selectedOp = LogicalOperator.and;
    if (_conditions.isNotEmpty) {
      final op = await _askLogicalConnection();
      if (op == null) return; // User cancelled
      selectedOp = op;
    }

    setState(() {
      _conditions.add(
        FilterCondition(
          column: widget.columns.first,
          operator: FilterOperator.contains,
          value: '',
          logicalOp: selectedOp,
        ),
      );
    });
  }

  Future<LogicalOperator?> _askLogicalConnection() async {
    return showModalBottomSheet<LogicalOperator>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final isDark = theme.brightness == Brightness.dark;
        return Container(
          padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 24.h),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0F172A) : Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36.w,
                  height: 4.h,
                  margin: EdgeInsets.only(bottom: 12.h),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              Text(
                "Connect New Condition",
                style: GoogleFonts.outfit(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Gap(4.h),
              Text(
                "How should this new condition combine with previous conditions?",
                style: GoogleFonts.outfit(
                  fontSize: 12.5.sp,
                  color: Colors.grey[500],
                ),
              ),
              Gap(16.h),
              _buildOpOptionCard(
                ctx,
                op: LogicalOperator.and,
                title: "AND (Match Both)",
                description: "Both previous and this condition must be satisfied",
                icon: Icons.all_inclusive_rounded,
                isDark: isDark,
                theme: theme,
              ),
              Gap(10.h),
              _buildOpOptionCard(
                ctx,
                op: LogicalOperator.or,
                title: "OR (Match Either)",
                description: "At least one of the conditions must be satisfied",
                icon: Icons.alt_route_rounded,
                isDark: isDark,
                theme: theme,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOpOptionCard(
    BuildContext ctx, {
    required LogicalOperator op,
    required String title,
    required String description,
    required IconData icon,
    required bool isDark,
    required ThemeData theme,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.pop(ctx, op),
        borderRadius: BorderRadius.circular(12.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: theme.dividerColor.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(8.r),
                decoration: BoxDecoration(
                  color: theme.primaryColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: theme.primaryColor, size: 20.sp),
              ),
              Gap(12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.outfit(
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      description,
                      style: GoogleFonts.outfit(
                        fontSize: 11.5.sp,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }

  void _removeCondition(int index) {
    setState(() {
      _conditions.removeAt(index);
    });
  }

  void _apply() {
    final validConditions = _conditions
        .where((c) => !c.operator.requiresValue || c.value.trim().isNotEmpty)
        .toList();

    final criteria = AdvancedFilterCriteria(
      conditions: validConditions,
      sortByColumn: _sortByColumn,
      isAscending: _isAscending,
      limit: _limit,
      matchAll: _matchAll,
    );

    widget.onApply(criteria);
    Navigator.pop(context);
  }

  void _reset() {
    widget.onReset();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final keyboardBottom = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardBottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 16.h),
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
                margin: EdgeInsets.only(bottom: 12.h),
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
                  padding: EdgeInsets.all(7.r),
                  decoration: BoxDecoration(
                    color: theme.primaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Icon(
                    Icons.filter_list_rounded,
                    size: 20.sp,
                    color: theme.primaryColor,
                  ),
                ),
                Gap(10.w),
                Expanded(
                  child: Text(
                    "Advanced Filter & Sort",
                    style: GoogleFonts.outfit(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _reset,
                  child: Text(
                    "Clear All",
                    style: GoogleFonts.outfit(
                      fontSize: 12.sp,
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            Gap(8.h),
            const Divider(height: 1),

            // Scrollable Form Body
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(vertical: 12.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Filter Conditions Section
                    Row(
                      children: [
                        Text(
                          "Conditions (${_conditions.length})",
                          style: GoogleFonts.outfit(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        if (_conditions.length > 1) ...[
                          Text(
                            "Multi-condition Filter",
                            style: GoogleFonts.outfit(
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w600,
                              color: theme.primaryColor,
                            ),
                          ),
                        ],
                      ],
                    ),
                    Gap(8.h),

                    // Conditions List
                    if (_conditions.isEmpty)
                      Container(
                        padding: EdgeInsets.all(14.r),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1E293B)
                              : Colors.grey[100],
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Center(
                          child: Text(
                            "No active filter conditions",
                            style: GoogleFonts.outfit(
                              fontSize: 12.5.sp,
                              color: Colors.grey[500],
                            ),
                          ),
                        ),
                      )
                    else
                      ...List.generate(_conditions.length, (i) {
                        if (i == 0) {
                          return _buildConditionCard(i, theme, isDark);
                        }
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildConditionConnector(i, theme, isDark),
                            _buildConditionCard(i, theme, isDark),
                          ],
                        );
                      }),

                    Gap(8.h),
                    OutlinedButton.icon(
                      onPressed: _addCondition,
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text("Add Another Condition"),
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                      ),
                    ),

                    Gap(16.h),
                    const Divider(height: 1),
                    Gap(14.h),

                    // Sort By Section
                    Text(
                      "Sorting",
                      style: GoogleFonts.outfit(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Gap(8.h),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String?>(
                            initialValue: _sortByColumn,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: "Sort By Column",
                              labelStyle: GoogleFonts.outfit(fontSize: 12.sp),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 8.h,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              isDense: true,
                            ),
                            items: [
                              DropdownMenuItem<String?>(
                                value: null,
                                child: Text(
                                  "None (Default)",
                                  style: GoogleFonts.outfit(fontSize: 12.5.sp),
                                ),
                              ),
                              ...widget.columns.map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(
                                    c,
                                    style: GoogleFonts.outfit(
                                      fontSize: 12.5.sp,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (val) =>
                                setState(() => _sortByColumn = val),
                          ),
                        ),
                        if (_sortByColumn != null) ...[
                          Gap(8.w),
                          SizedBox(
                            height: 38.h,
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  setState(() => _isAscending = !_isAscending),
                              icon: Icon(
                                _isAscending
                                    ? Icons.arrow_upward_rounded
                                    : Icons.arrow_downward_rounded,
                                size: 15.sp,
                              ),
                              label: Text(_isAscending ? "ASC" : "DESC"),
                              style: OutlinedButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.symmetric(horizontal: 10.w),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8.r),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),

                    Gap(16.h),
                    const Divider(height: 1),
                    Gap(14.h),

                    // Limit Section
                    Text(
                      "Record Limit",
                      style: GoogleFonts.outfit(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Gap(8.h),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _limitOptions.map((opt) {
                          final selected = _limit == opt;
                          return Padding(
                            padding: EdgeInsets.only(right: 6.w),
                            child: ChoiceChip(
                              checkmarkColor: AppColors.white,
                              label: Text("$opt rows"),
                              selected: selected,
                              onSelected: (_) => setState(() => _limit = opt),
                              labelStyle: GoogleFonts.outfit(
                                fontSize: 11.5.sp,
                                color: selected
                                    ? AppColors.white
                                    : theme.colorScheme.onSurface,
                                fontWeight: selected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Gap(8.h),

            // Action Buttons
            FilledButton(
              onPressed: _apply,
              style: FilledButton.styleFrom(
                backgroundColor: theme.primaryColor,
                padding: EdgeInsets.symmetric(vertical: 12.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
              child: Text(
                "Apply Filters",
                style: GoogleFonts.outfit(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConditionConnector(int index, ThemeData theme, bool isDark) {
    final cond = _conditions[index];
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        children: [
          Expanded(
            child: Divider(
              color: theme.dividerColor.withValues(alpha: 0.35),
              thickness: 1,
            ),
          ),
          Container(
            margin: EdgeInsets.symmetric(horizontal: 10.w),
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 3.h),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(8.r),
              border: Border.all(
                color: theme.primaryColor.withValues(alpha: 0.25),
                width: 0.8,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildLogicChip(
                  "AND",
                  cond.logicalOp == LogicalOperator.and,
                  () => setState(() => cond.logicalOp = LogicalOperator.and),
                ),
                Gap(4.w),
                _buildLogicChip(
                  "OR",
                  cond.logicalOp == LogicalOperator.or,
                  () => setState(() => cond.logicalOp = LogicalOperator.or),
                ),
              ],
            ),
          ),
          Expanded(
            child: Divider(
              color: theme.dividerColor.withValues(alpha: 0.35),
              thickness: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogicChip(String label, bool isSelected, VoidCallback onTap) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
        decoration: BoxDecoration(
          color: isSelected ? theme.primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(4.r),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 10.5.sp,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : Colors.grey[500],
          ),
        ),
      ),
    );
  }

  Widget _buildConditionCard(int index, ThemeData theme, bool isDark) {
    final cond = _conditions[index];

    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      padding: EdgeInsets.all(10.r),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: 0.3),
          width: 0.8.r,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Column selector
              Expanded(
                flex: 4,
                child: DropdownButtonFormField<String>(
                  initialValue: widget.columns.contains(cond.column)
                      ? cond.column
                      : widget.columns.first,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: "Column",
                    labelStyle: GoogleFonts.outfit(fontSize: 11.sp),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 6.h,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    isDense: true,
                  ),
                  items: widget.columns
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(
                            c,
                            style: GoogleFonts.outfit(fontSize: 12.sp),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => cond.column = val);
                  },
                ),
              ),
              Gap(8.w),

              // Operator selector
              Expanded(
                flex: 4,
                child: DropdownButtonFormField<FilterOperator>(
                  initialValue: cond.operator,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: "Operator",
                    labelStyle: GoogleFonts.outfit(fontSize: 11.sp),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 6.h,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    isDense: true,
                  ),
                  items: FilterOperator.values
                      .map(
                        (op) => DropdownMenuItem(
                          value: op,
                          child: Text(
                            op.label,
                            style: GoogleFonts.outfit(fontSize: 11.5.sp),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => cond.operator = val);
                  },
                ),
              ),

              Gap(4.w),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                ),
                iconSize: 18.sp,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                tooltip: "Remove",
                onPressed: () => _removeCondition(index),
              ),
            ],
          ),

          // Value Field if needed
          if (cond.operator.requiresValue) ...[
            Gap(8.h),
            TextFormField(
              initialValue: cond.value,
              decoration: InputDecoration(
                hintText: "Enter filter value...",
                hintStyle: GoogleFonts.outfit(fontSize: 12.sp),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 10.w,
                  vertical: 8.h,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8.r),
                ),
                isDense: true,
              ),
              style: TextStyle(fontSize: 12.5.sp, fontFamily: "monospace"),
              onChanged: (val) => cond.value = val,
            ),
          ],
        ],
      ),
    );
  }
}
