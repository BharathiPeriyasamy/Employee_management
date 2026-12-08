import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'screens/splash_screen.dart';

void main() {
  runApp(const EmployeeApp());
}

class EmployeeApp extends StatelessWidget {
  const EmployeeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zylu Employee Management',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.purple,
          primary: AppColors.purple,
          surface: AppColors.card,
          onSurface: AppColors.text,
        ),
        scaffoldBackgroundColor: AppColors.backgroundTop,
      ),
      home: const SplashScreen(),
    );
  }
}
