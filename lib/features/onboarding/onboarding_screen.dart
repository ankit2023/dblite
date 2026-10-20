import 'package:dblite/config/routes/app_routes.dart';
import 'package:dblite/config/theme/app_colors.dart';
import 'package:dblite/core/ads/ad_manager.dart';
import 'package:dblite/core/ads/widgets/app_banner_ad.dart';
import 'package:dblite/core/extensions/app_storage_preference.dart';
import 'package:dblite/core/utils/app_images.dart';
import 'package:dblite/core/utils/shared_preference_provider.dart';
import 'package:dblite/features/onboarding/models/onboarding_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

part 'db_lite_illustration.dart';
part 'multi_db_illustration.dart';
part 'sql_editor_illustration.dart';
part 'themes_illustration.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<OnboardingData> _pagesData = [
    OnboardingData(
      title: "Universal Database Studio",
      description:
          "Manage, query, and edit databases directly on your mobile device with unmatched speed.",
      illustration: _DbLiteIllustration(),
    ),
    OnboardingData(
      title: "Postgres, Mongo & MySQL",
      description:
          "Connect securely to PostgreSQL, MySQL, MongoDB documents, and offline SQLite in one unified environment.",
      illustration: _MultiDbIllustration(),
    ),
    OnboardingData(
      title: "Visual Studio & SQL Console",
      description:
          "Browse data tables visually, inline edit & filter rows, or toggle the SQL query console with safe execution limits.",
      illustration: _SqlEditorIllustration(),
    ),
    OnboardingData(
      title: "Personalized Experience",
      description:
          "Switch seamlessly between Obsidian Dark and Light mode, powered by Google Fonts Outfit typography.",
      illustration: _ThemesIllustration(),
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentPage = index;
    });
  }

  Future<void> _completeOnboarding() async {
    final pref = ref.read(sharedPreferenceProvider);
    await pref.setOnboardingCompleted(true);
    if (mounted) {
      context.goToHome();
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: isDark
            ? AppColors.darkBackground
            : AppColors.lightBackground,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? [
                      primaryColor.withValues(alpha: 0.1),
                      Theme.of(context).scaffoldBackgroundColor,
                    ]
                  : [
                      primaryColor.withValues(alpha: 0.08),
                      Theme.of(context).scaffoldBackgroundColor,
                    ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 8.h,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (_currentPage < _pagesData.length - 1)
                        TextButton(
                          onPressed: _completeOnboarding,
                          style: TextButton.styleFrom(
                            foregroundColor: isDark
                                ? AppColors.white70
                                : AppColors.black54,
                          ),
                          child: Text(
                            "Skip",
                            style: GoogleFonts.outfit(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      else
                        Gap(40.h),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _pagesData.length,
                    onPageChanged: _onPageChanged,
                    itemBuilder: (context, index) {
                      final data = _pagesData[index];
                      return LayoutBuilder(
                        builder: (context, constraints) {
                          return SingleChildScrollView(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: constraints.maxHeight,
                              ),
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 24.w),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      height: 250.h,
                                      child: Center(child: data.illustration),
                                    ),
                                    Gap(24.h),
                                    Text(
                                      data.title,
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.outfit(
                                        fontSize: 24.sp,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                    Gap(12.h),
                                    Text(
                                      data.description,
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.outfit(
                                        fontSize: 14.sp,
                                        color: isDark
                                            ? AppColors.white70
                                            : AppColors.black54,
                                        height: 1.45,
                                      ),
                                    ),
                                    Gap(20.h),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),

                // Large Banner Ad
                AppBannerAd(
                  adUnitId: AdManager.onboardingBannerAdUnitId,
                  size: AdManager.onboardingAdSize,
                  padding: EdgeInsets.symmetric(vertical: 4.h),
                ),

                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 24.w,
                    vertical: 16.h,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: List.generate(
                          _pagesData.length,
                          (index) => AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            margin: EdgeInsets.only(right: 8.w),
                            height: 8.r,
                            width: _currentPage == index ? 24.w : 8.r,
                            decoration: BoxDecoration(
                              color: _currentPage == index
                                  ? primaryColor
                                  : primaryColor.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(4.r),
                            ),
                          ),
                        ),
                      ),

                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: _currentPage == _pagesData.length - 1
                            ? FilledButton(
                                key: const ValueKey("get_started"),
                                onPressed: _completeOnboarding,
                                style: FilledButton.styleFrom(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 24.w,
                                    vertical: 14.h,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16.r),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      "Get Started",
                                      style: GoogleFonts.outfit(
                                        fontSize: 15.sp,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Gap(8.w),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 18.sp,
                                    ),
                                  ],
                                ),
                              )
                            : FloatingActionButton(
                                key: const ValueKey("next_fab"),
                                onPressed: () {
                                  _pageController.nextPage(
                                    duration: const Duration(milliseconds: 350),
                                    curve: Curves.easeInOutCubic,
                                  );
                                },
                                backgroundColor: primaryColor,
                                foregroundColor: AppColors.white,
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16.r),
                                ),
                                child: const Icon(Icons.arrow_forward_rounded),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
