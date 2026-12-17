import 'package:cc_comic/views/reader/widgets/ios_reader_bottom.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uses two compact rows without squeezing slider or touch targets', () {
    const bounds = ReaderBottomGeometry(width: 370, textScale: 1, pages: 17);
    expect(bounds.separateScrubber, isFalse);
    expect(bounds.height, inInclusiveRange(96, 108));
  });

  test(
    'reserves a separate 44 pt scrubber row for small widths or large text',
    () {
      const narrow = ReaderBottomGeometry(width: 290, textScale: 1, pages: 17);
      const large = ReaderBottomGeometry(width: 375, textScale: 2, pages: 17);
      expect(narrow.separateScrubber, isTrue);
      expect(large.separateScrubber, isTrue);
      expect(narrow.height, greaterThanOrEqualTo(144));
      expect(large.height, greaterThan(narrow.height));
      expect(
        const ReaderBottomGeometry(
          width: 290,
          textScale: 2,
          pages: 1,
        ).separateScrubber,
        isFalse,
      );
    },
  );

  test(
    'rejects non-integer, finite bounds and unrelated slider packet values',
    () {
      expect(readerToolbarIndex(3, 17), 3);
      expect(readerToolbarIndex(3.0, 17), 3);
      for (final invalid in [
        null,
        '5',
        3.5,
        double.infinity,
        double.nan,
        -1,
        17,
      ]) {
        expect(readerToolbarIndex(invalid, 17), isNull);
      }
    },
  );
}
