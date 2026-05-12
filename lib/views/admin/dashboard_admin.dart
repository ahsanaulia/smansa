import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
// import 'package:supabase_flutter/supabase_flutter.dart';
import 'kelola_alumni.dart';
import 'kelola_info.dart';
import 'halaman_crud_reels.dart';
import 'halaman_update_livevideo.dart';
import 'halaman_crud_news.dart';
import 'halaman_crud_saran.dart';
import 'halaman_crud_sponsor.dart'; // IMPORT FILE SPONSOR BARU
import 'admin_master_sekolah.dart';

class DashboardAdmin extends StatefulWidget {
  const DashboardAdmin({super.key});

  @override
  State<DashboardAdmin> createState() => _DashboardAdminState();
}

class _DashboardAdminState extends State<DashboardAdmin> {
  // final _supabase = Supabase.instance.client;

  @override
  Widget build(BuildContext context) {
    const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
    const Color brushedGold = Color(0xFFD4AF37);

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 9, 26, 11),
      appBar: AppBar(
        title: Text(
          "PANEL ADMIN IKA SMANSA",
          style: GoogleFonts.poppins(
            color: brushedGold,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        backgroundColor: midnightEmerald,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Manajemen Data",
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),

            // MENU CRUD ALUMNI
            _buildAdminMenu(
              context,
              title: "DATABASE ALUMNI",
              subtitle: "Kelola 18 kolom data alumni",
              icon: Icons.group_work,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const HalamanKelolaAlumni(),
                ),
              ),
            ),

            const SizedBox(height: 15),

            // MENU MASTER KELAS & ORGANISASI (BARU)
            _buildAdminMenu(
              context,
              title: "MASTER KELAS & EKSKUL",
              subtitle: "Atur Nama Kelas & Daftar Organisasi",
              icon: Icons.account_tree_rounded, // Icon hierarki sekolah
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AdminMasterSekolah(),
                ),
              ),
            ),

            // MENU CRUD IKA SMANSA INFO
            _buildAdminMenu(
              context,
              title: "INFO ORGANISASI",
              subtitle: "Kelola Info IKA SMANSA & Konten Tetap",
              icon: Icons.info_outline_rounded,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const HalamanKelolaInfo(),
                ),
              ),
            ),

            const SizedBox(height: 15),

            // MENU CRUD NEWS
            _buildAdminMenu(
              context,
              title: "PORTAL BERITA",
              subtitle: "Utama, Umum, Pengumuman, & Opini",
              icon: Icons.newspaper_rounded,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const HalamanCrudNews(),
                ),
              ),
            ),

            const SizedBox(height: 15),

            // MENU CRUD SARAN / KARYA ALUMNI
            _buildAdminMenu(
              context,
              title: "KARYA ALUMNI & SARAN",
              subtitle: "Moderasi Tulisan & Perbaiki Typo",
              icon: Icons.draw_rounded,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const HalamanCrudSaran(),
                ),
              ),
            ),

            const SizedBox(height: 15),

            // MENU CRUD REELS
            _buildAdminMenu(
              context,
              title: "Reels Halaman Utama",
              subtitle: "Input Video, Deskripsi & Likes Reels",
              icon: Icons.play_circle_outline,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const HalamanCrudReels(),
                ),
              ),
            ),

            const SizedBox(height: 15),

            // MENU UPDATE LIVE VIDEO
            _buildAdminMenu(
              context,
              title: "Update Live Video",
              subtitle: "Kontrol Status & URL Live Streaming",
              icon: Icons.live_tv_rounded,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const HalamanUpdateLiveVideo(),
                ),
              ),
            ),

            const SizedBox(height: 15),

            // MENU CRUD SPONSOR (TAMBAHAN BARU)
            _buildAdminMenu(
              context,
              title: "Manajemen Sponsor",
              subtitle: "Atur Logo & Link Iklan Aplikasi",
              icon: Icons.ads_click_rounded,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const HalamanCrudSponsor(),
                ),
              ),
            ),

            const SizedBox(height: 15),

            // MENU TEMA
            _buildAdminMenu(
              context,
              title: "Pengaturan Tema",
              subtitle: "Ramadan, Agustus, & Warna Aplikasi",
              icon: Icons.palette_rounded,
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Fitur Manajemen Tema akan segera hadir"),
                  ),
                );
              },
            ),
            const SizedBox(height: 30), // Padding bawah agar tidak mepet
          ],
        ),
      ),
    );
  }

  Widget _buildAdminMenu(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color.fromARGB(
                  255,
                  10,
                  99,
                  71,
                ).withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: const Color(0xFFD4AF37), size: 30),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      color: Colors.white54,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white24),
          ],
        ),
      ),
    );
  }
}
