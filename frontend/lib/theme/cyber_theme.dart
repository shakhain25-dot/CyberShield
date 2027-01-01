import 'package:material_ui/material_ui.dart';

/// Core CyberShield obsidian/graphite & acid-lime design tokens.
///
/// Existing screens reference [AppColors.green] for the primary brand accent,
/// so it is mapped to [acidLime] to establish visual cohesion immediately
/// without modifying untouched feature screens.
class AppColors {
  // Obsidian & graphite surface hierarchy
  static const background = Color(0xFF07080A);
  static const surface = Color(0xFF0E1014);
  static const card = Color(0xFF13161C);
  static const cardElevated = Color(0xFF181C24);
  static const border = Color(0xFF232832);
  static const borderStrong = Color(0xFF343B48);

  // Typography
  static const textPrimary = Color(0xFFF4F3EE); // Warm white
  static const muted = Color(0xFF969DA8); // Muted silver
  static const textDim = Color(0xFF666E7A); // Technical meta labels

  // Primary signature accent
  static const acidLime = Color(0xFFC8F542);
  static const acidLimeMuted = Color(0xFF9FC433);
  static const green = acidLime;

  // Functional & semantic status accents
  static const emerald = Color(0xFF4ADE80);
  static const blue = Color(0xFF72A8FF);
  static const orange = Color(0xFFF5A623);
  static const red = Color(0xFFFF5C5C);
}

class CyberRadii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double pill = 999;
}

class CyberSpacing {
  static const double xs = 6;
  static const double sm = 12;
  static const double md = 18;
  static const double lg = 26;
  static const double xl = 34;
}

/// Consistent icon sizing system across the application.
class CyberIconSize {
  static const double xs = 14;
  static const double sm = 16;
  static const double md = 18;
  static const double lg = 20;
  static const double xl = 22;
  static const double badge = 36;
  static const double badgeLarge = 46;
  static const double hero = 32;
}

/// Layered ambient depth tokens for the premium card system.
class CyberShadows {
  static const List<BoxShadow> ambient = [
    BoxShadow(
      color: Color(0x66000000),
      blurRadius: 22,
      offset: Offset(0, 10),
      spreadRadius: -8,
    ),
    BoxShadow(
      color: Color(0x40000000),
      blurRadius: 4,
      offset: Offset(0, 1),
      spreadRadius: -1,
    ),
  ];

  static const List<BoxShadow> elevated = [
    BoxShadow(
      color: Color(0x80000000),
      blurRadius: 32,
      offset: Offset(0, 16),
      spreadRadius: -10,
    ),
    BoxShadow(
      color: Color(0x4D000000),
      blurRadius: 6,
      offset: Offset(0, 2),
      spreadRadius: -2,
    ),
  ];

  static List<BoxShadow> accent(Color color, {double strength = 0.16}) {
    return [
      BoxShadow(
        color: color.withValues(alpha: strength),
        blurRadius: 28,
        offset: const Offset(0, 12),
        spreadRadius: -10,
      ),
      ...ambient,
    ];
  }
}

class CyberMotion {
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration medium = Duration(milliseconds: 280);
  static const Duration slow = Duration(milliseconds: 520);

  static const Curve easeOut = Curves.easeOutCubic;
  static const Curve easeInOut = Curves.easeInOutCubic;

  /// Respects platform reduced-motion accessibility settings.
  static bool reduceMotion(BuildContext context) {
    final mediaQuery = MediaQuery.maybeOf(context);
    return mediaQuery?.disableAnimations ?? false;
  }

  static Duration effective(BuildContext context, Duration duration) {
    return reduceMotion(context) ? Duration.zero : duration;
  }
}

class CyberTextStyles {
  static const FontWeight editorialBold = FontWeight.w700;

  static const TextStyle eyebrow = TextStyle(
    color: AppColors.acidLime,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.8,
  );

  static const TextStyle display = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 34,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.9,
    height: 1.12,
  );

  static const TextStyle displayCompact = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 27,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
    height: 1.15,
  );

  static const TextStyle heading = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.25,
  );

  static const TextStyle body = TextStyle(
    color: AppColors.muted,
    fontSize: 13.5,
    height: 1.6,
  );

  static const TextStyle metric = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 30,
    fontWeight: FontWeight.w700,
    letterSpacing: -1.0,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle microLabel = TextStyle(
    color: AppColors.textDim,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.2,
  );
}

ThemeData buildCyberTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.acidLime,
      onPrimary: AppColors.background,
      secondary: AppColors.blue,
      onSecondary: AppColors.background,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      error: AppColors.red,
      onError: AppColors.textPrimary,
      outline: AppColors.border,
      outlineVariant: AppColors.borderStrong,
    ),
    fontFamily: 'Roboto',
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: AppColors.cardElevated,
        borderRadius: BorderRadius.circular(CyberRadii.sm),
        border: Border.all(color: AppColors.borderStrong),
      ),
      textStyle: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 11.5,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CyberRadii.md),
        side: const BorderSide(color: AppColors.borderStrong),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.acidLime,
        foregroundColor: AppColors.background,
        disabledBackgroundColor: AppColors.acidLime.withValues(alpha: 0.38),
        disabledForegroundColor: AppColors.background.withValues(alpha: 0.7),
        elevation: 0,
        shadowColor: Colors.transparent,
        overlayColor: AppColors.background.withValues(alpha: 0.1),
        minimumSize: const Size(0, 44),
        textStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.15,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CyberRadii.md),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        backgroundColor: AppColors.surface.withValues(alpha: 0.55),
        disabledForegroundColor: AppColors.muted,
        side: const BorderSide(color: AppColors.borderStrong),
        overlayColor: AppColors.acidLime.withValues(alpha: 0.08),
        minimumSize: const Size(0, 44),
        textStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CyberRadii.md),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.acidLime,
        overlayColor: AppColors.acidLime.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CyberRadii.sm),
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        overlayColor: WidgetStatePropertyAll(
          AppColors.acidLime.withValues(alpha: 0.08),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(CyberRadii.sm),
          ),
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.acidLime.withValues(alpha: 0.14),
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 11,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? AppColors.acidLime : AppColors.muted,
          letterSpacing: 0.2,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 21,
          color: selected ? AppColors.acidLime : AppColors.muted,
        );
      }),
    ),
  );
}
