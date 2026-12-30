import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const primary = Color(0xFF0F52BA);
  static const background = Color(0xFFF4F2ED);
  static const primaryContainer = Color(0xFFE9F0FC);
  static const primaryText = Color(0xFF173B73);

  // Общая палитра студенческого UI; исходные ARGB сохранены.
  static const text = Color(0xFF111111);
  static const textMedium = Color(0xB3111111);
  static const textSecondary = Color(0x9E111111);
  static const textMuted = Color(0x99111111);
  static const textHint = Color(0x88111111);
  static const textDisabled = Color(0x70111111);
  static const onPrimary = Color(0xFFF7FBFC);

  static const error = Color(0xFFB42318);
  static const errorContainer = Color(0xFFFFECEC);
  // Existing high-contrast scanner errors, preserved over the camera preview.
  static const scannerError = Color(0xFFFF5A5F);
  static const onScannerError = Color(0xFFFFB4B4);
  static const warning = Color(0xFFD97706);
  static const warningText = Color(0xFF8A5B00);
  static const warningContainer = Color(0xFFFFF4DC);
  static const success = Color(0xFF1F7A3E);
  static const successContainer = Color(0xFFE7F6EC);
  static const attendanceLate = Color(0xFFB7791F);
  static const attendanceExcused = Color(0xFF718096);

  static const surface = Color(0xFFFFFFFF);
  static const glassSurface = Color(0x9EFFFFFF);
  static const glassBorder = Color(0xDBFFFFFF);
  static const disabledSurface = Color(0x0D111111);
  static const dragHandle = Color(0x38111111);
  static const shadowStrong = Color(0x25000000);
  static const onPrimarySecondary = Color(0xDDF7FBFC);

  static const fieldSurface = Color(0xFFF6F7F9);
  static const dialogSurface = Color(0xFFFAF9F6);
  static const successOnDark = Color(0xFF81C995);
  static const dockShadow = Color(0x17000000);

  // Posts of the public admissions feed.
  static const postText = Color(0xFF101828);
  static const mediaBackdrop = Color(0xFFE9EDF2);
  static const postBorder = Color(0x12101828);
  static const postShadowSoft = Color(0x0A101828);
  static const postShadow = Color(0x29101828);

  static const outline = Color(0x1A111111);
  static const divider = Color(0x10111111);
  static const subtleSurface = Color(0x14111111);
  static const shadow = Color(0x14000000);
  static const shadowSubtle = Color(0x10000000);
  static const shadowSoft = Color(0x0D000000);

  /// Behind dialogs and bottom sheets: 54% black.
  static const modalBarrier = Color(0x8A000000);
}
