import 'package:flutter_test/flutter_test.dart';
import 'package:izer_kid_voice_ai/main.dart';

void main() {
  group('PitchSettings', () {
    test('keeps values inside supported range', () {
      expect(PitchSettings.normalize(0.5), 1.0);
      expect(PitchSettings.normalize(2.0), 1.65);
      expect(PitchSettings.normalize(1.3), 1.3);
    });
  });
}
