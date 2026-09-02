import 'package:dblite/config/routes/app_routes.dart';
import 'package:dblite/config/theme/app_colors.dart';
import 'package:dblite/core/extensions/app_storage_preference.dart';
import 'package:dblite/core/utils/app_images.dart';
import 'package:dblite/core/utils/shared_preference_provider.dart';
import 'package:dblite/core/widgets/banner_ad_widget.dart';
import 'package:dblite/features/onboarding/models/onboarding_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

part 'db_lite_illustration.dart';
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
      title: "Welcome to DB Lite",
      description:
          "Manage, view, and query your SQLite databases directly on your device with ease.",
      illustration: _DbLiteIllustration(),
    ),
    OnboardingData(
      title: "Powerful SQL Editor",
      description:
          "Write SQL queries with inline syntax highlighting, autocomplete suggestions, and view results instantly in scrollable data tables.",
      illustration: _SqlEditorIllustration(),
    ),
    OnboardingData(
      title: "Personalized Experience",
      description:
          "Switch seamlessly between Light and Dark mode, and choose your favorite accent color to make the environment yours.",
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

    return Scaffold(
      bottomNavigationBar: const BannerAdWidget(),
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
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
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
                          style: TextStyle(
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
                    return Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24.w),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            flex: 5,
                            child: Center(child: data.illustration),
                          ),
                          Gap(32.h),
                          Text(
                            data.title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 28.sp,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                          Gap(16.h),
                          Text(
                            data.description,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15.sp,
                              color: isDark
                                  ? AppColors.white70
                                  : AppColors.black54,
                              height: 1.5,
                            ),
                          ),
                          const Spacer(flex: 1),
                        ],
                      ),
                    );
                  },
                ),
              ),

              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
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
                                  vertical: 16.h,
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
                                    style: TextStyle(
                                      fontSize: 16.sp,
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
    );
  }
}
