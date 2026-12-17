import 'dart:ui' show SemanticsAction;

import 'package:flutter_test/flutter_test.dart';
import 'package:cc_comic/network/models.dart' as net;
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/views/categories/categories_view.dart';
import 'package:cc_comic/views/categories/category_navigation.dart';
import 'package:cc_comic/views/mine/mine_menu_row.dart';
import 'package:cc_comic/views/mine/profile.dart';
import 'package:cc_comic/widgets/ui_avatar.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> showPage(
    WidgetTester tester,
    Widget child, {
    double width = 320,
    double scale = 2,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 880);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.material(Brightness.dark),
        builder: (context, body) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: body!,
        ),
        home: Scaffold(body: child),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'filtered home shortcuts fill the row and expose VoiceOver taps',
    (tester) async {
      CategoryShortcut? opened;
      await showPage(
        tester,
        CategoriesView(
          shortcuts: const [CategoryShortcut.rank, CategoryShortcut.comments],
          categories: const [],
          onRefresh: () async {},
          onEdit: () {},
          onOpenShortcut: (item) => opened = item,
          onOpenCategory: (_) {},
        ),
        width: 390,
        scale: 1,
      );
      final rank = find.byKey(const ValueKey('shortcut-排行榜'));
      final comments = find.byKey(const ValueKey('shortcut-留言板'));
      expect(tester.getRect(rank).left, 16);
      expect(tester.getRect(comments).right, closeTo(374, .5));
      final node = tester.getSemantics(find.bySemanticsLabel('留言板'));
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      node.owner!.performAction(node.id, SemanticsAction.tap);
      expect(opened, CategoryShortcut.comments);
    },
  );

  testWidgets(
    'compact Dynamic Type keeps the full count below the library label',
    (tester) async {
      await showPage(
        tester,
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: MineMenuRow(
            title: '最近浏览',
            icon: Icons.history,
            route: '/history',
            value: '120345',
          ),
        ),
      );
      expect(
        tester.getRect(find.text('120345')).top,
        greaterThanOrEqualTo(tester.getRect(find.text('最近浏览')).bottom),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('profile uses full text width at accessibility sizes', (
    tester,
  ) async {
    await showPage(
      tester,
      ProFile(
        user: net.User.fromJson({
          '_id': 'profile-test',
          'name': '一位读者',
          'slogan': '阅读是日常。',
        }),
      ),
    );
    expect(
      tester.getRect(find.text('一位读者')).top,
      greaterThanOrEqualTo(tester.getRect(find.byType(UiAvatar)).bottom),
    );
    expect(tester.takeException(), isNull);
  });
}
