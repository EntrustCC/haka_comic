import 'dart:async';

import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/network/proxy_config.dart';
import 'package:cc_comic/network/utils.dart' show Api, ImageQuality;
import 'package:cc_comic/providers/theme_color_provider.dart';
import 'package:cc_comic/providers/theme_mode_provider.dart';
import 'package:cc_comic/views/settings/browse_mode.dart';
import 'package:cc_comic/views/settings/change_password.dart';
import 'package:cc_comic/views/settings/clear_cache.dart';
import 'package:cc_comic/views/settings/logout.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoTheme, showCupertinoDialog;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

typedef SettingsSurface = Widget Function(
  BuildContext context,
  List<Map<String, Object?>> sections,
  void Function(String, Object?) select,
);

/// Flutter owns preferences and navigation; a single UIKit table presents them.
class IosAppSettings extends StatefulWidget {
  const IosAppSettings({super.key, required this.onOpen, this.surface});

  final Future<void> Function(String) onOpen;
  final SettingsSurface? surface;

  @override
  State<IosAppSettings> createState() => _IosAppSettingsState();
}

class _IosAppSettingsState extends State<IosAppSettings> {
  @override
  Widget build(BuildContext context) {
    final mode = context.themeModeSelector((provider) => provider.themeMode);
    final color = context.themeColorSelector((provider) => provider.themeColor);
    final conf = AppConf();
    return ClearCache(
      rowBuilder: (context, cacheValue, clearCache) => Logout(
        rowBuilder: (context, beginLogout) {
          final handlers = <String, void Function(Object?)>{};
          Map<String, Object?> route(
            String id,
            String title,
            String icon,
            String tint,
            String path, [
            String? value,
          ]) {
            handlers[id] = (_) => unawaited(widget.onOpen(path));
            return {
              'id': id,
              'kind': 'route',
              'title': title,
              'icon': icon,
              'tint': tint,
              'value': ?value,
            };
          }

          Map<String, Object?> action(
            String id,
            String title,
            String icon,
            VoidCallback? handler, {
            String? value,
            bool destructive = false,
          }) {
            handlers[id] = (_) => handler?.call();
            return {
              'id': id,
              'kind': destructive ? 'destructive' : 'action',
              'title': title,
              'icon': icon,
              'value': ?value,
              'enabled': handler != null,
            };
          }

          Map<String, Object?> choice<T>(
            String id,
            String title,
            String icon,
            String tint,
            T selected,
            Map<T, String> labels,
            ValueChanged<T> commit,
          ) {
            final values = labels.keys.toList(growable: false);
            handlers[id] = (payload) {
              if (payload is int &&
                  payload >= 0 &&
                  payload < values.length &&
                  selected != values[payload]) {
                setState(() => commit(values[payload]));
              }
            };
            return {
              'id': id,
              'kind': 'choice',
              'title': title,
              'icon': icon,
              'tint': tint,
              'value': labels[selected],
              'selected': values.indexOf(selected),
              'options': labels.values.toList(growable: false),
            };
          }

          Map<String, Object?> section(
            String title,
            List<Map<String, Object?>> rows,
          ) => {'title': title, 'rows': rows};

          final scale = conf.scale.clamp(.5, 2.0).toDouble();
          handlers['identity'] = (value) {
            if (value is bool && value != conf.needAuth) {
              setState(() => conf.needAuth = value);
            }
          };
          handlers['coverScale'] = (value) {
            if (value is num &&
                value.isFinite &&
                conf.comicBlockMode == ComicBlockMode.simple) {
              setState(
                () => conf.scale = (value.clamp(.5, 2.0) * 10).round() / 10,
              );
            }
          };
          handlers['back'] = (_) => unawaited(Navigator.maybePop(context));

          final visible = conf.visibleCategories;
          final sections = [
            section('外观', [
              choice(
                'appearance',
                '主题模式',
                'circle.lefthalf.filled',
                'blue',
                mode,
                const {
                  ThemeModeOption.system: '跟随系统',
                  ThemeModeOption.light: '浅色',
                  ThemeModeOption.dark: '深色',
                },
                (value) => context.themeModeReader.themeMode = value,
              ),
              choice('accent', '主题颜色', 'paintbrush', 'purple', color, const {
                ThemeColorOption.system: '默认蓝色',
                ThemeColorOption.red: '红色',
                ThemeColorOption.pink: '粉色',
                ThemeColorOption.green: '绿色',
                ThemeColorOption.blue: '蓝色',
                ThemeColorOption.yellow: '黄色',
                ThemeColorOption.orange: '橙色',
                ThemeColorOption.purple: '紫色',
              }, (value) => context.themeColorReader.themeColor = value),
            ]),
            section('浏览与阅读', [
              choice('quality', '图片质量', 'photo', 'purple', conf.imageQuality, {
                for (final value in ImageQuality.values)
                  value: value.displayName,
              }, (value) => conf.imageQuality = value),
              choice(
                'layout',
                '列表样式',
                'rectangle.grid.1x2',
                'blue',
                conf.comicBlockMode,
                {
                  for (final value in ComicBlockMode.values)
                    value: value.displayName,
                },
                (value) => conf.comicBlockMode = value,
              ),
              if (conf.comicBlockMode == ComicBlockMode.simple) ...[
                {
                  'id': 'coverScale',
                  'kind': 'slider',
                  'title': '封面大小',
                  'value': '${(scale * 100).round()}%',
                  'number': scale,
                },
                action(
                  'resetCover',
                  '重置封面大小',
                  'arrow.counterclockwise',
                  scale == 1 ? null : () => setState(() => conf.scale = 1),
                ),
              ],
              choice(
                'pagination',
                '列表加载方式',
                'arrow.up.arrow.down',
                'blue',
                conf.pagination,
                const {true: '分页加载', false: '连续滚动'},
                (value) => conf.pagination = value,
              ),
              route(
                'categories',
                '首页分类',
                'square.grid.2x2',
                'orange',
                '/visible_categories',
                visible.isEmpty ? '全部' : '已选 ${visible.length} 项',
              ),
              route(
                'blocked',
                '内容屏蔽',
                'hand.raised',
                'orange',
                '/block_settings',
              ),
            ]),
            section('网络与存储', [
              route(
                'api',
                'API 服务器',
                'globe',
                'blue',
                '/api_settings',
                conf.api == Api.picacomic ? '官方直连' : 'CDN 中转',
              ),
              route(
                'proxy',
                'SOCKS5 代理',
                'wifi',
                'blue',
                '/proxy_settings',
                conf.proxyConfig.mode == ProxyMode.socks5 ? '已开启' : '已关闭',
              ),
              route(
                'backup',
                'WebDAV 备份',
                'icloud.and.arrow.up',
                'teal',
                '/webdav',
              ),
              action('clear', '清理缓存', 'trash', clearCache, value: cacheValue),
            ]),
            section('账号与隐私', [
              {
                'id': 'identity',
                'kind': 'toggle',
                'title': '身份验证',
                'icon': 'lock.shield',
                'tint': 'green',
                'detail': '打开应用时验证身份',
                'checked': conf.needAuth,
              },
              action(
                'password',
                '修改密码',
                'lock',
                () => unawaited(
                  showCupertinoDialog<void>(
                    context: context,
                    builder: (_) => const ChangePassWordDialog(),
                  ),
                ),
              ),
            ]),
            section('其他', [
              route('logs', '日志', 'doc.text', 'gray', '/logs'),
              route('about', '关于', 'info.circle', 'gray', '/about'),
            ]),
            section('', [
              action(
                'logout',
                '退出登录',
                'rectangle.portrait.and.arrow.right',
                beginLogout,
                destructive: true,
              ),
            ]),
          ];

          void select(String id, Object? value) {
            if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;
            handlers[id]?.call(value);
          }

          return widget.surface?.call(context, sections, select) ??
              _IosSettingsSurface(sections: sections, select: select);
        },
      ),
    );
  }
}

