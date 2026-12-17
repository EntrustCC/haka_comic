import 'package:cc_comic/database/local_favorites_helper.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/views/local_favorites/ios_local_favorites.dart';
import 'package:flutter_test/flutter_test.dart';

class _Store extends Fake implements LocalFavoritesHelper {
  final names = {2: '常看', 8: '新作'};
  final removals = <(String, int)>[];
  final orders = <List<int>>[];
  bool failRead = false;

  @override
  Future<List<LocalFolder>> getFoldersWithCount() async {
    if (failRead) throw StateError('private read error');
    return [
      for (final e in names.entries)
        LocalFolder(
          id: e.key,
          name: e.value,
          comicCount: e.key == 2 ? 1 : 0,
          sortOrder: 0,
          createdAt: '',
          updatedAt: '',
        ),
    ];
  }

  @override
  Future<int> getFavoritedComicCount() async => 1;

  @override
  Future<List<HistoryDoc>> getFolderComics(int? id) async => id == 8
      ? []
      : [
          HistoryDoc.fromJson({
            '_id': 'comic-1',
            'title': '夏日',
            'author': '作者',
            'categories': ['分类'],
            'tags': ['标签'],
            'pagesCount': 42,
            'epsCount': 1,
            'finished': true,
            'thumb': {
              'fileServer': 'https://example.invalid',
              'path': 'sample.png',
              'originalName': 'sample',
            },
            'createdAt': '',
            'updatedAt': '',
          }),
        ];

  @override
  Future<void> deleteFolder(int id) async {
    names.remove(id);
  }

  @override
  Future<bool> createFolder(String name) async {
    names[11] = name;
    return true;
  }

  @override
  Future<void> renameFolder(RenameFolderPayload payload) async {
    names[payload.id] = payload.name;
  }

  @override
  Future<void> removeComicFromFolder(String cid, int folderId) async {
    removals.add((cid, folderId));
  }

  @override
  Future<void> updateFolderOrder(List<int> ids) async {
    orders.add(ids);
  }
}

void main() {
  late _Store db;
  late IosFavoritesStore store;
  setUp(() {
    db = _Store();
    store = IosFavoritesStore(db);
  });

  test(
    'all, filtered, empty and deleted folders preserve current scope',
    () async {
      final state = await store.run('load', {});
      expect(state['selected'], isNull);
      expect(
        (state['comics'] as List).single,
        containsPair('tags', ['标签', '分类']),
      );
      expect(store.comic('comic-1')?.title, '夏日');
      final empty = await store.run('select', {'folder': 8});
      expect(empty['comics'], isEmpty);
      expect(store.comic('comic-1'), isNull);
      expect(empty['selected'], 8);
      final deleted = await store.run('delete', {'folder': 8});
      expect(deleted['selected'], isNull);
      expect(deleted['comics'], hasLength(1));
    },
  );

  test('only an active folder accepts a visible comic removal', () async {
    await store.run('load', {});
    await expectLater(
      store.run('remove', {'folder': 2, 'comic': 'comic-1'}),
      throwsFormatException,
    );
    await store.run('select', {'folder': 2});
    await expectLater(
      store.run('remove', {'folder': 8, 'comic': 'comic-1'}),
      throwsFormatException,
    );
    await expectLater(
      store.run('remove', {'folder': 2, 'comic': 'missing'}),
      throwsFormatException,
    );
    await store.run('remove', {'folder': 2, 'comic': 'comic-1'});
    expect(db.removals, [('comic-1', 2)]);
  });

  test(
    'folder names and reordering are validated before data writes',
    () async {
      await store.run('load', {});
      await expectLater(
        store.run('create', {'name': '   '}),
        throwsFormatException,
      );
      await expectLater(
        store.run('rename', {'folder': 8, 'name': ' 常看 '}),
        throwsFormatException,
      );
      await expectLater(
        store.run('sort', {
          'ids': [8, 8],
        }),
        throwsFormatException,
      );
      await store.run('sort', {
        'ids': [8, 2],
      });
      expect(db.orders, [
        [8, 2],
      ]);
      await store.run('rename', {'folder': 8, 'name': ' 短篇 '});
      await store.run('create', {'name': ' 经典 '});
      expect(db.names[8], '短篇');
      expect(db.names[11], '经典');
    },
  );

  test(
    'recoverable reads keep the last good scope and refresh after retry',
    () async {
      await store.run('load', {});
      db.failRead = true;
      await expectLater(store.run('select', {'folder': 8}), throwsStateError);
      expect(store.comic('comic-1')?.uid, 'comic-1');
      db.failRead = false;
      final result = await store.run('load', {});
      expect(result['selected'], isNull);
      expect(result['total'], 1);
      await expectLater(
        store.run('select', {'folder': 77}),
        throwsFormatException,
      );
    },
  );
}
