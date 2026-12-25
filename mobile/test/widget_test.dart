import 'package:flutter_test/flutter_test.dart';
import 'package:global_era_erp/models/erp_models.dart';
import 'package:global_era_erp/services/app_settings.dart';

void main() {
  test('StudentModel computes feeDue accurately', () {
    const s = StudentModel(
      id: 'STU-1',
      tgid: 'GETS-01',
      name: 'Test Trainee',
      phone: '9800000000',
      feeAmount: 15000,
      feePaid: 6000,
      admissionDate: '2026-01-01',
    );
    expect(s.feeDue, 9000);
  });

  test('AppSettings exposes 4 Material 3 theme presets', () {
    expect(AppThemePreset.values.length, 4);
    final settings = AppSettings();
    expect(settings.themePreset, AppThemePreset.lightBrand);
  });
}
