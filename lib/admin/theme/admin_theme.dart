import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminTheme {
  // Warna ini nantinya diambil dari database (tabel settings)
  static Color primaryColor = const Color(0xFF2E7D32); // Default Hijau (Ramadan)

  static ThemeData get themeData {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: primaryColor),
      textTheme: GoogleFonts.poppinsTextTheme(), // Menggunakan Google Fonts Poppins sesuai request
      appBarTheme: AppBarTheme(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
    );
  }
}