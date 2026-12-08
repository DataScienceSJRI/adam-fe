import 'package:adam/ui/screens/activity/activity_log_screen.dart';
import 'package:adam/ui/screens/dashboard/dashboard_screen.dart';
import 'package:adam/ui/screens/log_meal/log_meal_screen.dart';
import 'package:adam/ui/screens/meal_plan/plan_meal_screen.dart';
import 'package:adam/ui/screens/low_cal_options/low_cal_options_screen.dart';
import 'package:adam/ui/screens/profile/profile_screen.dart';
import 'package:adam/ui/utils/bottom_nav_bar.dart';
import 'package:flutter/material.dart';

class MainScreenWrapper extends StatefulWidget {
  final int initialIndex;

  const MainScreenWrapper({super.key, this.initialIndex = 2});

  @override
  State<MainScreenWrapper> createState() => _MainScreenWrapperState();
}

class _MainScreenWrapperState extends State<MainScreenWrapper> {
  late int _currentIndex;

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();

    _currentIndex = widget.initialIndex.clamp(0, 5);

    _pages = const [
      DashboardScreen(),
      MealPlanScreen(),
      LogMealScreen(),
      ActivityLogScreen(),
      LowCalOptionsScreen(),
      ProfileScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
    );
  }
}
