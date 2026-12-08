import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_colors.dart';
import '../services/employee_service.dart';
import 'employee_list_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.service});

  final EmployeeService? service;
  static const duration = Duration(milliseconds: 2200);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  // Logo fades in and grows slightly; text fades in a little later.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  late final Animation<double> _logoFade =
      CurvedAnimation(parent: _controller, curve: const Interval(0, 0.7, curve: Curves.easeOut));
  late final Animation<double> _logoScale = Tween<double>(begin: 0.8, end: 1).animate(
    CurvedAnimation(parent: _controller, curve: const Interval(0, 0.8, curve: Curves.easeOutBack)),
  );
  late final Animation<double> _textFade =
      CurvedAnimation(parent: _controller, curve: const Interval(0.4, 1, curve: Curves.easeOut));

  @override
  void initState() {
    super.initState();
    Future.delayed(SplashScreen.duration, _openList);
  }

  void _openList() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) => EmployeeListScreen(service: widget.service),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: AppColors.backgroundTop,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/bg.jpeg',
              fit: BoxFit.cover,
              alignment: Alignment.topRight,
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FadeTransition(
                  opacity: _logoFade,
                  child: ScaleTransition(
                    scale: _logoScale,
                    child: Image.asset('assets/images/splash_logo.png', width: 170),
                  ),
                ),
                const SizedBox(height: 12),
                FadeTransition(
                  opacity: _textFade,
                  child: const Column(
                    children: [
                      Text(
                        'Zylu Employee Management',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                          letterSpacing: -0.3,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Your team, all in one place',
                        style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            // Small loading indicator near the bottom.
            Positioned(
              left: 0,
              right: 0,
              bottom: 56,
              child: FadeTransition(
                opacity: _textFade,
                child: const Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.purple),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
