import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

class HalamanSaran extends StatefulWidget {
  final User? user;
  const HalamanSaran({super.key, this.user});

  @override
  State<HalamanSaran> createState() => _HalamanSaranState();
}

class _HalamanSaranState extends State<HalamanSaran> {
  // Controller untuk menangkap input user
  final _titleController = TextEditingController();
  final _saranController = TextEditingController();
  final _imageUrlController = TextEditingController();
  final _supabase = Supabase.instance.client;

  // Daftar Kategori
  String _selectedKategori = 'Saran';
  final List<String> _kategoriOptions = [
    'Opini',
    'Essai',
    'Jurnal Ilmiah',
    'Karya Sastra',
    'Saran'
  ];

  bool _isSending = false;
  bool _isAlumniVerified = false;
  bool _isCheckingStatus = true;

  @override
  void initState() {
    super.initState();
    _checkStatusAndAccess();
  }

  /// Mengecek apakah user adalah alumni yang sudah diverifikasi ('yes')
  Future<void> _checkStatusAndAccess() async {
    if (widget.user == null) {
      if (mounted) setState(() => _isCheckingStatus = false);
      return;
    }
    try {
      final data = await _supabase
          .from('alumni')
          .select('alumni_state')
          .eq('user_id', widget.user!.id)
          .maybeSingle();

      if (mounted) {
        setState(() {
          // Hanya jika alumni_state == 'yes' tombol kirim akan aktif
          _isAlumniVerified = (data != null && data['alumni_state'] == 'yes');
          _isCheckingStatus = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isCheckingStatus = false);
    }
  }

  /// Fungsi Kirim Data ke Tabel 'saran_alumni'
  Future<void> _kirimSaran() async {
    if (widget.user == null) {
      _showSnackBar("Silakan login terlebih dahulu", Colors.orange);
      return;
    }

    if (!_isAlumniVerified) {
      _showSnackBar("Akses Ditolak: Profil Anda belum diverifikasi Admin.", Colors.redAccent);
      return;
    }

    final judul = _titleController.text.trim();
    final konten = _saranController.text.trim();
    final linkGambar = _imageUrlController.text.trim();

    // Validasi input wajib (Semua kategori WAJIB punya judul)
    if (judul.isEmpty) {
      _showSnackBar("Judul kontribusi tidak boleh kosong", Colors.orangeAccent);
      return;
    }
    if (konten.isEmpty) {
      _showSnackBar("Isi tulisan tidak boleh kosong", Colors.orangeAccent);
      return;
    }

    setState(() => _isSending = true);

    try {
      await _supabase.from('saran_alumni').insert({
        'alumni_id': widget.user!.id,
        'kategori': _selectedKategori,
        'judul_saran': judul, // Input judul masuk ke sini
        'isi_saran': konten,
        'picture_url': linkGambar.isEmpty ? null : linkGambar,
        'created_at': DateTime.now().toIso8601String(),
        'is_active': true, // Diset true agar langsung muncul di Live Content
      });

      if (mounted) {
        _titleController.clear();
        _saranController.clear();
        _imageUrlController.clear();
        _showSnackBar("Berhasil! Kontribusi '$_selectedKategori' Anda telah terkirim.", Colors.green);
      }
    } catch (e) {
      _showSnackBar("Gagal mengirim data ke server.", Colors.redAccent);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _showSnackBar(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.poppins(fontSize: 12, color: Colors.white)), 
        backgroundColor: color, 
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Tema Warna IAPIM Custom
    const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
    const Color brushedGold = Color(0xFFD4AF37);
    const Color darkGreenBackground = Color.fromARGB(255, 9, 26, 11);

    return Scaffold(
      backgroundColor: darkGreenBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text("KONTRIBUSI", style: GoogleFonts.poppins(fontSize: 14, letterSpacing: 2, color: Colors.white54)),
        centerTitle: true,
      ),
      body: _isCheckingStatus
          ? const Center(child: CircularProgressIndicator(color: brushedGold))
          : Stack(
              children: [
                // Watermark Logo IAPIM
                Positioned(
                  top: -20,
                  right: -30,
                  child: Opacity(
                    opacity: 0.05,
                    child: Image.asset('assets/image/logoiapim.png', height: 220),
                  ),
                ),
                
                SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Section
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Redaksi Alumni",
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 26,
                                    color: brushedGold,
                                  ),
                                ),
                                Text(
                                  "Ruang ekspresi, gagasan, dan aspirasi.",
                                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.white54),
                                ),
                              ],
                            ),
                          ),
                          Image.asset('assets/image/logoiapim.png', height: 75),
                        ],
                      ),
                      
                      const SizedBox(height: 35),

                      // 1. INPUT KATEGORI
                      _labelField("Jenis Kontribusi"),
                      _buildDropdown(midnightEmerald, brushedGold),
                      
                      const SizedBox(height: 20),

                      // 2. INPUT JUDUL (WAJIB SEMUA)
                      _labelField("Judul Karya / Saran"),
                      TextField(
                        controller: _titleController,
                        style: GoogleFonts.poppins(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                        decoration: _inputDecoration("Tuliskan judul yang kuat dan jelas...", brushedGold),
                      ),

                      const SizedBox(height: 20),

                      // 3. INPUT GAMBAR
                      _labelField("URL Gambar Cover (Opsional)"),
                      TextField(
                        controller: _imageUrlController,
                        style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                        decoration: _inputDecoration("https://link-gambar.com/foto.jpg", brushedGold),
                      ),

                      const SizedBox(height: 20),

                      // 4. INPUT ISI
                      _labelField("Isi Konten / Narasi Lengkap"),
                      TextField(
                        controller: _saranController,
                        maxLines: 12,
                        style: GoogleFonts.poppins(color: Colors.white, fontSize: 13, height: 1.5),
                        decoration: _inputDecoration("Tuliskan pemikiran atau saran Anda di sini...", brushedGold),
                      ),
                      
                      const SizedBox(height: 20),
                      
                      // Info Status Verifikasi
                      if (!_isAlumniVerified) _buildAccessDeniedInfo(),

                      const SizedBox(height: 30),

                      // TOMBOL SUBMIT
                      _buildSubmitButton(brushedGold, midnightEmerald),
                      
                      const SizedBox(height: 50),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  // --- WIDGET COMPONENTS ---

  Widget _labelField(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        label.toUpperCase(),
        style: GoogleFonts.poppins(
          color: const Color(0xFFD4AF37), 
          fontSize: 10, 
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2
        )
      ),
    );
  }

  Widget _buildDropdown(Color dropdownBg, Color gold) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedKategori,
          dropdownColor: dropdownBg,
          isExpanded: true,
          icon: Icon(Icons.arrow_drop_down_circle_outlined, color: gold, size: 20),
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
          items: _kategoriOptions.map((String val) {
            return DropdownMenuItem<String>(value: val, child: Text(val));
          }).toList(),
          onChanged: (val) => setState(() => _selectedKategori = val!),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, Color focusColor) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.poppins(color: Colors.white12, fontSize: 12),
      filled: true,
      fillColor: Colors.white.withOpacity(0.05),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12), 
        borderSide: BorderSide(color: focusColor.withOpacity(0.5), width: 1)
      ),
      contentPadding: const EdgeInsets.all(18),
    );
  }

  Widget _buildAccessDeniedInfo() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.redAccent.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.redAccent.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_person_rounded, color: Colors.redAccent, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              "Anda belum dapat mengirim karya. Pastikan profil Anda sudah diverifikasi oleh Admin.",
              style: GoogleFonts.poppins(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton(Color btnColor, Color textColor) {
    bool canSend = !_isSending && _isAlumniVerified;
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: ElevatedButton(
        onPressed: canSend ? _kirimSaran : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: btnColor,
          disabledBackgroundColor: Colors.white.withOpacity(0.05),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          elevation: 0,
        ),
        child: _isSending
            ? CircularProgressIndicator(color: textColor)
            : Text(
                "PUBLIKASIKAN SEKARANG",
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: canSend ? textColor : Colors.white24,
                  letterSpacing: 1.1
                ),
              ),
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _saranController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }
}