import 'package:flutter/material.dart';
import 'package:full_svg_flutter/svg.dart';

class AnimatedActionSvg extends StatefulWidget {
  const AnimatedActionSvg({super.key});

  @override
  State<AnimatedActionSvg> createState() => _AnimatedActionSvgState();
}

class _AnimatedActionSvgState extends State<AnimatedActionSvg>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FSvgPicture.asset(
      'assets/icons/food_icon.svg',
      width: 26,
      height: 26,
    );
  }
}
