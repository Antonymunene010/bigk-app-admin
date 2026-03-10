import 'package:flutter/material.dart';

class AdminColors {
  AdminColors._();

  // Dark mode colors - matching wallet app
  static const Color darkBackground = Color(0xFF0F1419);
  static const Color cardSurface = Color(0xFF1A1F26);
  static const Color cardSurfaceElevated = Color(0xFF252D38);
  static const Color border = Color(0xFF1F2941);
  
  // Light mode colors - matching wallet app
  static const Color lightBackground = Color(0xFFF5F7FA);
  static const Color lightCardSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightTextPrimary = Color(0xFF1B1C1E);
  static const Color lightTextSecondary = Color(0xFF6B7280);
  
  // Primary accent - blue (matching wallet app)
  static const Color primaryBlue = Color(0xFF4A9EF7);
  static const Color primaryBlueLight = Color(0xFF6BB3FF);
  static const Color primaryBlueDark = Color(0xFF2B7FD9);
  
  // Secondary accent - teal (matching wallet app)
  static const Color accentTeal = Color(0xFF00D4AA);
  static const Color accentTealLight = Color(0xFF33E8C2);
  
  // Legacy accent colors - mapped to new blue scheme
  static const Color accentStart = primaryBlue;
  static const Color accentEnd = accentTeal;
  static const Color accentSurface = Color(0x334A9EF7);
  
  // Status colors
  static const Color danger = Color(0xFFFF5252);
  static const Color warning = Color(0xFFFFB74D);
  static const Color success = Color(0xFF00C853);
  static const Color info = Color(0xFF29B6F6);
  
  // Rewards accent (gold)
  static const Color rewardsAccent = Color(0xFFFFD66B);
}

class AdminTheme {
  AdminTheme._();

  static ThemeData build({bool dark = true}) {
    final Color background = dark ? AdminColors.darkBackground : AdminColors.lightBackground;
    final Color surface = dark ? AdminColors.cardSurface : AdminColors.lightCardSurface;
    final Color textPrimary = dark ? Colors.white : AdminColors.lightTextPrimary;
    final Color textSecondary = dark ? Colors.white70 : AdminColors.lightTextSecondary;

    final baseTextTheme = dark ? ThemeData.dark().textTheme : ThemeData.light().textTheme;
    final textTheme = baseTextTheme.apply(
      fontFamily: 'SF Pro Text',
      bodyColor: textPrimary,
      displayColor: textPrimary,
    );

    final colorScheme = ColorScheme.fromSeed(
      seedColor: AdminColors.primaryBlue,
      brightness: dark ? Brightness.dark : Brightness.light,
    ).copyWith(
      surface: surface,
      primary: AdminColors.primaryBlue,
      secondary: AdminColors.accentTeal,
    );

    return ThemeData(
      brightness: dark ? Brightness.dark : Brightness.light,
      fontFamily: 'SF Pro Text',
      scaffoldBackgroundColor: background,
      colorScheme: colorScheme,
      cardColor: surface,
      textTheme: textTheme,
      dividerColor: dark ? Colors.white12 : AdminColors.lightBorder,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        elevation: 0,
        iconTheme: IconThemeData(color: textPrimary),
        titleTextStyle: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: dark ? Colors.white10 : AdminColors.lightBorder,
        labelStyle: TextStyle(color: textPrimary, fontSize: 12),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? AdminColors.accentSurface : const Color(0xFFF1F5F9),
        hintStyle: TextStyle(color: textSecondary),
        labelStyle: TextStyle(color: textSecondary),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide(color: AdminColors.accentEnd, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AdminColors.primaryBlue,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: dark ? Colors.white70 : AdminColors.lightTextPrimary,
          side: BorderSide(color: dark ? Colors.white24 : AdminColors.lightBorder.withOpacity(0.8)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AdminColors.primaryBlue,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  static LinearGradient primaryGradient = const LinearGradient(
    colors: [AdminColors.primaryBlue, AdminColors.accentTeal],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static LinearGradient blueGradient = const LinearGradient(
    colors: [AdminColors.primaryBlueDark, AdminColors.primaryBlue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static LinearGradient tealGradient = const LinearGradient(
    colors: [AdminColors.accentTeal, AdminColors.accentTealLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  // Helper to get text color based on theme
  static Color textColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark 
        ? Colors.white 
        : AdminColors.lightTextPrimary;
  }
  
  static Color textSecondaryColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark 
        ? Colors.white70 
        : AdminColors.lightTextSecondary;
  }
  
  static Color cardBorderColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark 
        ? Colors.white10 
        : AdminColors.lightBorder;
  }
}
