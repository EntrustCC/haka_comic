import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoColors;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart';
import 'package:haka_comic/providers/theme_mode_provider.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';

class ThemeSwitch extends StatefulWidget {
  const ThemeSwitch({super.key});

  @override
  State<ThemeSwitch> createState() => _ThemeSwitchState();
}

class _ThemeSwitchState extends State<ThemeSwitch>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  double _start = 0;
  double _end = 0;

  static const int itemCount = 3;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    _start = _controller.value;
    _end = target;

    const spring = SpringDescription(mass: 1, stiffness: 550, damping: 15);

    final simulation = SpringSimulation(spring, _start, _end, 0);

    _controller.animateWith(simulation);
  }

  void _handleTap(ThemeModeOption mode) {
    context.themeModeReader.themeMode = mode;
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = context.themeModeSelector((p) => p.themeMode);

    final currentIndex = switch (themeMode) {
      ThemeModeOption.system => 0,
      ThemeModeOption.light => 1,
      ThemeModeOption.dark => 2,
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final totalWidth = constraints.maxWidth;
        final itemWidth = (totalWidth - 10) / itemCount;

        // 正向计算目标位置
        final targetX = currentIndex * itemWidth;

        // 当状态变化时触发物理动画
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_end != targetX) {
            _animateTo(targetX);
          }
        });

        return Container(
          height: 50,
          padding: const EdgeInsets.all(4.0),
          decoration: BoxDecoration(
            // iOS 分段控制器：浅灰凹槽 + 白色滑块，无边框、无阴影。
            color: isDark ? AppTheme.darkFill : AppTheme.fill,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Stack(
            children: [
              AnimatedBuilder(
                animation: _controller,
                builder: (_, _) {
                  return Positioned(
                    left: _controller.value,
                    top: 0,
                    bottom: 0,
                    width: itemWidth,
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF636366)
                            : CupertinoColors.white,
                        borderRadius: BorderRadius.circular(7),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1F000000),
                            blurRadius: 3,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              Row(
                children: ThemeModeOption.values.map((x) {
                  final selected = ThemeModeOption.values.indexOf(x) ==
                      currentIndex;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => _handleTap(x),
                      behavior: HitTestBehavior.opaque,
                      child: Center(
                        child: Text(
                          x.title,
                          style: AppTheme.subhead.copyWith(
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: isDark
                                ? AppTheme.darkLabel
                                : AppTheme.label,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}
