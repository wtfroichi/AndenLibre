import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anden_libre/core/theme/app_theme.dart';
import 'package:anden_libre/core/theme/operator_themes.dart';

void main() {
  test('ADIF themes use adaptive brightness', () {
    expect(AppTheme.lightTheme.brightness, Brightness.light);
    expect(AppTheme.darkTheme.brightness, Brightness.dark);
  });

  test('provides six user palettes while preserving brand colors', () {
    expect(AppTheme.palettes, hasLength(6));
    expect(AppTheme.paletteFor('adif').seedColor, AppTheme.adifTeal);
    expect(
      OperatorThemes.registry[RailOperator.renfe]!.accent,
      const Color(0xFFE20074),
    );
  });
}
