part of 'onboarding_screen.dart';

class _DbLiteIllustration extends StatelessWidget {
  const _DbLiteIllustration();

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 200.r,
          height: 200.r,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: primaryColor.withValues(alpha: 0.06),
          ),
        ),
        Container(
          width: 150.r,
          height: 150.r,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: primaryColor.withValues(alpha: 0.1),
          ),
        ),

        Container(
          width: 110.r,
          height: 110.r,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : AppColors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: primaryColor.withValues(alpha: 0.25),
                blurRadius: 20.r,
                spreadRadius: 2.r,
              ),
            ],
            border: Border.all(
              color: primaryColor.withValues(alpha: 0.3),
              width: 2.r,
            ),
          ),
          padding: EdgeInsets.all(22.r),
          child: Image.asset(AppImages.dbliteIcon, fit: BoxFit.contain),
        ),
      ],
    );
  }
}
