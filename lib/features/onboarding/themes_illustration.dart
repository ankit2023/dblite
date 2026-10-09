part of 'onboarding_screen.dart';

class _ThemesIllustration extends StatelessWidget {
  const _ThemesIllustration();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.primaryColors.take(4).toList();

    return Stack(
      alignment: Alignment.center,
      children: [
        Transform.translate(
          offset: const Offset(-25, -15),
          child: _ThemeCard(
            isDark: false,
            accentColor: Colors.indigoAccent,
            title: "Light Theme",
          ),
        ),
        Transform.translate(
          offset: const Offset(25, 15),
          child: _ThemeCard(
            isDark: true,
            accentColor: Colors.deepPurpleAccent,
            title: "Dark Theme",
            elevation: 8,
          ),
        ),

        Positioned(
          bottom: 0,
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(24.r),
              border: Border.all(
                color: Theme.of(context).dividerColor.withValues(alpha: 0.5),
                width: 1.r,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 12.r,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: colors.map((c) {
                return Container(
                  margin: EdgeInsets.symmetric(horizontal: 4.w),
                  width: 18.r,
                  height: 18.r,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: c,
                    border: Border.all(color: Colors.white, width: 1.5.r),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}


class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.isDark,
    required this.accentColor,
    required this.title,
    this.elevation = 2,
  });

  final bool isDark;
  final Color accentColor;
  final String title;
  final double elevation;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: elevation,
      color: isDark ? const Color(0xFF242424) : AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.r),
        side: BorderSide(
          color: isDark ? AppColors.white12 : AppColors.black12,
          width: 1.r,
        ),
      ),
      child: Container(
        width: 140.w,
        height: 100.h,
        padding: EdgeInsets.all(10.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  size: 14.sp,
                  color: accentColor,
                ),
                Gap(6.w),
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    fontSize: 10.sp,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.white : AppColors.black,
                  ),
                ),
              ],
            ),
            Gap(10.h),
            Container(
              height: 8.h,
              width: 100.w,
              decoration: BoxDecoration(
                color: isDark ? AppColors.white12 : AppColors.black12,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            Gap(6.h),
            Container(
              height: 8.h,
              width: 60.w,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
