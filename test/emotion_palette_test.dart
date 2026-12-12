import 'package:flutter/painting.dart';
import 'package:flutter_application_1/core/constants/emotions.dart';
import 'package:flutter_test/flutter_test.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('kartu emosi: kotak, wajah, garis wajah, dan teks cukup kontras', () {
    expect(Emotions.all.length, 8);
    for (final e in Emotions.all) {
      expect(
        contrast(e.boldColor, e.boldFace),
        greaterThanOrEqualTo(2.2),
        reason: '${e.id}: kotak vs wajah',
      );
      expect(
        contrast(e.boldFace, e.boldFeature),
        greaterThanOrEqualTo(4.0),
        reason: '${e.id}: wajah vs mulut/alis',
      );
      expect(
        contrast(e.boldColor, e.onBold),
        greaterThanOrEqualTo(4.5),
        reason: '${e.id}: kotak vs teks',
      );
    }
  });

  test('setiap perasaan punya warna kotak yang berbeda', () {
    final colors = Emotions.all.map((e) => e.boldColor.toARGB32()).toSet();
    expect(colors.length, Emotions.all.length);
  });
}
