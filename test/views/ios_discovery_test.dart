import 'package:cc_comic/database/read_record_helper.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/views/categories/category_item.dart';
import 'package:cc_comic/views/categories/category_navigation.dart';
import 'package:cc_comic/views/categories/ios_discovery_view.dart';
import 'package:cc_comic/views/home/continue_reading.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const enabled = CategoryDisplayItem(
    title: '短篇 / 全彩',
    imageUrl: '',
    cacheKey: '',
    key: 'c1',
    enabled: true,
  );
  const web = CategoryDisplayItem(
    title: '网页分类',
    imageUrl: '',
    cacheKey: '',
    key: 'web',
    enabled: false,
  );
  const items = [enabled, web];

  test('native discovery dispatches only visible shortcuts and enabled category identities', () {
    const shortcuts = [CategoryShortcut.rank];
    expect(
      discoveryNativeRoute(
        {'kind': 'shortcut', 'key': 'rank'},
        shortcuts,
        items,
      ),
      '/rank',
    );
    expect(
      discoveryNativeRoute(
        {'kind': 'shortcut', 'key': 'latest'},
        shortcuts,
        items,
      ),
      isNull,
    );
    expect(
      discoveryNativeRoute(
        {'kind': 'category', 'key': 'c1', 'title': '短篇 / 全彩'},
        shortcuts,
        items,
      ),
      categoryComicsRoute(enabled.title),
    );
    expect(
      discoveryNativeRoute(
        {'kind': 'category', 'key': 'c1', 'title': 'not-current'},
        shortcuts,
        items,
      ),
      isNull,
    );
    expect(
      discoveryNativeRoute(
        {'kind': 'category', 'key': 'web', 'title': web.title},
        shortcuts,
        items,
      ),
      isNull,
    );
    expect(
      discoveryNativeRoute({'kind': 'edit'}, shortcuts, items),
      '/visible_categories',
    );
    expect(
      discoveryNativeRoute(
        {'kind': 'route', 'path': '/settings'},
        shortcuts,
        items,
      ),
      isNull,
    );
  });

  test('native discovery gets true displayed page, compact layout insets, but no raw data', () {
    final entry = HomeResumeCandidate(
      HistoryDoc.fromJson({
        'id': 'comic',
        '_id': 'comic',
        'title': '继续读这一本',
        'author': '作者',
        'categories': <String>[],
        'tags': <String>[],
        'pagesCount': 200,
        'epsCount': 12,
        'finished': false,
        'thumb': {
          'fileServer': 'https://example.invalid',
          'path': 'cover',
          'originalName': 'cover',
        },
        'updatedAt': '2025-01-01',
        'createdAt': '2025-01-01',
      }),
      ComicReadRecord(
        cid: 'comic',
        chapterId: 'saved-chapter-raw',
        pageNo: 6,
        chapterTitle: '第 4 话',
      ),
    );
    final payload = IosDiscoverySnapshot(
      resume: HomeResumePresentation(
        entry: entry,
        opening: false,
        failed: false,
        resume: () async {},
        details: () async {},
        refresh: () async {},
      ),
      shortcuts: const [CategoryShortcut.rank],
      categories: items,
      loadingFirstPage: false,
      loadFailed: false,
      allCategoriesHidden: false,
    ).arguments(dark: true, rightToLeft: false, bottomClearance: 84);
    expect(payload['bottomClearance'], 84);
    expect((payload['resume']! as Map)['progress'], '第 4 话 · 第 7 页');
    expect(payload.toString(), isNot(contains('saved-chapter-raw')));
    expect(payload.toString(), isNot(contains('https://example.invalid')));
  });
}
