import 'package:material_ui/material_ui.dart';

import '../app_colors.dart';

/// Placeholder layout shown while employees are loading from the server.
/// It mirrors the real screen (stat tiles, search, tabs, cards) with grey
/// blocks that gently pulse.
class EmployeeListSkeleton extends StatefulWidget {
  const EmployeeListSkeleton({super.key, this.cardCount = 6});

  final int cardCount;

  @override
  State<EmployeeListSkeleton> createState() => _EmployeeListSkeletonState();
}

class _EmployeeListSkeletonState extends State<EmployeeListSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading employees',
      child: ExcludeSemantics(
        child: _PulseScope(
          animation: _pulse,
          child: ListView(
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            children: [
              // Stat tiles: Total / Active / 5+ years
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(
                  children: [
                    for (var i = 0; i < 3; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      const Expanded(child: _StatTileSkeleton()),
                    ],
                  ],
                ),
              ),
              // Search field
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: _cardDecoration(12),
                  child: const Row(
                    children: [
                      _Bone(width: 18, height: 18, radius: 9),
                      SizedBox(width: 10),
                      _Bone(width: 180, height: 12),
                    ],
                  ),
                ),
              ),
              // Filter tabs
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _Bone(width: 44, height: 26, radius: 13),
                    SizedBox(width: 8),
                    _Bone(width: 76, height: 26, radius: 13),
                    SizedBox(width: 8),
                    _Bone(width: 62, height: 26, radius: 13),
                    SizedBox(width: 8),
                    _Bone(width: 70, height: 26, radius: 13),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Employee cards
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Column(
                  children: [
                    for (var i = 0; i < widget.cardCount; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      const _CardSkeleton(),
                    ],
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

class _StatTileSkeleton extends StatelessWidget {
  const _StatTileSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: _cardDecoration(14),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Bone(width: 20, height: 20, radius: 6),
          SizedBox(height: 6),
          _Bone(width: 30, height: 18),
          SizedBox(height: 6),
          _Bone(width: 52, height: 10),
        ],
      ),
    );
  }
}

class _CardSkeleton extends StatelessWidget {
  const _CardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      decoration: _cardDecoration(16),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Bone(width: 44, height: 44, radius: 22), // avatar
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _Bone(width: 120, height: 14), // name
                    Spacer(),
                    _Bone(width: 52, height: 20, radius: 10), // status chip
                  ],
                ),
                SizedBox(height: 6),
                _Bone(width: 90, height: 11), // designation
                SizedBox(height: 12),
                _Bone(width: 130, height: 10), // department
                SizedBox(height: 8),
                _Bone(width: 170, height: 10), // email
                SizedBox(height: 8),
                Row(
                  children: [
                    _Bone(width: 110, height: 10), // joined date
                    Spacer(),
                    _Bone(width: 64, height: 20, radius: 10), // experience badge
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One grey placeholder block whose colour pulses with the shared animation.
class _Bone extends StatelessWidget {
  const _Bone({required this.width, required this.height, this.radius = 6});

  final double width;
  final double height;
  final double radius;

  static const _dark = Color(0xFFE6E3F3);
  static const _light = Color(0xFFF4F2FB);

  @override
  Widget build(BuildContext context) {
    final animation = _PulseScope.of(context);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Color.lerp(_dark, _light, animation.value),
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}

/// Shares one animation with every bone so they all pulse together.
class _PulseScope extends InheritedWidget {
  const _PulseScope({required this.animation, required super.child});

  final Animation<double> animation;

  static Animation<double> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PulseScope>()!.animation;

  @override
  bool updateShouldNotify(_PulseScope oldWidget) => animation != oldWidget.animation;
}

/// Same white card look as the real tiles and employee cards.
BoxDecoration _cardDecoration(double radius) {
  return BoxDecoration(
    color: AppColors.card,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
    boxShadow: const [
      BoxShadow(color: AppColors.shadow, blurRadius: 12, offset: Offset(0, 4)),
    ],
  );
}
