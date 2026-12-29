import 'package:flutter_test/flutter_test.dart';
import 'package:carepulse_health/core/constants/medical_ranges.dart';

void main() {
  test('MedicalRanges BP evaluation works deterministically', () {
    final normal = MedicalRanges.evaluateBp(118, 78);
    expect(normal.labelEn, 'Normal');

    final high = MedicalRanges.evaluateBp(145, 92);
    expect(high.labelEn, 'High BP (Stage 2)');
  });
}
