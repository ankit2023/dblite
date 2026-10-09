part of 'onboarding_screen.dart';

class _SqlEditorIllustration extends StatelessWidget {
  const _SqlEditorIllustration();

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: 260.w,
      height: 180.h,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : AppColors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 16.r,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(
          color: isDark ? AppColors.white12 : AppColors.black12,
          width: 1.r,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 28.h,
              color: isDark ? const Color(0xFF2D2D2D) : const Color(0xFFF0F0F0),
              padding: EdgeInsets.symmetric(horizontal: 12.w),
              child: Row(
                children: [
                  _CircleDot(color: Colors.red),
                  Gap(6.w),
                  _CircleDot(color: Colors.amber),
                  Gap(6.w),
                  _CircleDot(color: Colors.green),
                  Gap(12.w),
                  Text(
                    "query.sql",
                    style: GoogleFonts.outfit(
                      fontSize: 11.sp,
                      color: isDark ? AppColors.white70 : AppColors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: Padding(
                padding: EdgeInsets.all(12.r),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _CodeWord(
                          text: "SELECT",
                          color: primaryColor,
                          bold: true,
                        ),
                        Gap(6.w),
                        _CodeWord(
                          text: "name,",
                          color: isDark ? AppColors.white70 : AppColors.black87,
                        ),
                        Gap(6.w),
                        _CodeWord(
                          text: "email",
                          color: isDark ? AppColors.white70 : AppColors.black87,
                        ),
                      ],
                    ),
                    Gap(6.h),
                    Row(
                      children: [
                        _CodeWord(
                          text: "FROM",
                          color: primaryColor,
                          bold: true,
                        ),
                        Gap(6.w),
                        _CodeWord(text: "users", color: Colors.pinkAccent),
                      ],
                    ),
                    Gap(6.h),
                    Row(
                      children: [
                        _CodeWord(
                          text: "WHERE",
                          color: primaryColor,
                          bold: true,
                        ),
                        Gap(6.w),
                        _CodeWord(
                          text: "role",
                          color: isDark ? AppColors.white70 : AppColors.black87,
                        ),
                        Gap(6.w),
                        _CodeWord(text: "=", color: primaryColor),
                        Gap(6.w),
                        _CodeWord(text: "'admin'", color: Colors.green),
                      ],
                    ),
                    const Spacer(),

                    Align(
                      alignment: Alignment.bottomRight,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: primaryColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.table_chart_rounded,
                              size: 11.sp,
                              color: primaryColor,
                            ),
                            Gap(4.w),
                            Text(
                              "users",
                              style: GoogleFonts.outfit(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleDot extends StatelessWidget {
  const _CircleDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8.r,
      height: 8.r,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _CodeWord extends StatelessWidget {
  const _CodeWord({required this.text, required this.color, this.bold = false});

  final String text;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.outfit(
        fontSize: 12.sp,
        color: color,
        fontWeight: bold ? FontWeight.bold : FontWeight.w500,
      ),
    );
  }
}
