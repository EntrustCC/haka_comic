import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSwitch;
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoTextField;
import 'package:flutter_test/flutter_test.dart';
import 'package:cc_comic/network/proxy_config.dart';
import 'package:cc_comic/network/proxy_controller.dart';
import 'package:cc_comic/views/settings/proxy_settings.dart';

void main() {
  testWidgets('enables SOCKS5 only after required fields are valid', (
    tester,
  ) async {
    final saved = <ProxyConfig>[];
    final applied = <ProxyConfig>[];
    final controller = ProxyController(
      loadProxy: () => ProxyConfig.direct,
      saveProxy: saved.add,
      applyProxy: applied.add,
    )..start();

    await tester.pumpWidget(
      MaterialApp(home: ProxySettings(controller: controller)),
    );

    expect(find.text('保存'), findsNothing);

    for (final label in ['主机', '端口', '用户名', '密码']) {
      expect(
        tester.getTopLeft(find.text(label)).dx,
        tester.getTopLeft(find.text('启用 SOCKS5 代理')).dx,
        reason: '代理字段和开关标题应对齐',
      );
      expect(
        tester.getSize(find.byKey(ValueKey('proxy-field-$label'))).height,
        greaterThanOrEqualTo(44),
      );
    }

    final hostField = find.byKey(const ValueKey('proxy-field-主机'));
    final portField = find.byKey(const ValueKey('proxy-field-端口'));
    final switchTile = find.byType(CupertinoSwitch);
    expect(
      tester.getTopLeft(switchTile).dy,
      greaterThan(tester.getTopLeft(portField).dy),
    );
    expect(
      tester.getTopLeft(switchTile).dy,
      greaterThan(
        tester.getTopLeft(find.textContaining('SOCKS5 会让代理服务器解析目标域名')).dy,
      ),
    );

    expect(
      tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch)).onChanged,
      isNull,
    );

    await tester.enterText(hostField, '127.0.0.1');
    await tester.pumpAndSettle();
    expect(
      tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch)).onChanged,
      isNull,
    );

    await tester.enterText(portField, '1080');
    await tester.enterText(
      find.byKey(const ValueKey('proxy-field-用户名')),
      'user',
    );
    await tester.enterText(
      find.byKey(const ValueKey('proxy-field-密码')),
      'pass',
    );
    await tester.pumpAndSettle();

    expect(
      tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch)).onChanged,
      isNotNull,
    );
    expect(saved.last, _directWithSavedFields);

    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();

    expect(saved.last, _socks5WithSavedFields);
    expect(applied.last, saved.last);
    expect(_fieldIsEnabled(tester, '主机'), isFalse);
    expect(_fieldIsEnabled(tester, '端口'), isFalse);
    expect(_fieldIsEnabled(tester, '用户名'), isFalse);
    expect(_fieldIsEnabled(tester, '密码'), isFalse);

    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();

    expect(saved.last, _directWithSavedFields);
    expect(_fieldIsEnabled(tester, '主机'), isTrue);
    expect(_fieldIsEnabled(tester, '端口'), isTrue);
    expect(_fieldIsEnabled(tester, '用户名'), isTrue);
    expect(_fieldIsEnabled(tester, '密码'), isTrue);
  });

  testWidgets('keeps manual proxy fields when proxy is disabled', (
    tester,
  ) async {
    final controller = ProxyController(
      loadProxy: () => _directWithSavedFields,
      saveProxy: (_) {},
      applyProxy: (_) {},
    )..start();

    await tester.pumpWidget(
      MaterialApp(home: ProxySettings(controller: controller)),
    );

    expect(_fieldText(tester, '主机'), '127.0.0.1');
    expect(_fieldText(tester, '端口'), '1080');
    expect(_fieldText(tester, '用户名'), 'user');
    expect(_fieldText(tester, '密码'), 'pass');
  });
}

const _directWithSavedFields = ProxyConfig.directWith(
  host: '127.0.0.1',
  port: 1080,
  username: 'user',
  password: 'pass',
);

const _socks5WithSavedFields = ProxyConfig.socks5(
  host: '127.0.0.1',
  port: 1080,
  username: 'user',
  password: 'pass',
);

bool _fieldIsEnabled(WidgetTester tester, String label) {
  return tester
      .widget<CupertinoTextField>(find.byKey(ValueKey('proxy-field-$label')))
      .enabled;
}

String? _fieldText(WidgetTester tester, String label) => tester
    .widget<CupertinoTextField>(find.byKey(ValueKey('proxy-field-$label')))
    .controller
    ?.text;
