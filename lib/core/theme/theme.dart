import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import '../constants/app_constants.dart';
import 'antigravity_colors.dart';

/// ThemeExtension exposing adaptive subtle surface, border, and semantic colors.
@immutable
class AppThemeExtension extends ThemeExtension<AppThemeExtension> {
  const AppThemeExtension({
    required this.subtleSurface,
    required this.borderColor,
    required this.mutedText,
    required this.incomeColor,
    required this.expenseColor,
  });

  final Color subtleSurface;
  final Color borderColor;
  final Color mutedText;
  final Color incomeColor;
  final Color expenseColor;

  static const AppThemeExtension light = AppThemeExtension(
    subtleSurface: AppColors.lightSurfaceSubtle,
    borderColor: AppColors.lightBorder,
    mutedText: AppColors.lightTextMuted,
    incomeColor: AppColors.incomeGreen,
    expenseColor: AppColors.expenseRed,
  );

  static const AppThemeExtension dark = AppThemeExtension(
    subtleSurface: AppColors.darkSurfaceSubtle,
    borderColor: AppColors.darkBorder,
    mutedText: AppColors.darkTextMuted,
    incomeColor: AppColors.incomeGreen,
    expenseColor: AppColors.expenseRed,
  );

  @override
  AppThemeExtension copyWith({
    Color? subtleSurface,
    Color? borderColor,
    Color? mutedText,
    Color? incomeColor,
    Color? expenseColor,
  }) {
    return AppThemeExtension(
      subtleSurface: subtleSurface ?? this.subtleSurface,
      borderColor: borderColor ?? this.borderColor,
      mutedText: mutedText ?? this.mutedText,
      incomeColor: incomeColor ?? this.incomeColor,
      expenseColor: expenseColor ?? this.expenseColor,
    );
  }

  @override
  AppThemeExtension lerp(
    covariant ThemeExtension<AppThemeExtension>? other,
    double t,
  ) {
    if (other is! AppThemeExtension) return this;
    return AppThemeExtension(
      subtleSurface: Color.lerp(subtleSurface, other.subtleSurface, t)!,
      borderColor: Color.lerp(borderColor, other.borderColor, t)!,
      mutedText: Color.lerp(mutedText, other.mutedText, t)!,
      incomeColor: Color.lerp(incomeColor, other.incomeColor, t)!,
      expenseColor: Color.lerp(expenseColor, other.expenseColor, t)!,
    );
  }
}

/// Provides clean Light (White) and Dark themes for the Expense Tracker.
class AppTheme {
  AppTheme._();

  static const SpringDescription defaultSpring = SpringDescription(
    mass: 1.0,
    stiffness: 380.0,
    damping: 28.0,
  );

  static const ScrollPhysics scrollPhysics = BouncingScrollPhysics(
    parent: AlwaysScrollableScrollPhysics(),
  );

  static ThemeData get lightTheme => _buildTheme(Brightness.light);
  static ThemeData get darkTheme => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final background =
        isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final subtleSurface =
        isDark ? AppColors.darkSurfaceSubtle : AppColors.lightSurfaceSubtle;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final textMuted =
        isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    final baseTheme = isDark ? ThemeData.dark() : ThemeData.light();
    final textTheme = baseTheme.textTheme.copyWith(
      displayLarge: GoogleFonts.inter(
        fontSize: 34,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
        color: textPrimary,
      ),
      displayMedium: GoogleFonts.inter(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: textPrimary,
      ),
      headlineSmall: GoogleFonts.inter(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: textPrimary,
      ),
      titleMedium: GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: textPrimary,
      ),
      bodyLarge: GoogleFonts.inter(
        fontSize: 15,
        color: textPrimary,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 13,
        color: textSecondary,
      ),
      labelMedium: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: textSecondary,
      ),
    );

    final colorScheme = isDark
        ? ColorScheme.dark(
            primary: AppColors.primaryLight,
            onPrimary: Colors.white,
            secondary: AppColors.incomeGreen,
            onSecondary: Colors.white,
            error: AppColors.expenseRed,
            onError: Colors.white,
            surface: surface,
            onSurface: textPrimary,
            surfaceContainerHighest: subtleSurface,
            outline: border,
          )
        : ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            secondary: AppColors.incomeGreen,
            onSecondary: Colors.white,
            error: AppColors.expenseRed,
            onError: Colors.white,
            surface: surface,
            onSurface: textPrimary,
            surfaceContainerHighest: subtleSurface,
            outline: border,
          );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineSmall,
        iconTheme: IconThemeData(color: textPrimary),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.cardBorderRadius),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppConstants.sheetBorderRadius),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: subtleSurface,
        hintStyle: TextStyle(color: textMuted),
        labelStyle: TextStyle(color: textSecondary),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
      ),
      dividerColor: border,
      extensions: <ThemeExtension<dynamic>>[
        isDark ? AppThemeExtension.dark : AppThemeExtension.light,
      ],
    );
  }
}

/// Convenient accessor for [AppThemeExtension] on [BuildContext].
extension AppThemeContextX on BuildContext {
  AppThemeExtension get appTheme =>
      Theme.of(this).extension<AppThemeExtension>() ?? AppThemeExtension.light;
}
