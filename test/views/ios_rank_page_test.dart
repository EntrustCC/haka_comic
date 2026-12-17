import 'dart:async';

import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/providers/block_provider.dart';
import 'package:cc_comic/views/rank/ios_rank_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class _Blocks extends Fake with ChangeNotifier implements BlockProvider {
  @override
  List<K> filterBlockedWords<K extends ComicBase>(List<K> list) =>
      list.where((comic) => comic.uid != 'hidden').toList();
}

Doc _doc(String id) => Doc(
  author: '作者',
  categories: [],
  epsCount: 2,
  finished: true,
  likesCount: 12,
  pagesCount: 34,
  thumb: ImageDetail(
    fileServer: 'https://example.invalid',
    path: id,
    originalName: id,
  ),
  title: id,
  totalViews: 100,
  uid: id,
  tags: [],
);

void main() {
  late Map<String, Object?> state;
  late RankAction send;
  Widget capture(Map<String, Object?> data, RankAction callback) {
    state = data;
    send = callback;
    return const SizedBox.expand();
  }

  Widget wrap(Widget child) => ChangeNotifierProvider<BlockProvider>(
    create: (_) => _Blocks(),
    child: child,
  );

  testWidgets(
    'late daily response cannot overwrite weekly ranking; hidden rows never cross bridge',
    (tester) async {
      final pending = Completer<ComicRankResponse>();
      final requests = <ComicRankType>[];
      await tester.pumpWidget(
        wrap(
          MaterialApp(
            home: IosRankPage(
              nativeBuilder: capture,
              fetchComics: (payload) async {
                requests.add(payload.type);
                if (payload.type == ComicRankType.H24) return pending.future;
                return ComicRankResponse(
                  comics: [_doc('hidden'), _doc('week')],
                );
              },
            ),
          ),
        ),
      );
      expect(state['loading'], isTrue);
      await send('tab', 1);
      await tester.pump();
      expect(state['tab'], 1);
      expect((state['rows'] as List).single['title'], 'week');
      expect(await send('cover', 'hidden'), isNull);
      pending.complete(ComicRankResponse(comics: [_doc('day')]));
      await tester.pumpAndSettle();
      expect((state['rows'] as List).single['title'], 'week');
      await send('tab', 0);
      await send('tab', 9);
      await tester.pump();
      expect((state['rows'] as List).single['title'], 'day');
      expect(requests, [ComicRankType.H24, ComicRankType.D7]);
    },
  );

  testWidgets(
    'native action retries errors and opens only matching known comic or knight',
    (tester) async {
      var attempts = 0;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => IosRankPage(
              nativeBuilder: capture,
              fetchComics: (payload) async {
                if (++attempts == 1) {
                  throw Exception('sensitive server details');
                }
                return ComicRankResponse(comics: [_doc('daily')]);
              },
              fetchKnights: () async => KnightRankResponse(
                users: [
                  User.fromJson({
                    '_id': 'creator',
                    'name': '小北',
                    'comicsUploaded': 7,
                  }),
                ],
              ),
            ),
          ),
          GoRoute(
            path: '/details/:id',
            builder: (_, s) => Text('作品 ${s.pathParameters['id']}'),
          ),
          GoRoute(
            path: '/comics',
            builder: (_, s) => Text('骑士 ${s.uri.queryParameters['ca']}'),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(wrap(MaterialApp.router(routerConfig: router)));
      await tester.pumpAndSettle();
      expect(state['error'], true);
      expect(state.toString(), isNot(contains('sensitive')));
      await send('retry', 0);
      await tester.pumpAndSettle();
      expect(state['error'], false);
      await send('open', 'untrusted');
      expect(router.canPop(), false);
      await send('open', 'daily');
      await tester.pumpAndSettle();
      expect(find.text('作品 daily'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      await send('tab', 3);
      await tester.pumpAndSettle();
      expect((state['rows'] as List).single['title'], '小北');
      await send('open', 'daily');
      expect(router.canPop(), false);
      await send('open', 'creator');
      await tester.pumpAndSettle();
      expect(find.text('骑士 creator'), findsOneWidget);
    },
  );
}
