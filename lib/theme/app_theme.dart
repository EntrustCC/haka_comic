import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoColors, CupertinoPageTransitionsBuilder, CupertinoThemeData;
import 'package:material_ui/material_ui.dart';

/// iOS 原生风格设计令牌。
///
/// 设计原则（对齐 Apple HIG）：
/// - **零染色**：界面以中性灰阶为主，主色只出现在可点击的文字与图标上。
/// - **发丝线**：分隔线一律 0.5 逻辑像素，靠颜色而非宽度制造层级。
/// - **字重克制**：只用 regular / medium / semibold，不用 bold 制造噪音。
/// - **大留白**：分组之间 35，组内行高 44，靠留白而非边框分组。
class AppTheme {
  const AppTheme._();

  // ---------------------------------------------------------------- 主色

  /// iOS 系统蓝。所有可点击元素（链接文字、导航栏按钮、选中态）统一用它。
  static const Color tint = Color(0xFF007AFF);

  // ---------------------------------------------------------- 中性色阶

  /// 页面底色（分组列表页）。比卡片略深，让白色卡片浮起来。
  static const Color groupedBackground = Color(0xFFF2F2F7);

  /// 卡片 / 分组行背景。
  static const Color cardBackground = Color(0xFFFFFFFF);

  /// 主文本：标题、正文。
  static const Color label = Color(0xFF000000);

  /// 次文本：副标题、说明、作者名。
  static const Color secondaryLabel = Color(0xFF62626B);

  /// 三级文本：占位、时间戳、计数。
  static const Color tertiaryLabel = Color(0x4D3C3C43);

  /// 分隔线。0.5 逻辑像素。
  static const Color separator = Color(0x493C3C43);

  /// 图片占位、骨架屏底色。
  static const Color fill = Color(0x1F767680);

  // -------------------------------------------------------------- 暗色

  static const Color darkGroupedBackground = Color(0xFF000000);
  static const Color darkCardBackground = Color(0xFF1C1C1E);
  static const Color darkLabel = Color(0xFFFFFFFF);
  static const Color darkSecondaryLabel = Color(0xFFAEAEB8);
  static const Color darkTertiaryLabel = Color(0x4CEBEBF5);
  static const Color darkSeparator = Color(0x99545458);
  static const Color darkFill = Color(0x3D767680);

  // ---------------------------------------------------------- 尺寸与间距

  /// 发丝线宽度。Flutter 里用 0.5 逻辑像素即可在 2x/3x 屏呈现 1 物理像素。
  static const double hairline = 0.5;

  /// 列表行标准高度。
  static const double rowHeight = 44;

  /// 分组卡片圆角（iOS insetGrouped 风格）。
  static const double sectionRadius = 10;

  /// 封面图圆角。iOS 相册/图书用 6，卡片用 10。
  static const double coverRadius = 6;

  /// 页面左右安全边距。
  static const double pagePadding = 16;

  /// 分组之间的垂直间距。
  static const double sectionGap = 35;

  /// 分组内部的水平内边距。
  static const double sectionInset = 16;

  // ------------------------------------------------------------ 字号阶梯

