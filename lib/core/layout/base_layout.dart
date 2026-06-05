import 'package:dblite/config/routes/app_routes.dart';
import 'package:dblite/core/layout/custom_bottom_navbar.dart';
import 'package:dblite/core/layout/theme_config_button.dart';
import 'package:flutter/material.dart';

class BaseLayout extends StatefulWidget {
  const BaseLayout({super.key, required this.child});

  final Widget child;

  @override
  State<BaseLayout> createState() => _BaseLayoutState();
}

class _BaseLayoutState extends State<BaseLayout> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("DB Lite"), actions: [ThemeConfigButton()]),
      body: widget.child,
      bottomNavigationBar: ValueListenableBuilder(
        valueListenable: currentIndexNotifier,
        builder: (context, currentIndex, child) {
          return CustomBottomNavbar(
            currentIndex: currentIndex,
            onTap: _onBottomNavTap,
          );
        },
      ),
    );
  }

  final currentIndexNotifier = ValueNotifier(0);

  void _onBottomNavTap(int index) {
    currentIndexNotifier.value = index;
    if (index == 0) context.goToHome();
    if (index == 1) context.goToDocs();
  }
}
