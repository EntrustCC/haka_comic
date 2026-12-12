import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('profile uses UiImage instead of extended_image directly', () {
    final profile = File('lib/views/mine/profile.dart').readAsStringSync();
    final avatar = File('lib/widgets/ui_avatar.dart').readAsStringSync();
    expect(profile, contains('UiAvatar('));
    final source = profile + avatar;

    expect(source, contains("package:haka_comic/widgets/ui_image.dart"));
    expect(source, contains('UiImage('));
    expect(
      source,
      isNot(contains("package:extended_image/extended_image.dart")),
    );
    expect(source, isNot(contains('ExtendedNetworkImageProvider')));
  });
}
