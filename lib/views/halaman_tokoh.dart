import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class HalamanTokoh extends StatelessWidget {
  const HalamanTokoh({super.key});

  @override
  Widget build(BuildContext context) {
    const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
    const Color brushedGold = Color(0xFFD4AF37);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: midnightEmerald,
        title: Text("PROFIL TOKOH", 
          style: GoogleFonts.poppins(color: brushedGold, fontSize: 14, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.info_outline, size: 60, color: Colors.grey[300]),
            const SizedBox(height: 10),
            Text("Belum ada data", 
              style: GoogleFonts.poppins(color: Colors.grey, fontSize: 14)),
          ],
        ),
      ),
    );
  }
}