import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ThemeService {
  final _supabase = Supabase.instance.client;

  Future<Map<String, dynamic>> fetchActiveTheme() async {
    try {
      // Ambil tema yang statusnya aktif (is_active = true)
      final data = await _supabase
          .from('app_settings')
          .select()
          .eq('is_active', true)
          .maybeSingle();

      if (data != null) {
        return data;
      }
    } catch (e) {
      debugPrint("Error fetching theme: $e");
    }
    
    // Fallback jika database kosong atau error
    return {
      'primary_color': '#1B5E20', // Hijau IMMIM
      'secondary_color': '#FFFFFF',
      'tertiary_color': '#FFD700',
      'display_font': 'Poppins'
    };
  }

  // Fungsi pembantu untuk mengubah String Hex (#FFFFFF) menjadi Color Flutter
  static Color fromHex(String hexString) {
    final buffer = StringBuffer();
    if (hexString.length == 6 || hexString.length == 7) buffer.write('ff');
    buffer.write(hexString.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }
}