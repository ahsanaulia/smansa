import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'main_screen.dart';

class CompleteProfilePage extends StatefulWidget {
  final String email;
  final String userId;

  const CompleteProfilePage({super.key, required this.email, required this.userId});

  @override
  State<CompleteProfilePage> createState() => _CompleteProfilePageState();
}

class _CompleteProfilePageState extends State<CompleteProfilePage> {
  final _namaController = TextEditingController();
  final _angkatanController = TextEditingController();
  String _alumniState = 'No';
  bool _isLoading = false;

  static const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
  static const Color brushedGold = Color(0xFFD4AF37);

  Future<void> _save() async {
    final nama = _namaController.text.trim();
    final angkatanStr = _angkatanController.text.trim();

    if (nama.isEmpty || angkatanStr.isEmpty) {
      _showSnackBar("Nama dan Angkatan harus diisi", Colors.orange);
      return;
    }

    setState(() => _isLoading = true);

    try {
      // MENGGUNAKAN UPDATE, BUKAN INSERT
      await Supabase.instance.client
          .from('alumni')
          .update({
            'nama': nama,
            'angkatan': int.tryParse(angkatanStr) ?? 0,
            'alumni_state': _alumniState,
            'status': 'Approved', // Mengubah status menjadi Approved setelah dilengkapi
            // 'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('user_id', widget.userId); // Filter berdasarkan ID user agar tidak duplikat

      if (mounted) {
        _showSnackBar("Profil berhasil diperbarui!", Colors.green);
        // Kembali ke halaman utama
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const MainScreen()),
          (route) => false, // false berarti hapus semua halaman sebelumnya
        );
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar("Gagal memperbarui profil: ${e.toString()}", Colors.red);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.poppins()),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Lengkapi Profil Alumni", 
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold)
        ),
        backgroundColor: midnightEmerald,
        foregroundColor: brushedGold,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: midnightEmerald.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.email_outlined, color: midnightEmerald),
                  const SizedBox(width: 12),
                  Text(
                    widget.email,
                    style: GoogleFonts.poppins(
                      fontSize: 15, 
                      color: midnightEmerald,
                      fontWeight: FontWeight.w500
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            TextField(
              controller: _namaController,
              style: GoogleFonts.poppins(),
              decoration: InputDecoration(
                labelText: "Nama Lengkap",
                prefixIcon: const Icon(Icons.person_outline),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            
            TextField(
              controller: _angkatanController,
              keyboardType: TextInputType.number,
              style: GoogleFonts.poppins(),
              decoration: InputDecoration(
                labelText: "Angkatan (Tahun Lulus)",
                prefixIcon: const Icon(Icons.calendar_today_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 24),
            
            Text(
              "Status Keanggotaan",
              style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: RadioListTile<String>(
                    title: Text("Alumni", style: GoogleFonts.poppins(fontSize: 14)),
                    value: 'Yes',
                    groupValue: _alumniState,
                    activeColor: midnightEmerald,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (val) => setState(() => _alumniState = val!),
                  ),
                ),
                Expanded(
                  child: RadioListTile<String>(
                    title: Text("Umum", style: GoogleFonts.poppins(fontSize: 14)),
                    value: 'No',
                    groupValue: _alumniState,
                    activeColor: midnightEmerald,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (val) => setState(() => _alumniState = val!),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 40),
            
            ElevatedButton(
              onPressed: _isLoading ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: midnightEmerald,
                foregroundColor: brushedGold,
                minimumSize: const Size(double.infinity, 55),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 2,
              ),
              child: _isLoading
                  ? const CircularProgressIndicator(color: brushedGold)
                  : Text(
                      "SIMPAN & LANJUTKAN",
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}