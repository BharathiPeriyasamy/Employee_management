import 'package:material_ui/material_ui.dart';

class AppColors {
  AppColors._();

  // Brand
  static const purple = Color(0xFF5B3FD3); // designation, selected tab, accents
  static const purpleLight = Color(0xFFEDE9FE);

  // Background colour
  static const backgroundTop = Color(0xFFF8F7FF);

  // Surfaces
  static const card = Color(0xFFFFFFFF);
  static const border = Color(0xFFE9E7F5);
  static const shadow = Color(0x145B3FD3); 

  // Text
  static const text = Color(0xFF0F172A);
  static const textMuted = Color(0xFF64748B);
  static const icon = Color(0xFF475569);

  // Stat icons
  static const statBlue = Color(0xFF3B6FE0);
  static const statGreen = Color(0xFF16A34A);
  static const statOrange = Color(0xFFEA7A1A);

  // Highlight: active + more than 5 years
  static const emerald = Color(0xFF059669);
  static const mint = Color(0xFFDDF7E8); 

  // Status chips
  static const activeBg = Color(0xFFDCFCE7);
  static const activeText = Color(0xFF15803D);
  static const inactiveBg = Color(0xFFF1F5F9);
  static const inactiveText = Color(0xFF64748B);

  /// Avatar gradients
  static const avatarGradients = [
    [Color(0xFF60A5FA), Color(0xFF1D4ED8)], 
    [Color(0xFFC084FC), Color(0xFF7C3AED)], 
    [Color(0xFF67E8F9), Color(0xFF0E7490)], 
    [Color(0xFFFDBA74), Color(0xFFEA580C)], 
    [Color(0xFFF9A8D4), Color(0xFFDB2777)], 
    [Color(0xFFA5B4FC), Color(0xFF4338CA)], 
  ];

  /// Green avatar for highlighted employees.
  static const avatarHighlight = [Color(0xFF4ADE80), Color(0xFF16A34A)];
}