  /// 大标题（导航栏滚动后收缩的那个）。
  static const TextStyle largeTitle = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.37,
    height: 1.2,
  );

  /// 页面标题 / 卡片主标题。
  static const TextStyle title = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.41,
    height: 1.3,
  );

  /// 正文。
  static const TextStyle body = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.41,
    height: 1.4,
  );

  /// 列表行标题。
  static const TextStyle rowTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.32,
    height: 1.35,
  );

  /// 副标题 / 说明文字。
  static const TextStyle subhead = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.15,
    height: 1.4,
  );

  /// 分组头（大写、小字、加字距）。
  static const TextStyle sectionHeader = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.08,
    height: 1.3,
  );

  /// 脚注：计数、标签。
  static const TextStyle caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.35,
  );

  // -------------------------------------------------------------- 字体栈

  /// 系统字体栈。iOS 上 `SF Pro` 由系统自动映射，中文回落 PingFang SC。
  ///
  /// 关键点：**不要**指定 `fontFamily`，让 Flutter 走平台默认字体，
  /// 这是获得原生观感最省事也最正确的做法。
  static const List<String> fontFallback = <String>[
    'SF Pro Text',
    'PingFang SC',
    'Hiragino Sans GB',
    'Helvetica Neue',
    'Arial',
  ];

  // ---------------------------------------------------------- 主题构造

  /// Cupertino 主题。iOS 端的主主题来源。
  static CupertinoThemeData cupertino(Brightness brightness, {Color? accent}) {
    final isDark = brightness == Brightness.dark;
    return CupertinoThemeData(
      brightness: brightness,
      primaryColor: accent ?? tint,
      primaryContrastingColor: brightness == Brightness.dark
          ? darkGroupedBackground
          : cardBackground,
      barBackgroundColor: isDark
          ? const Color(0xE61C1C1E)
          : const Color(0xE6F9F9F9),
      scaffoldBackgroundColor: isDark
          ? darkGroupedBackground
          : groupedBackground,
      applyThemeToAll: true,
    );
  }

  /// 同一主色要能在分组底色上做文字，也能做实心按钮的背景。
  static Color readableAccent(Color accent, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final surface = dark ? darkCardBackground : groupedBackground;
    final surfaceLuminance = surface.computeLuminance();
    for (var step = 0; step <= 20; step++) {
      final color = Color.lerp(accent, dark ? darkLabel : label, step / 20)!;
      final luminance = color.computeLuminance();
      final ratio = (luminance + 0.05) / (surfaceLuminance + 0.05);
      if ((dark ? ratio : 1 / ratio) >= 4.5) return color;
    }
    return dark ? darkLabel : label;
  }

  static ThemeData material(Brightness brightness, {Color accent = tint}) {
    final primary = readableAccent(accent, brightness);
    final onPrimary = brightness == Brightness.dark
        ? darkGroupedBackground
        : cardBackground;
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: isDark
          ? const Color(0xFF0A3D66)
          : const Color(0xFFD6EAFF),
      onPrimaryContainer: isDark
          ? CupertinoColors.white
          : const Color(0xFF00294D),
      secondary: isDark ? const Color(0xFF8E8E93) : const Color(0xFF6E6E73),
      onSecondary: CupertinoColors.white,
      secondaryContainer: isDark
          ? const Color(0xFF2C2C2E)
          : const Color(0xFFF2F2F7),
      onSecondaryContainer: isDark ? darkLabel : label,
      tertiary: tint,
      onTertiary: CupertinoColors.white,
      tertiaryContainer: isDark
          ? const Color(0xFF2C2C2E)
          : const Color(0xFFF2F2F7),
      onTertiaryContainer: isDark ? darkLabel : label,
      error: isDark ? const Color(0xFFFF726B) : const Color(0xFFBC2420),
      onError: onPrimary,
      errorContainer: isDark
          ? const Color(0xFF4A1411)
          : const Color(0xFFFFE5E3),
      onErrorContainer: isDark
          ? CupertinoColors.white
          : const Color(0xFF8A1C17),
      surface: isDark ? darkCardBackground : cardBackground,
      onSurface: isDark ? darkLabel : label,
      surfaceContainerLowest: isDark ? darkGroupedBackground : cardBackground,
      surfaceContainerLow: isDark
          ? const Color(0xFF161618)
          : const Color(0xFFFAFAFC),
      surfaceContainer: isDark
          ? const Color(0xFF1C1C1E)
          : const Color(0xFFF2F2F7),
      surfaceContainerHigh: isDark
          ? const Color(0xFF242426)
          : const Color(0xFFEBEBF0),
      surfaceContainerHighest: isDark
          ? const Color(0xFF2C2C2E)
          : const Color(0xFFE5E5EA),
      onSurfaceVariant: isDark ? darkSecondaryLabel : secondaryLabel,
      outline: isDark ? darkSeparator : separator,
      outlineVariant: isDark
          ? const Color(0x33545458)
          : const Color(0x1F3C3C43),
      shadow: const Color(0xFF000000),
      scrim: const Color(0xFF000000),
      inverseSurface: isDark
          ? const Color(0xFFF2F2F7)
          : const Color(0xFF1C1C1E),
      onInverseSurface: isDark ? label : darkLabel,
      inversePrimary: isDark
          ? const Color(0xFF0062CC)
          : const Color(0xFF66B3FF),
      surfaceTint: Colors.transparent,
    );

    final base = ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      useMaterial3: true,
      fontFamilyFallback: fontFallback,
      scaffoldBackgroundColor: isDark
          ? darkGroupedBackground
          : groupedBackground,
      splashFactory: NoSplash.splashFactory,
      highlightColor: (isDark ? darkLabel : label).withValues(alpha: 0.07),
      cupertinoOverrideTheme: cupertino(brightness, accent: primary),
    );

    return base.copyWith(
      // iOS 不用阴影表达层级，全部压平。
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: isDark ? darkCardBackground : cardBackground,
        foregroundColor: isDark ? darkLabel : label,
        centerTitle: false,
        titleTextStyle: title.copyWith(color: isDark ? darkLabel : label),
      ),
      dividerTheme: DividerThemeData(
        color: isDark ? darkSeparator : separator,
        thickness: hairline,
        space: hairline,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: isDark ? darkLabel : label,
        textColor: isDark ? darkLabel : label,
        minVerticalPadding: 0,
        minTileHeight: rowHeight,
        titleTextStyle: rowTitle.copyWith(color: isDark ? darkLabel : label),
        subtitleTextStyle: caption.copyWith(
          color: isDark ? darkSecondaryLabel : secondaryLabel,
        ),
        leadingAndTrailingTextStyle: caption.copyWith(
          color: isDark ? darkSecondaryLabel : secondaryLabel,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: sectionInset),
      ),
      textTheme: base.textTheme
          .apply(
            bodyColor: isDark ? darkLabel : label,
            displayColor: isDark ? darkLabel : label,
          )
          .copyWith(
            headlineLarge: largeTitle.copyWith(
              color: isDark ? darkLabel : label,
            ),
            titleLarge: title.copyWith(color: isDark ? darkLabel : label),
            titleMedium: rowTitle.copyWith(color: isDark ? darkLabel : label),
            bodyLarge: body.copyWith(color: isDark ? darkLabel : label),
            bodyMedium: subhead.copyWith(
              color: isDark ? darkSecondaryLabel : secondaryLabel,
            ),
            bodySmall: sectionHeader.copyWith(
              color: isDark ? darkSecondaryLabel : secondaryLabel,
            ),
            labelLarge: caption.copyWith(
              color: isDark ? darkSecondaryLabel : secondaryLabel,
            ),
            labelMedium: caption.copyWith(
              color: isDark ? darkSecondaryLabel : secondaryLabel,
            ),
            labelSmall: caption.copyWith(
              color: isDark ? darkTertiaryLabel : tertiaryLabel,
            ),
          ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        },
      ),
      // iOS 的输入框、按钮都不带 Material 的水波纹与胶囊。
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(sectionRadius),
          ),
          textStyle: title.copyWith(color: onPrimary),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(0, 44),
          textStyle: body.copyWith(color: primary),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: Colors.transparent,
        side: BorderSide(
          color: isDark ? darkSeparator : separator,
          width: hairline,
        ),
        shape: const StadiumBorder(),
        labelStyle: subhead,
        elevation: 0,
        pressElevation: 0,
      ),
    );
  }
}
