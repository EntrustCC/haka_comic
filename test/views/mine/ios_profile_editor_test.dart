import 'dart:typed_data';

import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/utils/request/request.dart';
import 'package:cc_comic/views/mine/ios_profile_editor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sample = User.fromJson({
    '_id': 'do-not-send-private-id',
    'name': '测试读者',
    'email': 'reader@example.invalid',
    'birthday': '2000-01-02',
    'characters': ['阅读', '收藏'],
    'slogan': '测试签名',
    'avatar': {
      'fileServer': 'https://example.invalid',
      'path': 'do-not-send-private-path',
      'originalName': 'avatar.png',
    },
  });

  test('native profile shows all existing fields and has only two edits', () {
    final snapshot = ProfileEditorSnapshot(
      signedIn: true,
      profile: Success(UserProfileResponse(user: sample)),
    );
    final fields = snapshot.fields;
    expect(fields.map((field) => (field.title, field.value, field.action)), [
      ('昵称', '测试读者', null),
      ('哔咔账号', 'reader@example.invalid', null),
      ('出生日期', '2000-01-02', null),
      ('类别', '阅读、收藏', null),
      ('自我介绍', '测试签名', ProfileEditorAction.editSlogan),
    ]);
    expect(snapshot.accepts(ProfileEditorAction.editAvatar), isTrue);
    expect(snapshot.accepts(ProfileEditorAction.editSlogan), isTrue);
    expect(snapshot.accepts(ProfileEditorAction.retry), isFalse);
    expect(profileEditorAction('email'), isNull);
    expect(profileEditorAction({'action': 'editAvatar'}), isNull);
    expect(
      snapshot.arguments(dark: true).toString(),
      isNot(contains('do-not-send')),
    );
  });

  test('loading, error and signed-out never expose stale editable data', () {
    final loading = const ProfileEditorSnapshot(
      signedIn: true,
      profile: Loading(null),
    );
    final failure = ProfileEditorSnapshot(
      signedIn: true,
      profile: Error(StateError('private transport error')),
    );
    final stale = ProfileEditorSnapshot(
      signedIn: false,
      profile: Success(UserProfileResponse(user: sample)),
    );
    final inFlight = ProfileEditorSnapshot(
      signedIn: true,
      profile: Success(UserProfileResponse(user: sample)),
      busy: true,
    );

    expect(loading.arguments(dark: false)['status'], 'loading');
    expect(loading.accepts(ProfileEditorAction.editAvatar), isFalse);
    expect(failure.arguments(dark: false)['status'], 'failed');
    expect(failure.accepts(ProfileEditorAction.retry), isTrue);
    expect(
      failure.arguments(dark: false).toString(),
      isNot(contains('private')),
    );
    final guest = stale.arguments(
      dark: false,
      avatar: Uint8List.fromList([1, 2, 3]),
    );
    expect(guest['status'], 'guest');
    expect(guest['avatar'], isNull);
    expect(guest.toString(), isNot(contains('reader@example.invalid')));
    expect(stale.accepts(ProfileEditorAction.retry), isFalse);
    expect(inFlight.accepts(ProfileEditorAction.editAvatar), isFalse);
    expect(inFlight.accepts(ProfileEditorAction.editSlogan), isFalse);
  });

  test('empty or invalid optional profile data has readable placeholders', () {
    final snapshot = ProfileEditorSnapshot(
      signedIn: true,
      profile: Success(
        UserProfileResponse(
          user: User.fromJson({'_id': 'sample-user', 'birthday': 'not-a-date'}),
        ),
      ),
    );
    expect(snapshot.fields.take(4).map((field) => field.value), [
      '未填写',
      '未填写',
      '未填写',
      '未填写',
    ]);
    expect(snapshot.fields.last.value, '未填写');
  });
}
