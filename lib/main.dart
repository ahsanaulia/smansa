
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

// Import Views & Services
import 'views/main_screen.dart';
import 'views/halaman_detail_karya.dart'; 
import 'services/theme_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Mengatur strategi URL agar tidak menggunakan hash (#) yang berlebihan di web
  usePathUrlStrategy();

  await Supabase.initialize(
    url: 'https://lasmepizavdpmagrmtmz.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imxhc21lcGl6YXZkcG1hZ3JtdG16Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzU3MjA4NzgsImV4cCI6MjA5MTI5Njg3OH0.mfb7RCgi5XC4AVHrkPX99WkwRLCto93JWrwGva9l6-o',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Delegasi untuk lokalisasi dan editor Quill
    const delegates = [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      FlutterQuillLocalizations.delegate, 
    ];

    const locales = [
      Locale('id', 'ID'),
      Locale('en', 'US'),
    ];

    return FutureBuilder<Map<String, dynamic>>(
      future: ThemeService().fetchActiveTheme(),
      builder: (context, snapshot) {
        // Tampilan Loading saat tema sedang diambil
        if (!snapshot.hasData) {
          return const MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'IKASMANSA NETWORK',
            localizationsDelegates: delegates,
            supportedLocales: locales,
            home: Scaffold(
              backgroundColor: Color(0xFF0A2A22),
              body: Center(
                child: CircularProgressIndicator(color: Color(0xFFD4AF37)),
              ),
            ),
          );
        }

        // Konfigurasi Tema dari Database
        final themeData = snapshot.data!;
        final Color primary = ThemeService.fromHex(themeData['primary_color']);
        final Color secondary = ThemeService.fromHex(themeData['secondary_color']);
        final Color tertiary = ThemeService.fromHex(themeData['tertiary_color']);
        final String fontName = themeData['display_font'] ?? 'Poppins';

        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'IKASMANSA NETWORK',
          localizationsDelegates: delegates,
          supportedLocales: locales,
          theme: ThemeData(
            useMaterial3: true,
            textTheme: GoogleFonts.getTextTheme(fontName),
            primaryColor: primary,
            scaffoldBackgroundColor: secondary,
            colorScheme: ColorScheme.fromSeed(
              seedColor: primary,
              primary: primary,
              secondary: secondary,
              tertiary: tertiary,
              brightness: Brightness.light, 
            ),
            appBarTheme: AppBarTheme(
              backgroundColor: primary,
              elevation: 0,
              centerTitle: true,
              titleTextStyle: GoogleFonts.getFont(
                fontName,
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              iconTheme: const IconThemeData(color: Colors.white),
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          
          // --- LOGIKA MENANGKAP ID DARI URL (DEEP LINKING) ---
          onGenerateRoute: (settings) {
            final Uri uri = Uri.parse(settings.name ?? '');
            
            // Mencocokkan rute /detail?id=...
            if (uri.path.contains('/detail')) {
              final String? idKarya = uri.queryParameters['id'];

              if (idKarya != null) {
                return MaterialPageRoute(
                  settings: settings,
                  builder: (context) => FutureBuilder(
                    // Mengambil data tunggal dari tabel saran_alumni
                    future: Supabase.instance.client
                        .from('saran_alumni')
                        .select('*, data_penulis:alumni(*)')
                        .eq('id', idKarya)
                        .maybeSingle(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Scaffold(
                          backgroundColor: secondary,
                          body: const Center(
                            child: CircularProgressIndicator(color: Colors.teal),
                          ),
                        );
                      }
                      
                      // Jika data ditemukan, tampilkan Halaman Detail
                      if (snapshot.hasData && snapshot.data != null) {
                        return HalamanDetailKarya(
                          item: snapshot.data as Map<String, dynamic>,
                        );
                      }

                      // Jika ID salah atau data tidak ada, kembali ke Home
                      return const MainScreen();
                    },
                  ),
                );
              }
            }
            
            // Default route jika tidak ada rute yang cocok
            return MaterialPageRoute(
              builder: (context) => const MainScreen(),
            );
          },
          
          // Home tetap didefinisikan sebagai entri utama
          home: const MainScreen(),
        );
      },
    );
  }
}