import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../halaman_tokoh.dart';
import '../dashboard_page.dart';
import '../profile_page.dart';
import '../login_page.dart';
import '../media_upload_page.dart';
import '../user_riwayat_sekolah.dart';

class HalamanProfilAlumniWeb extends StatefulWidget {
  final VoidCallback onBack;
  final User? user; // Menerima data user dari Main Screen

  const HalamanProfilAlumniWeb({
    super.key,
    required this.onBack,
    this.user, // Inisialisasi user
  });

  @override
  State<HalamanProfilAlumniWeb> createState() => _HalamanProfilAlumniWebState();
}

class _HalamanProfilAlumniWebState extends State<HalamanProfilAlumniWeb> {
  bool _isLoading = false;

  static const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
  static const Color brushedGold = Color(0xFFD4AF37);
  static const Color softIvory = Color(0xFFFDFDFB);

  // LOGIC PROTEKSI: Menggunakan widget.user agar sinkron dengan Main Screen
  Future<void> _checkAccessAndNavigate(
    BuildContext context,
    Widget destination,
  ) async {
    final user = widget.user;

    if (user == null) {
      if (!context.mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final data = await Supabase.instance.client
          .from('alumni')
          .select('alumni_state')
          .eq('user_id', user.id)
          .maybeSingle();

      if (!mounted) return;

      final String status =
          data?['alumni_state']?.toString().trim().toLowerCase() ?? "";

      if (status == 'yes') {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => destination),
        );
      } else {
        _showAccessDeniedDialog(context);
      }
    } catch (e) {
      debugPrint("Error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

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
            color: midnightEmerald,
          ),
        ),
        content: Text(
          "Akun Anda belum diverifikasi oleh Admin. Silakan lengkapi biodata atau hubungi pengurus IKA SMANSA.",
          style: GoogleFonts.poppins(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              "OK",
              style: TextStyle(color: brushedGold, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: softIvory,
      body: Stack(
        children: [
          Column(
            children: [
              _buildWebAppBar(context),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 60),
                      _buildHeroSection(),

                      // =======================================================
                      // BAGIAN DEBUG STATUS LOGIN (HAPUS JIKA SUDAH OK)
                      // =======================================================
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          border: Border.all(color: Colors.red),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          "STATUS LOGIN = ${widget.user == null ? 'USER BELUM TERDETEKSI (NULL)' : 'USER TERDETEKSI: ${widget.user!.email} (ID: ${widget.user!.id})'}",
                          style: GoogleFonts.poppins(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),

                      // =======================================================
                      const SizedBox(height: 50),
                      _buildMenuGrid(context),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (_isLoading)
            Container(
              color: Colors.black26,
              child: const Center(
                child: CircularProgressIndicator(color: brushedGold),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildWebAppBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: widget.onBack,
            icon: const Icon(
              Icons.arrow_back_ios_new,
              size: 18,
              color: midnightEmerald,
            ),
          ),
          const SizedBox(width: 20),
          Image.asset('assets/image/logoiapim.png', height: 140),
          const Spacer(),
          Text(
            "IKA SMANSA DIGITAL NETWORK",
            style: GoogleFonts.poppins(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
              color: Colors.black26,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSection() {
    return Column(
      children: [
        Text(
          "DIREKTORI ALUMNI",
          style: GoogleFonts.poppins(
            fontSize: 45,
            fontWeight: FontWeight.w900,
            color: midnightEmerald,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: 60,
          height: 4,
          decoration: BoxDecoration(
            color: brushedGold,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          "Pusat informasi, database, dan pengembangan karir alumni IKA SMANSA.",
          style: GoogleFonts.poppins(fontSize: 16, color: Colors.black45),
        ),
      ],
    );
  }

  Widget _buildMenuGrid(BuildContext context) {
    return Wrap(
      spacing: 30,
      runSpacing: 30,
      alignment: WrapAlignment.center,
      children: [
        _buildKolosalCard(
          context: context,
          title: "PROFILE TOKOH",
          desc:
              "Mengenal profil alumni yang memberikan dampak luas bagi bangsa.",
          icon: Icons.stars_rounded,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (c) => const HalamanTokoh()),
          ),
        ),
        _buildKolosalCard(
          context: context,
          title: "DASHBOARD DATABASE ALUMNI",
          desc: "Eksplorasi data alumni lintas angkatan dan wilayah.",
          icon: Icons.storage_rounded,
          onTap: () {
            // DEBUG: Cek sebelum pindah
            print(
              "DEBUG: Menuju Dashboard dengan User ID = ${widget.user?.id}",
            );

            _checkAccessAndNavigate(
              context,
              DashboardPage(
                user: widget.user, // Pastikan ini widget.user
                onLogoutSuccess: () => Navigator.pop(context),
              ),
            );
          },
        ),
        _buildKolosalCard(
          context: context,
          title: "UPLOAD VIDEO DAN PHOTO PROFIL",
          desc:
              "Upload foto profil dan video perkenalan untuk direktori digital.",
          icon: Icons.perm_media_rounded,
          onTap: () {
            // Kita gunakan proteksi akses yang sama
            _checkAccessAndNavigate(context, const MediaUploadPage());
          },
        ),
        _buildKolosalCard(
          context: context,
          title: "UPDATE BIODATA ANDA",
          desc:
              "Pastikan data profesional Anda tersinkronisasi di sistem kami.",
          icon: Icons.assignment_ind_rounded,
          isPrimary: true,
          onTap: () {
            // DEBUG: Cek sebelum pindah
            print(
              "DEBUG: Menuju ProfilePage dengan User ID = ${widget.user?.id}",
            );

            if (widget.user != null) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ProfilePage(
                    user: widget.user!, // Gunakan widget.user! secara eksplisit
                    onLogoutSuccess: () async {
                      await Supabase.instance.client.auth.signOut();
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
                ),
              );
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const LoginPage()),
              );
            }
          },
        ),
        _buildKolosalCard(
          context: context,
          title: "RIWAYAT KESISWAAN & EKSKUL",
          desc:
              "Lengkapi data riwayat kelas dan pengalaman organisasi Anda selama di SMANSA.",
          icon: Icons.history_edu_rounded,
          onTap: () {
            _checkAccessAndNavigate(context, const UserRiwayatSekolah());
          },
        ),
      ],
    );
  }

  Widget _buildKolosalCard({
    required BuildContext context,
    required String title,
    required String desc,
    required IconData icon,
    required VoidCallback onTap,
    bool isPrimary = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 300,
        height: 220,
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          color: isPrimary ? midnightEmerald : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
          border: isPrimary ? null : Border.all(color: Colors.grey.shade100),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: isPrimary ? brushedGold : midnightEmerald,
              size: 32,
            ),
            const Spacer(),
            Text(
              title,
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: isPrimary ? Colors.white : midnightEmerald,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              desc,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: isPrimary ? Colors.white70 : Colors.black45,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
