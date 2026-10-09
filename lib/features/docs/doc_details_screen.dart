import 'package:dblite/core/services/ad_service.dart';
import 'package:dblite/core/utils/my_toast.dart';
import 'package:dblite/core/widgets/banner_ad_widget.dart';
import 'package:dblite/features/docs/models/sql_category.dart';
import 'package:dblite/features/docs/models/sql_commands.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';


class DocDetailsScreen extends StatefulWidget {
  final SqlCommands doc;

  /// Adjust this variable to change how many screen opens trigger a full-screen ad (e.g. 10).
  static int docDetailsAdFrequency = 10;
  static int _openCount = 0;

  const DocDetailsScreen({super.key, required this.doc});

  @override
  State<DocDetailsScreen> createState() => _DocDetailsScreenState();
}

class _DocDetailsScreenState extends State<DocDetailsScreen> {
  @override
  void initState() {
    super.initState();
    DocDetailsScreen._openCount++;
    if (DocDetailsScreen._openCount % DocDetailsScreen.docDetailsAdFrequency == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AdService.showInterstitialAd();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      bottomNavigationBar: const BannerAdWidget(),
      appBar: AppBar(
        title: Text(widget.doc.name),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: context.pop,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(16.r),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    "Description",
                    style: GoogleFonts.outfit(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: widget.doc.category.badgeBgColor,
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    widget.doc.category.label,
                    style: GoogleFonts.outfit(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.bold,
                      color: widget.doc.category.badgeTextColor,
                    ),
                  ),
                ),
              ],
            ),
            Gap(8.h),
            Text(
              widget.doc.description,
              style: GoogleFonts.outfit(
                fontSize: 15.sp,
                height: 1.5,
                color: isDark ? Colors.grey[300] : Colors.grey[800],
              ),
            ),
            Gap(24.h),

            Text(
              "Syntax",
              style: GoogleFonts.outfit(fontSize: 18.sp, fontWeight: FontWeight.bold),
            ),
            Gap(4.h),
            CodeBlock(
              code: widget.doc.syntax,
              onCopy: () => _copyToClipboard(context, widget.doc.syntax),
            ),
            Gap(24.h),

            if (widget.doc.examples.isNotEmpty) ...[
              Text(
                "Examples",
                style: GoogleFonts.outfit(fontSize: 18.sp, fontWeight: FontWeight.bold),
              ),
              Gap(8.h),
              ...widget.doc.examples.map((example) {
                return Padding(
                  padding: EdgeInsets.only(bottom: 16.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        example.title,
                        style: GoogleFonts.outfit(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.grey[300] : Colors.grey[700],
                        ),
                      ),
                      Gap(4.h),
                      CodeBlock(
                        code: example.code,
                        onCopy: () => _copyToClipboard(context, example.code),
                      ),
                    ],
                  ),
                );
              }),
            ],

            if (widget.doc.tip != null) ...[
              Gap(16.h),
              Container(
                padding: EdgeInsets.all(14.r),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: isDark ? 0.15 : 0.08),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                    width: 1.r,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      color: const Color(0xFFF59E0B),
                      size: 20.sp,
                    ),
                    Gap(10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Pro-Tip",
                            style: GoogleFonts.outfit(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFF59E0B),
                            ),
                          ),
                          Gap(3.h),
                          Text(
                            widget.doc.tip!,
                            style: GoogleFonts.outfit(
                              fontSize: 13.sp,
                              color: isDark ? Colors.grey[300] : Colors.grey[800],
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],


            if (widget.doc.tags.isNotEmpty) ...[
              Gap(20.h),
              Wrap(
                spacing: 8.w,
                runSpacing: 6.h,
                children: widget.doc.tags.map((tag) {
                  return Container(
                    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.grey.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      "#$tag",
                      style: GoogleFonts.outfit(
                        fontSize: 11.sp,
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            Gap(20.h),
          ],
        ),
      ),
    );
  }

  void _copyToClipboard(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text)).then((_) {
      MyToast.success('Copied to clipboard!');
    });
  }
}

class CodeBlock extends StatelessWidget {
  final String code;
  final VoidCallback? onCopy;

  const CodeBlock({super.key, required this.code, this.onCopy});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerBg = isDark ? Colors.grey[850]! : Colors.grey[300]!;
    final bodyBg = isDark ? Colors.grey[900]! : Colors.grey[100]!;
    final textColor = isDark ? Colors.grey[100]! : Colors.grey[900]!;
    final borderColor = isDark ? Colors.white10 : Colors.black12;

    return Container(
      margin: EdgeInsets.symmetric(vertical: 8.h),
      decoration: BoxDecoration(
        color: bodyBg,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: borderColor, width: 1.r),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar
          Container(
            color: headerBg,
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "SQL",
                  style: GoogleFonts.outfit(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.grey[400] : Colors.grey[700],
                    letterSpacing: 1.0,
                  ),
                ),
                if (onCopy != null)
                  GestureDetector(
                    onTap: onCopy,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.copy_rounded,
                          size: 14.r,
                          color: isDark ? Colors.grey[400] : Colors.grey[700],
                        ),
                        Gap(4.w),
                        Text(
                          "Copy",
                          style: GoogleFonts.outfit(
                            fontSize: 12.sp,
                            color: isDark ? Colors.grey[400] : Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          // Code Box
          Padding(
            padding: EdgeInsets.all(16.r),
            child: SizedBox(
              width: double.infinity,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Text(
                  code,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13.sp,
                    color: textColor,
                    height: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
