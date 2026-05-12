import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/alumni_model.dart';
import 'login_page.dart';

class RecordVideoPage extends StatefulWidget {
  // TAMBAHAN PARAMETER AGAR SINKRON DENGAN MAINSCREEN
  final User? user;
  final VoidCallback? onLogoutSuccess;

  const RecordVideoPage({
    super.key, 
    this.user, 
    this.onLogoutSuccess
  });

  @override
  State<RecordVideoPage> createState() => _RecordVideoPageState();
}

class _RecordVideoPageState extends State<RecordVideoPage> {
  final _supabase = Supabase.instance.client;
  Alumni? _alumniData;
  bool _isLoading = true;

  // Theme Colors
  static const Color midnightEmerald = Color(0xFF0A2A22);
  static const Color brushedGold = Color(0xFFD4AF37);

  // NOMOR WA ADMIN
  final String adminWhatsApp = "628123456789"; 

  @override
  void initState() {
    super.initState();
    _loadAlumniProfile();
  }

  Future<void> _loadAlumniProfile() async {
    // Gunakan widget.user dari parameter
    final user = widget.user;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }
    
    try {
      final res = await _supabase.from('alumni').select().eq('email', user.email!).single();
      if (!mounted) return;
      setState(() {
        _alumniData = Alumni.fromMap(res);
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _sendToAdmin(String type) async {
    // Proteksi jika belum login saat menekan tombol
    if (widget.user == null) {
      _showLoginDialog();
      return;
    }

    if (_alumniData == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Data profil belum termuat sempurna."))
      );
      return;
    }

    String message = "";
    if (type == "video") {
      message = "Halo Admin IAPIM, saya ingin update *Video Reels*.\n\n"
                "Nama: ${_alumniData!.namaLengkap}\n"
                "Angkatan: ${_alumniData!.angkatan}\n\n"
                "(Silakan lampirkan video Anda setelah pesan ini)";
    } else {
      message = "Halo Admin IAPIM, saya ingin kirim *Foto Galeri*.\n\n"
                "Nama: ${_alumniData!.namaLengkap}\n"
                "Angkatan: ${_alumniData!.angkatan}\n\n"
                "(Silakan lampirkan foto & captionnya setelah pesan ini)";
    }

    final url = Uri.parse("https://wa.me/$adminWhatsApp?text=${Uri.encodeComponent(message)}");
    
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      _showWarning("Tidak bisa membuka WhatsApp");
    }
  }

  void _showLoginDialog() {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: midnightEmerald,
        title: const Text("Akses Terbatas", style: TextStyle(color: brushedGold)),
        content: const Text("Silakan login terlebih dahulu untuk mengirim konten.", 
          style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text("Batal", style: TextStyle(color: Colors.white38))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: brushedGold),
            onPressed: () {
              Navigator.pop(c);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const LoginPage()));
            },
            child: const Text("Login", style: TextStyle(color: midnightEmerald)),
          ),
        ],
      ),
    );
  }

  void _showWarning(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.redAccent),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(backgroundColor: midnightEmerald, body: Center(child: CircularProgressIndicator(color: brushedGold)));

    return Scaffold(
      backgroundColor: midnightEmerald,
      appBar: AppBar(
        title: const Text("UPDATE KONTEN", style: TextStyle(color: brushedGold, fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: midnightEmerald,
        elevation: 0,
        actions: widget.user != null ? [
          IconButton(icon: const Icon(Icons.logout, color: brushedGold), onPressed: widget.onLogoutSuccess)
        ] : null,
      ),
      body: Padding(
        padding: const EdgeInsets.all(25.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Kirim Konten ke Admin",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 10),
            const Text(
              "Untuk menjaga kualitas aplikasi, pengiriman konten dilakukan melalui verifikasi Admin.",
              style: TextStyle(color: Colors.white38),
            ),
            const SizedBox(height: 40),
            
            _buildAdminOption(
              title: "Update Video Reels",
              subtitle: "Kirim video profil pendek Anda",
              icon: Icons.video_collection,
              color: Colors.redAccent,
              onTap: () => _sendToAdmin("video"),
            ),
            
            const SizedBox(height: 15),
            
            _buildAdminOption(
              title: "Update Foto Galeri",
              subtitle: "Kirim hingga 10 foto & caption",
              icon: Icons.photo_library,
              color: Colors.blueAccent,
              onTap: () => _sendToAdmin("photo"),
            ),
            
            const Spacer(),
            const Center(
              child: Text(
                "Admin akan memproses konten Anda\ndalam waktu maksimal 1x24 jam.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.white24),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildAdminOption({
    required String title, 
    required String subtitle, 
    required IconData icon, 
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha:0.03),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(icon, size: 30, color: color),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white)),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.white38)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.white24),
          ],
        ),
      ),
    );
  }
}