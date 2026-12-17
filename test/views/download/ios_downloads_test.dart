import 'package:cc_comic/views/download/background_downloader.dart';
import 'package:cc_comic/views/download/downloads_ui.dart';
import 'package:flutter_test/flutter_test.dart';

ComicDownloadTask task(
  String id, {
  DownloadTaskStatus status = DownloadTaskStatus.completed,
  DownloadTaskSource source = DownloadTaskSource.download,
  int total = 10,
  int completed = 10,
}) =>
    ComicDownloadTask(
        comic: DownloadComic(id: id, title: id, cover: ''),
        chapters: [DownloadChapter(id: '1', title: '第 1 话', order: 1)],
        source: source,
      )
      ..status = status
      ..total = total
      ..completed = completed;

void main() {
  test(
    'native rows preserve sort, clamp counts, and label local import correctly',
    () {
      final snapshot = IosDownloadSnapshot([
        task('old', total: 2, completed: 100),
        task('new', source: DownloadTaskSource.import),
      ], DownloadTaskSortOrder.newestFirst);
      final rows = snapshot.payload()['rows'] as List<Map<String, Object>>;
      expect(rows.map((row) => row['id']), ['new', 'old']);
      expect(rows.first['imported'], isTrue);
      expect(rows.last['completed'], 2);
    },
  );

  test('native task commands reject missing, stale or incompatible IDs', () {
    final snapshot = IosDownloadSnapshot([
      task('active', status: DownloadTaskStatus.downloading),
      task('waiting', status: DownloadTaskStatus.queued),
      task('paused', status: DownloadTaskStatus.paused),
      task('done', source: DownloadTaskSource.import),
    ], DownloadTaskSortOrder.oldestFirst);
    expect(snapshot.accepts('pause', 'active'), isTrue);
    expect(snapshot.accepts('pause', 'paused'), isFalse);
    expect(snapshot.accepts('resume', 'paused'), isTrue);
    expect(snapshot.accepts('resume', 'waiting'), isFalse);
    expect(snapshot.accepts('read', 'waiting'), isFalse);
    expect(snapshot.accepts('read', 'done'), isTrue);
    expect(snapshot.accepts('details', 'done'), isFalse);
    expect(snapshot.accepts('details', 'active'), isTrue);
    expect(snapshot.accepts('artwork', 'missing'), isFalse);
  });

  test(
    'native bulk commands allow deletion but export only known finished tasks',
    () {
      final snapshot = IosDownloadSnapshot([
        task('done'),
        task('active', status: DownloadTaskStatus.downloading),
      ], DownloadTaskSortOrder.oldestFirst);
      expect(snapshot.selection(['done', 'done'], export: true), {'done'});
      expect(snapshot.selection(['done', 'active'], export: true), isNull);
      expect(snapshot.selection(['done', 'active'], export: false), {
        'done',
        'active',
      });
      expect(snapshot.selection(['done', 'missing'], export: false), isNull);
      expect(snapshot.selection([], export: false), isNull);
    },
  );
}
