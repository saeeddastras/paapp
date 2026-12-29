import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/theme/ui_constant.dart';
import 'package:ui_kit/ui_theme.dart';
import 'package:ui_kit/uikit.dart';
import 'package:ui_kit/widgets/ui_snack_bar.dart';

abstract final class AppTheme {
  static const String fontFamily = 'Dana';

  static Future<void> init({bool? isDarkMode}) async {
    final jsonString = await rootBundle.loadString('assets/theme.json');
    final platformDark =
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark;
    final dark = isDarkMode ?? platformDark;

    UiKit.instance
      ..isDarkMode = dark
      ..fontFamily = fontFamily
      ..globalSnackBarPosition = SnackBarPosition.top
      ..jsonData = json.decode(jsonString) as Map<String, dynamic>;

    UiTheme.setDarkMode(dark);
  }

  static ThemeData get light => _decorate(UiTheme.data);
  static ThemeData get dark => _decorate(UiTheme.darkData);

  static ThemeData _decorate(ThemeData base) {
    final radius = BorderRadius.circular(UiConstantsOfTextField.borderRadius);
    return base.copyWith(
      primaryColor: BgColor.primary,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: ContentColor.primary,
        selectionColor: BgColor.primary.withValues(alpha: 0.25),
        selectionHandleColor: ContentColor.primary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BgColor.second,
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: BorderColor.first),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: BorderColor.first),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: BorderColor.inputFill, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: BorderColor.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: BorderColor.danger, width: 1.5),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: BgColor.second,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: BgColor.primary,
        headerForegroundColor: ContentColor.onPrimary,
        dividerColor: BorderColor.divider,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return ContentColor.disable;
          }
          if (states.contains(WidgetState.selected)) {
            return ContentColor.onPrimary;
          }
          return ContentColor.first;
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return BgColor.primary;
          }
          return Colors.transparent;
        }),
        todayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return ContentColor.onPrimary;
          }
          return ContentColor.primary;
        }),
        todayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return BgColor.primary;
          }
          return BgColor.primaryLight;
        }),
        todayBorder: BorderSide(color: BorderColor.primary),
        yearForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return ContentColor.disable;
          }
          if (states.contains(WidgetState.selected)) {
            return ContentColor.onPrimary;
          }
          return ContentColor.first;
        }),
        yearBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return BgColor.primary;
          }
          return Colors.transparent;
        }),
        weekdayStyle: TextStyle(
          color: ContentColor.second,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        confirmButtonStyle: TextButton.styleFrom(
          foregroundColor: ContentColor.primary,
        ),
        cancelButtonStyle: TextButton.styleFrom(
          foregroundColor: ContentColor.second,
        ),
      ),
    );
  }
}
