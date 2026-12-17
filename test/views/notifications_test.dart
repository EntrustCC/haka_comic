import 'dart:async';

import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/views/notifications/notifications.dart';
import 'package:cc_comic/widgets/ios/ios_settings_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

NotificationDoc makeDoc(String id) => NotificationDoc.fromJson({
  '_id': id,
  'id': id,
  '_redirectId': '',
  'redirectType': '',
  'system': true,
  'title': '系统消息',
  'content': '这是测试通知',
  'created_at': '',
  'updated_at': '2026-12-17T08:00:00Z',
  '_user': '',
  '_sender': {'_id': 'fixture'},
});

NotificationsResponse page(
  int current,
  int pages,
  List<NotificationDoc> docs,
) => NotificationsResponse(
  notifications: NotificationsData(
    docs: docs,
    page: current,
    pages: pages,
    total: docs.length,
    limit: 25,
  ),
);

void main() {
  late Map<String, Object?> state;
  late NativeSettingAction select;
  Widget capture(Map<String, Object?> data, NativeSettingAction action) {
    state = data;
    select = action;
    return const SizedBox.expand();
  }

  testWidgets('native view separates loading, empty and first-page failure', (
    tester,
  ) async {
    final first = Completer<NotificationsResponse>();
    var requests = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Notifications(
          nativeBuilder: capture,
          fetch: (_) {
            if (++requests == 1) return first.future;
            return Future.error(StateError('fixture'));
          },
        ),
      ),
    );
    expect(state['status'], 'loading');
    first.complete(page(1, 0, []));
    await tester.pumpAndSettle();
    expect(state['status'], 'empty');
    expect(state['hasMore'], false);
    select('refresh', null);
    await tester.pumpAndSettle();
    expect(state['status'], 'error');
  });

  testWidgets(
    'append failure preserves rows, retries same page and removes duplicates',
    (tester) async {
      final requests = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Notifications(
            nativeBuilder: capture,
            fetch: (current) async {
              requests.add(current);
              if (current == 1) return page(1, 2, [makeDoc('fixture-1')]);
              if (requests.length == 2) throw StateError('fixture');
              return page(2, 2, [makeDoc('fixture-1'), makeDoc('fixture-2')]);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(state['status'], 'ready');
      expect(state['hasMore'], true);
      select('more', null);
      await tester.pumpAndSettle();
      expect(state['appendError'], true);
      expect(state['items'], hasLength(1));
      select('more', null);
      await tester.pumpAndSettle();
      expect(state['appendError'], false);
      expect(state['items'], hasLength(2));
      expect(state['hasMore'], false);
      expect(requests, [1, 2, 2]);
    },
  );
}
