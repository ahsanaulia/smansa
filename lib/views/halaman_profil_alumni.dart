import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'halaman_tokoh.dart';
import 'dashboard_page.dart';
import 'profile_page.dart';
import 'login_page.dart';
import 'media_upload_page.dart';
import 'user_riwayat_sekolah.dart';

class HalamanProfilAlumni extends StatefulWidget {
  const HalamanProfilAlumni({super.key});

  @override
  State<HalamanProfilAlumni> createState() => _HalamanProfilAlumniState();
}

class _HalamanProfilAlumniState extends State<HalamanProfilAlumni> {
  bool _isLoading = false;

  // LOGIC PROTEKSI: Sekarang kebal terhadap "YES", "yes ", " Yes", dll.
  Future<void> _checkAccessAndNavigate(
    BuildContext context,
    Widget destination,
  ) async {
    final user = Supabase.instance.client.auth.currentUser;

    // 1. Cek apakah sudah login
    if (user == null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 2. Ambil data alumni_state
      final data = await Supabase.instance.client
          .from('alumni')
          .select('alumni_state')
          .eq('user_id', user.id)
          .maybeSingle();

      if (!mounted) return;

      // OBAT TYPO & SPASI:
      // toString() -> paksa jadi text
      // trim() -> buang spasi liar
      // toLowerCase() -> paksa jadi huruf kecil
      final String status =
          data?['alumni_state']?.toString().trim().toLowerCase() ?? "";

      if (status == 'yes') {
        // Jika diverifikasi (yes/Yes/YES), izinkan masuk
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => destination),
        );
      } else {
        // Jika status selain 'yes', tampilkan dialog
        _showAccessDeniedDialog(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Terjadi kesalahan pengecekan status.")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Dialog Akses Ditolak dengan warna tema IAPIM
  void _showAccessDeniedDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Text(
          "Akses Terbatas",
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            color: const Color.fromARGB(255, 10, 99, 71), // Midnight Emerald
          ),
        ),
        content: Text(
          "Akun Anda belum diverifikasi oleh Admin. Silakan lengkapi biodata atau hubungi pengurus IKA SMANSA.",
          style: GoogleFonts.poppins(color: Colors.black87),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "OK",
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold,
                color: const Color(0xFFD4AF37), // Brushed Gold
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
    const Color brushedGold = Color(0xFFD4AF37);

    return Scaffold(
      backgroundColor: midnightEmerald,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text(
                    "DIREKTORI ALUMNI",
                    style: GoogleFonts.poppins(
                      color: brushedGold,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    children: [
                      _buildMenuTile(
                        context,
                        title: "PROFILE TOKOH IKA SMANSA",
                        subtitle: "Mengenal alumni yang menginspirasi",
                        icon: Icons.stars_rounded,
                        color: brushedGold,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const HalamanTokoh(),
                            ),
                          );
                        },
                      ),
                      _buildMenuTile(
                        context,
                        title: "DATABASE ALUMNI",
                        subtitle: "Cari data teman sejawat",
                        icon: Icons.storage_rounded,
                        color: brushedGold,
                        onTap: () {
                          final currentUser =
                              Supabase.instance.client.auth.currentUser;
                          _checkAccessAndNavigate(
                            context,
                            DashboardPage(
                              user: currentUser,
                              onLogoutSuccess: () => Navigator.pop(context),
                            ),
                          );
                        },
                      ),
                      // TAMBAHKAN CARD MENU BARU DI SINI:
                      _buildMenuTile(
                        context,
                        title: "UPLOAD VIDEO DAN PHOTO PROFIL",
                        subtitle: "Foto & Video profil untuk direktori",
                        icon: Icons.perm_media_rounded,
                        color: brushedGold,
                        onTap: () {
                          // Media bersifat eksklusif, cek akses 'yes' dulu
                          _checkAccessAndNavigate(
                            context,
                            const MediaUploadPage(),
                          );
                        },
                      ),
                      _buildMenuTile(
                        context,
                        title: "LENGKAPI BIODATA",
                        subtitle: "Update informasi terbaru Anda",
                        icon: Icons.assignment_ind_rounded,
                        color: brushedGold,
                        onTap: () {
                          final currentUser =
                              Supabase.instance.client.auth.currentUser;
                          // Untuk biodata, user diizinkan masuk asal sudah login (tidak perlu nunggu 'yes')
                          if (currentUser != null) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ProfilePage(
                                  user: currentUser,
                                  onLogoutSuccess: () async {
                                    await Supabase.instance.client.auth
                                        .signOut();
                                    if (context.mounted) Navigator.pop(context);
                                  },
                                ),
                              ),
                            );
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const LoginPage(),
                              ),
                            );
                          }
                        },
                      ),
                      _buildMenuTile(
                        context,
                        title: "RIWAYAT SEKOLAH & EKSKUL",
                        subtitle: "Input data kelas dan organisasi SMANSA",
                        icon: Icons.history_edu_rounded,
                        color: brushedGold,
                        onTap: () {
                          // Gunakan proteksi akses 'yes' karena ini bagian dari direktori eksklusif
                          _checkAccessAndNavigate(
                            context,
                            const UserRiwayatSekolah(),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            // Indikator Loading
            if (_isLoading)
              Container(
                color: Colors.black45,
                child: const Center(
                  child: CircularProgressIndicator(color: brushedGold),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 10,
        ),
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.1),
          child: Icon(icon, color: color),
        ),
        title: Text(
          title,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: const Color.fromARGB(255, 10, 99, 71),
          ),
        ),
        subtitle: Text(
          subtitle,
          style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[600]),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
