import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/alumni_model.dart';
import 'package:intl/intl.dart'; // Tambahkan intl di pubspec.yaml untuk format tanggal

class AlumniDetailPage extends StatelessWidget {
  final Alumni alumni;

  const AlumniDetailPage({super.key, required this.alumni});

  // Warna Tema IAPIM
  static const Color midnightEmerald = Color.fromARGB(255, 9, 26, 11);
  static const Color brushedGold = Color(0xFFD4AF37);

  @override
  Widget build(BuildContext context) {
    // Pola URL sesuai instruksi: https://iapim.id/storage/avatars/
    final String avatarUrl = alumni.profileUrl != null && alumni.profileUrl!.isNotEmpty
    ? "${alumni.profileUrl}?v=${DateTime.now().millisecondsSinceEpoch}"
    : "https://ui-avatars.com/api/?name=${alumni.namaLengkap}&background=random";

    return Scaffold(
      backgroundColor: midnightEmerald,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: brushedGold, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "PROFIL ALUMNI",
          style: GoogleFonts.poppins(
            color: brushedGold,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        backgroundColor: midnightEmerald,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- BAGIAN HEADER (AVATAR & NAMA) ---
            Center(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: brushedGold.withOpacity(0.5), width: 2),
                    ),
                    child: CircleAvatar(
                      radius: 55,
                      backgroundColor: Colors.white.withOpacity(0.05),
                      backgroundImage: NetworkImage(avatarUrl),
                      onBackgroundImageError: (exception, stackTrace) => const Icon(Icons.person, color: brushedGold),
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    alumni.namaLengkap,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (alumni.nomorAlumni != null)
                    Text(
                      "ID: ${alumni.nomorAlumni}",
                      style: GoogleFonts.poppins(color: brushedGold.withOpacity(0.7), fontSize: 12),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 35),

            // --- SEKSI 1: AKADEMIK  ---
            _buildSectionTitle("Informasi Akademik"),
            _buildInfoTile("Nama Panggilan", alumni.panggilan ?? "-"),
            _buildInfoTile("Jenis Kelamin", alumni.jenisKelamin ?? "-"),
            _buildInfoTile("Agama", alumni.agama ?? "-"),
            _buildInfoTile("Tempat Lahir", alumni.tempatLahir ?? "-"),
            _buildInfoTile("Tanggal Lahir", alumni.tanggalLahir != null 
                ? DateFormat('dd MMMM yyyy').format(alumni.tanggalLahir!) 
                : "-"),
            _buildInfoTile("Masuk Tahun", "${alumni.masukthn ?? '-'}"),
            _buildInfoTile("Tahun Lulus", "${alumni.angkatan ?? '-'}"),
            _buildInfoTile("Asal Kabupaten", alumni.kabupatenasal ?? "-"),

            const SizedBox(height: 25),

            // --- SEKSI 2: KARIR & VISI ---
            _buildSectionTitle("Karir, Visi & Minat"),
            _buildInfoTile("Kategori Profesi", alumni.kategoriprofesi ?? "-"),
            _buildInfoTile("Pekerjaan Spesifik", alumni.profesi ?? "-"),
            _buildInfoTile("Lembaga / Instansi", alumni.lembaga ?? "-"),
            _buildLongInfoTile("Visi Profesional", alumni.visiProfesional ?? "-"),
            _buildLongInfoTile("Minat / Interest", alumni.minatInterest ?? "-"),

            const SizedBox(height: 25),

            // --- SEKSI 3: SOSIAL & POLITIK ---
            _buildSectionTitle("Sosial & Politik"),
            _buildInfoTile("Bahasa Dikuasai", alumni.bahasaDikuasai ?? "-"),
            _buildInfoTile("Political Interest", alumni.politicalInterest ?? "-"),
            _buildInfoTile("Afiliasi Politik", alumni.afiliasiPolitik ?? "-"),
            _buildLongInfoTile("Organisasi Eksternal", alumni.organisasiEksternal ?? "-"),

            const SizedBox(height: 25),

            // --- SEKSI 4: KONTAK & DOMISILI ---
            _buildSectionTitle("Kontak & Lokasi"),
            _buildInfoTile("WhatsApp", alumni.whatsapp ?? "-"),
            _buildInfoTile("Email", alumni.email),
            _buildInfoTile("Kota", alumni.kota ?? "-"),
            _buildInfoTile("Negara", alumni.negara ?? "-"),
            _buildLongInfoTile("Alamat Lengkap", alumni.alamat ?? "-"),

            const SizedBox(height: 25),

            // --- SEKSI 5: PERSONAL ---
            _buildSectionTitle("Personal"),
            _buildInfoTile("Hobi", alumni.hobi ?? "-"),
            _buildLongInfoTile("Bio / Caption", alumni.caption ?? "-"),
            
            const SizedBox(height: 50), 
          ],
        ),
      ),
    );
  }

  // --- WIDGET HELPER: JUDUL SEKSI ---
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Row(
        children: [
          Container(width: 4, height: 15, color: brushedGold),
          const SizedBox(width: 8),
          Text(
            title.toUpperCase(),
            style: GoogleFonts.poppins(
              color: brushedGold,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  // --- WIDGET HELPER: BARIS INFORMASI ---
  Widget _buildInfoTile(String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(color: Colors.white38, fontSize: 13),
          ),
          const SizedBox(width: 15),
          Flexible(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // --- WIDGET HELPER: INFORMASI PANJANG ---
  Widget _buildLongInfoTile(String label, String value) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(color: Colors.white38, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.poppins(
              color: Colors.white.withOpacity(0.9),
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}