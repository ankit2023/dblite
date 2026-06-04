import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../shared/documentation/sql_docs.dart';
import 'package:dblite/theme/theme.dart';
import '../../routes/app_routes.dart';

class DocsDetailScreen extends StatelessWidget {
  const DocsDetailScreen({super.key});

  void _copyToClipboard(BuildContext context, String code, String label) {
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied $label to clipboard'),
        duration: const Duration(seconds: 2),
        backgroundColor: AppTheme.accentColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Retrieve SqlDocModel passed in arguments
    final doc = GoRouterState.of(context).extra as SqlDocModel;

    return Scaffold(
      appBar: AppBar(
        title: Text(doc.title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title and Category Tag
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    doc.title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 26.sp,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Text(
                    doc.category,
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),

            // Description
            Text(
              doc.description,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
                height: 1.4,
              ),
            ),
            SizedBox(height: 16.h),

            // Explanation
            Text(
              doc.explanation,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: isDark ? Colors.white60 : Colors.black87,
                height: 1.4,
              ),
            ),
            SizedBox(height: 24.h),

            // Syntax Box
            _buildSectionHeader(context, 'Syntax'),
            SizedBox(height: 8.h),
            _buildCodeBox(context, doc.syntax, doc.title, isDark),
            SizedBox(height: 24.h),

            // Examples
            if (doc.examples.isNotEmpty) ...[
              _buildSectionHeader(context, 'Real-World Examples'),
              SizedBox(height: 12.h),
              ...doc.examples.map(
                (example) => _buildExampleWidget(context, example, isDark),
              ),
              SizedBox(height: 16.h),
            ],

            // Tips
            if (doc.tips.isNotEmpty) ...[
              _buildSectionHeader(context, 'Tips & Best Practices'),
              SizedBox(height: 10.h),
              ...doc.tips.map(
                (tip) => _buildInfoBullet(
                  context,
                  tip,
                  Icons.check_circle_outline,
                  AppTheme.accentColor,
                ),
              ),
              SizedBox(height: 24.h),
            ],

            // Warnings
            if (doc.warnings.isNotEmpty) ...[
              _buildSectionHeader(context, 'Warnings'),
              SizedBox(height: 10.h),
              ...doc.warnings.map(
                (warning) => _buildWarningCard(context, warning, isDark),
              ),
              SizedBox(height: 24.h),
            ],

            // Related Commands
            if (doc.relatedCommands.isNotEmpty) ...[
              _buildSectionHeader(context, 'Related SQL Commands'),
              SizedBox(height: 10.h),
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: doc.relatedCommands.map((commandName) {
                  return ActionChip(
                    label: Text(commandName),
                    backgroundColor: isDark
                        ? AppTheme.darkSurface
                        : Colors.black.withValues(alpha: 0.04),
                    side: BorderSide(
                      color: isDark ? Colors.white10 : Colors.black12,
                    ),
                    onPressed: () {
                      // Lookup the target model
                      final targetDoc = SqlDocs.allDocs.firstWhere(
                        (d) =>
                            d.title.toLowerCase() == commandName.toLowerCase(),
                        orElse: () => SqlDocs.allDocs.firstWhere(
                          (d) =>
                              d.id.toLowerCase() == commandName.toLowerCase(),
                          orElse: () => doc,
                        ),
                      );

                      if (targetDoc != doc) {
                        // Push a new detail screen
                        context.goToDocsDetail(targetDoc);
                      }
                    },
                  );
                }).toList(),
              ),
              SizedBox(height: 24.h),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontSize: 16.sp,
        fontWeight: FontWeight.bold,
        color: AppTheme.primaryColor,
      ),
    );
  }

  Widget _buildCodeBox(
    BuildContext context,
    String code,
    String label,
    bool isDark,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF020617)
            : const Color(0xFFF1F5F9), // Slate 950 / Slate 100
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.black.withValues(alpha: 0.05),
        ),
      ),
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 16.h, 48.w, 16.h),
            child: Text(
              code,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 12.sp,
                height: 1.4,
                color: isDark
                    ? const Color(0xFF38BDF8)
                    : const Color(0xFF0F172A), // Sky 400 / Slate 900
              ),
            ),
          ),
          Positioned(
            right: 8.w,
            top: 8.h,
            child: IconButton(
              icon: Icon(Icons.copy, size: 18.r),
              onPressed: () => _copyToClipboard(context, code, label),
              tooltip: 'Copy Code',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExampleWidget(
    BuildContext context,
    SqlDocExample example,
    bool isDark,
  ) {
    return Padding(
      padding: EdgeInsets.only(bottom: 20.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            example.title,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13.sp,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
          ),
          SizedBox(height: 6.h),
          _buildCodeBox(context, example.code, example.title, isDark),
          SizedBox(height: 6.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.01)
                  : Colors.black.withValues(alpha: 0.01),
              borderRadius: BorderRadius.circular(8.r),
              border: Border.all(
                color: isDark ? Colors.white10 : Colors.black12,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.output_outlined,
                  size: 16.r,
                  color: isDark ? Colors.white38 : Colors.black38,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    example.expectedResult,
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: isDark ? Colors.white54 : Colors.black54,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBullet(
    BuildContext context,
    String text,
    IconData icon,
    Color color,
  ) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18.r, color: color),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWarningCard(
    BuildContext context,
    String warningText,
    bool isDark,
  ) {
    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: AppTheme.errorColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppTheme.errorColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: AppTheme.errorColor,
            size: 20.r,
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              warningText,
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF991B1B),
                fontSize: 12.sp,
                height: 1.4,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
