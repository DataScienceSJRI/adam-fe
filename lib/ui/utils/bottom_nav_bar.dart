import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F5132).withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Container(
          height: 66,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
          ),
          child: Row(
            children: [
              _buildInnovativeItem(
                0,
                Icons.home_rounded,
                Icons.home_outlined,
                'Home',
              ),
              _buildInnovativeItem(
                1,
                Icons.calendar_today_rounded,
                Icons.calendar_today_outlined,
                'Meals',
              ),
              _buildInnovativeItem(
                2,
                Icons.add_circle_rounded,
                Icons.add_circle_outline_rounded,
                'Log',
              ),
              _buildInnovativeItem(
                3,
                Icons.fitness_center_rounded,
                Icons.fitness_center_outlined,
                'Activity',
              ),
              _buildInnovativeItem(
                4,
                Icons.spa_rounded,
                Icons.spa_outlined,
                'Low Cal',
              ),
              _buildInnovativeItem(
                5,
                Icons.person_rounded,
                Icons.person_outline_rounded,
                'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInnovativeItem(
    int index,
    IconData selectedIcon,
    IconData unselectedIcon,
    String label,
  ) {
    final bool isSelected = currentIndex == index;

    const Color activeGreen = Color(0xFF0F5132);
    const Color activeLabelColor = Color(0xFF1E293B);
    const Color inactiveGray = Color(0xFF64748B);

    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (!isSelected) {
            HapticFeedback.lightImpact();
            onTap(index);
          }
        },
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.fastLinearToSlowEaseIn,
                  width: isSelected ? 44 : 0,
                  height: 30,
                  decoration: BoxDecoration(
                    color: isSelected ? activeGreen : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: activeGreen.withOpacity(0.25),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : [],
                  ),
                ),
                AnimatedScale(
                  scale: isSelected ? 1.05 : 0.95,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    isSelected ? selectedIcon : unselectedIcon,
                    color: isSelected ? Colors.white : inactiveGray,
                    size: 21,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                color: isSelected ? activeLabelColor : inactiveGray,
                fontSize: 9,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                letterSpacing: -0.2,
              ),
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}
