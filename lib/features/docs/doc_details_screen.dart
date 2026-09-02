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
                    style: TextStyle(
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
                    style: TextStyle(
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
              style: TextStyle(
                fontSize: 15.sp,
                height: 1.5,
                color: isDark ? Colors.grey[300] : Colors.grey[800],
              ),
            ),
            Gap(24.h),

            Text(
              "Syntax",
              style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold),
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
                style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold),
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
                        style: TextStyle(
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
                  style: TextStyle(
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
                          style: TextStyle(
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
                physics: const BouncingScrollPhysics(),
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
