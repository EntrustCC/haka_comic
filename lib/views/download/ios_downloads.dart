part of 'downloads_ui.dart';

/// Single, validated projection of the current worker list for the iOS UI.
/// The bridge accepts task IDs only, never paths, and rechecks eligibility
/// against the live worker state before making changes.
class IosDownloadSnapshot {
  IosDownloadSnapshot(List<ComicDownloadTask> tasks, this.sortOrder)
    : _tasks = {for (final task in tasks) task.comic.id: task};

  final Map<String, ComicDownloadTask> _tasks;
  final DownloadTaskSortOrder sortOrder;

  ComicDownloadTask? task(Object? id) => _tasks[id];

  bool accepts(String action, Object? id) {
    final task = this.task(id);
    if (task == null) return false;
    return switch (action) {
      'artwork' => true,
      'pause' => task.status == DownloadTaskStatus.downloading,
      'resume' =>
        task.status == DownloadTaskStatus.paused ||
            task.status == DownloadTaskStatus.error,
      'read' =>
        task.status == DownloadTaskStatus.completed && task.chapters.isNotEmpty,
      'details' => task.source != DownloadTaskSource.import,
      _ => false,
    };
  }

  Set<String>? selection(Object? ids, {required bool export}) {
    if (ids is! List || ids.isEmpty) return null;
    final validated = <String>{};
    for (final id in ids) {
      final item = task(id);
      if (id is! String ||
          item == null ||
          (export && item.status != DownloadTaskStatus.completed)) {
        return null;
      }
      validated.add(id);
    }
    return validated;
  }

  Map<String, Object> payload() {
    final tasks = _tasks.values.toList();
    final sorted = sortOrder == DownloadTaskSortOrder.oldestFirst
        ? tasks
        : tasks.reversed;
    return {
      'sort': sortOrder.name,
      'rows': [
        for (final item in sorted)
          {
            'id': item.comic.id,
            'title': item.comic.title,
            'status': item.status.name,
            'imported': item.source == DownloadTaskSource.import,
            'readable': accepts('read', item.comic.id),
            'completed': item.completed.clamp(
              0,
              item.total < 0 ? 0 : item.total,
            ),
            'total': item.total < 0 ? 0 : item.total,
            'coverKey': item.comic.image?.cacheKey ?? item.comic.cover,
          },
      ],
    };
  }
}

class _IosDownloads extends StatefulWidget {
  const _IosDownloads({
    required this.snapshot,
    required this.speed,
    required this.status,
    required this.onCommand,
  });

  final IosDownloadSnapshot snapshot;
  final String speed;
  final String status;
  final Future<Object?> Function(MethodCall) onCommand;

  @override
  State<_IosDownloads> createState() => _IosDownloadsState();
}

class _IosDownloadsState extends State<_IosDownloads> {
  MethodChannel? _channel;
  bool _pendingUpdate = false;

  Map<String, Object> get _payload => {
    ...widget.snapshot.payload(),
    'speed': widget.speed,
    'loadStatus': widget.status,
    'dark': Theme.of(context).brightness == Brightness.dark,
    'tint': Theme.of(context).colorScheme.primary.toARGB32(),
  };

  void _created(int id) {
    if (!mounted) return;
    _channel?.setMethodCallHandler(null);
    final channel = MethodChannel('cc_comic/downloads/$id');
    _channel = channel;
    channel.setMethodCallHandler((call) {
      if (!mounted || ModalRoute.of(context)?.isCurrent == false) {
        return Future<Object?>.value();
      }
      return widget.onCommand(call);
    });
    _scheduleUpdate();
  }

  void _scheduleUpdate() {
    if (_channel == null || _pendingUpdate) return;
    _pendingUpdate = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _pendingUpdate = false;
      final channel = _channel;
      if (!mounted || channel == null) return;
      try {
        await channel.invokeMethod<void>('update', _payload);
      } on MissingPluginException {
        // The platform view may already have been disposed during navigation.
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void didUpdateWidget(covariant _IosDownloads oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleUpdate();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleUpdate();
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    _channel = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    resizeToAvoidBottomInset: false,
    body: UiKitView(
      viewType: 'cc_comic/downloads',
      creationParams: _payload,
      creationParamsCodec: const StandardMessageCodec(),
      onPlatformViewCreated: _created,
    ),
  );
}
