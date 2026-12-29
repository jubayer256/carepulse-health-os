import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTextStyles {
  AppTextStyles._();

  static TextTheme buildTextTheme(TextTheme base, {bool isBengali = false}) {
    return isBengali
        ? GoogleFonts.hindSiliguriTextTheme(base)
        : GoogleFonts.plusJakartaSansTextTheme(base);
  }
}
