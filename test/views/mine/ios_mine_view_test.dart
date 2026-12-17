import 'dart:typed_data';

import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/utils/request/request.dart';
import 'package:cc_comic/views/mine/ios_mine_view.dart';
import 'package:cc_comic/views/mine/reading_library.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('native actions are a closed list of names, not routes or URLs', () {
    expect(mineNativeAction('history'), IosMineAction.history);
    expect(mineNativeAction('profile'), IosMineAction.profile);
    expect(mineNativeAction('/settings'), isNull);
    expect(mineNativeAction('https://example.invalid'), isNull);
    expect(mineNativeAction({'route': '/settings'}), isNull);
    expect(
      IosMineAction.localFavorites.destination(signedIn: true),
      '/local_favorites',
    );
    expect(
      IosMineAction.comments.destination(signedIn: true),
      '/personal_comments',
    );
    expect(
      IosMineAction.profile.destination(signedIn: true),
      '/personal_editor',
    );
    expect(IosMineAction.profile.destination(signedIn: false), '/login');
    expect(IosMineAction.history.destination(signedIn: false), '/history');
    expect(IosMineAction.refresh.destination(signedIn: true), isNull);
  });

  test('native Mine snapshot only sends visible profile and real count', () {
    final user = User.fromJson({
      '_id': 'never-send-user-id',
      'name': '读者',
      'email': 'never-send@example.invalid',
      'level': 7,
      'exp': 19,
      'slogan': '下一页见。',
    });
    final snapshot = IosMineSnapshot(
      signedIn: true,
      profile: Success(UserProfileResponse(user: user)),
      history: const MineCount(value: 0),
      favorites: const MineCount(failed: true),
    );
    final payload = snapshot.arguments(dark: true);
    expect(payload['dark'], isTrue);
    expect(payload['profile'], 'ready');
    expect(payload['name'], '读者');
    expect(payload['profileDetail'], '等级 7 · 经验 19\n下一页见。');
    expect(payload['history'], 0);
    expect(payload['favorites'], isNull);
    expect(payload['favoritesFailed'], isTrue);
    expect(payload.toString(), isNot(contains('never-send')));
  });

  test('signed-out snapshot cannot leak any prior profile, avatar or favorite count', () {
    final payload = IosMineSnapshot(
      signedIn: false,
      profile: Success(
        UserProfileResponse(
          user: User.fromJson({
            '_id': 'old-id',
            'name': '旧账号',
            'avatar': {
              'fileServer': 'https://example.invalid',
              'path': 'prior',
              'originalName': 'x',
            },
          }),
        ),
      ),
      history: const MineCount(value: 5),
      favorites: const MineCount(value: 12),
    ).arguments(dark: false, avatar: Uint8List.fromList([1, 2, 3]));
    expect(payload['profile'], 'guest');
    expect(payload['name'], isNull);
    expect(payload['avatar'], isNull);
    expect(payload['favorites'], isNull);
    expect(payload['history'], 5);
  });
}
