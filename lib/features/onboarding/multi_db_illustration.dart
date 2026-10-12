part of 'onboarding_screen.dart';

class _MultiDbIllustration extends StatelessWidget {
  const _MultiDbIllustration();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Center(
      child: Container(
        width: 250.r,
        height: 250.r,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28.r),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    theme.primaryColor.withValues(alpha: 0.3),
                    const Color(0xFF131B2E),
                  ]
                : [
                    theme.primaryColor.withValues(alpha: 0.15),
                    Colors.white,
                  ],
          ),
          border: Border.all(
            color: theme.primaryColor.withValues(alpha: 0.4),
            width: 1.5.r,
          ),
          boxShadow: [
            BoxShadow(
              color: theme.primaryColor.withValues(alpha: isDark ? 0.25 : 0.12),
              blurRadius: 24.r,
              spreadRadius: 2.r,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26.r),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                AppImages.dbEcosystemIntro,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: isDark ? const Color(0xFF131B2E) : Colors.grey[100],
                    child: Center(
                      child: Icon(
                        Icons.cloud_sync_rounded,
                        size: 64.sp,
                        color: theme.primaryColor,
                      ),
                    ),
                  );
                },
              ),
              // Subtle gradient overlay at bottom
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 60.h,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        (isDark ? Colors.black : Colors.black87)
                            .withValues(alpha: 0.75),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 12.w,
                right: 12.w,
                bottom: 10.h,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _EngineMiniPill(label: "Postgres", color: const Color(0xFF336791)),
                    _EngineMiniPill(label: "Mongo", color: const Color(0xFF13AA52)),
                    _EngineMiniPill(label: "MySQL", color: const Color(0xFF00758F)),
                    _EngineMiniPill(label: "SQLite", color: const Color(0xFF0284C7)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EngineMiniPill extends StatelessWidget {
  final String label;
  final Color color;

  const _EngineMiniPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(8.r),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.4),
            blurRadius: 4.r,
          ),
        ],
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          fontSize: 9.sp,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