class _IosSettingsSurface extends StatefulWidget {
  const _IosSettingsSurface({required this.sections, required this.select});

  final List<Map<String, Object?>> sections;
  final void Function(String, Object?) select;

  @override
  State<_IosSettingsSurface> createState() => _IosSettingsSurfaceState();
}

class _IosSettingsSurfaceState extends State<_IosSettingsSurface> {
  MethodChannel? _channel;

  Map<String, Object?> get _arguments => {
    'sections': widget.sections,
    'dark': CupertinoTheme.brightnessOf(context) == Brightness.dark,
  };

  @override
  void didUpdateWidget(covariant _IosSettingsSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    unawaited(_update());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_update());
  }

  Future<void> _update() async {
    final channel = _channel;
    if (channel == null) return;
    await channel.invokeMethod<void>('update', _arguments);
  }

  void _created(int id) {
    if (!mounted) return;
    final channel = MethodChannel('cc_comic/app_settings/$id');
    _channel = channel;
    channel.setMethodCallHandler((call) async {
      if (call.method != 'selected' || !mounted) return;
      final payload = call.arguments;
      if (payload is Map && payload['id'] is String) {
        widget.select(payload['id'] as String, payload['value']);
      }
    });
    unawaited(_update());
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UiKitView(
    viewType: 'cc_comic/app_settings',
    creationParams: _arguments,
    creationParamsCodec: const StandardMessageCodec(),
    onPlatformViewCreated: _created,
  );
}
