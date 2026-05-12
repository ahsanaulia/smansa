import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../login_page.dart';

class HalamanSaranWeb extends StatefulWidget {
  final User? user;
  final VoidCallback onBack;

  const HalamanSaranWeb({super.key, required this.user, required this.onBack});

  @override
  State<HalamanSaranWeb> createState() => _HalamanSaranWebState();
}

class _HalamanSaranWebState extends State<HalamanSaranWeb> {
  final _titleController = TextEditingController();
  final _saranController = TextEditingController();
  final _imageUrlController = TextEditingController();

  final _supabase = Supabase.instance.client;

  static const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
  static const Color brushedGold = Color(0xFFD4AF37);
  static const Color softIvory = Color(0xFFFDFDFB);
  static const Color deepForest = Color.fromARGB(255, 9, 26, 11);

  String _selectedKategori = 'Saran';
  List<String> _kategoriOptions = ['Saran'];

  bool _isSending = false;
  bool _isAlumniVerified = false;
  bool _isCheckingStatus = true;

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    await _checkStatusAndAccess();
    await _fetchDynamicCategories();
  }

  Future<void> _fetchDynamicCategories() async {
    try {
      final data = await _supabase
          .from('saran_categories')
          .select('name')
          .eq('is_active', true)
          .order('priority', ascending: true);

      if (mounted && data != null) {
        setState(() {
          _kategoriOptions = (data as List)
              .map((e) => e['name'].toString())
              .toList();

          if (_kategoriOptions.isNotEmpty) {
            _selectedKategori = _kategoriOptions.first;
          }
        });
      }
    } catch (e) {
      debugPrint("Error fetching categories: $e");
    }
  }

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
          _isAlumniVerified = (data != null && data['alumni_state'] == 'yes');
          _isCheckingStatus = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isCheckingStatus = false);
    }
  }

  Future<void> _kirimSaran() async {
    if (widget.user == null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
      );
      return;
    }

    if (!_isAlumniVerified) {
      _showSnackBar(
        "Akses Ditolak: Profil Anda belum diverifikasi Admin.",
        Colors.redAccent,
      );
      return;
    }

    final judul = _titleController.text.trim();
    final konten = _saranController.text.trim();

    if (judul.isEmpty) {
      _showSnackBar("Judul kontribusi wajib diisi", Colors.orangeAccent);
      return;
    }

    if (konten.isEmpty) {
      _showSnackBar("Konten tulisan tidak boleh kosong", Colors.redAccent);
      return;
    }

    setState(() => _isSending = true);

    try {
      await _supabase.from('saran_alumni').insert({
        'alumni_id': widget.user!.id,
        'kategori': _selectedKategori,
        'judul_saran': judul,
        'isi_saran': konten,
        'picture_url': _imageUrlController.text.trim().isEmpty
            ? null
            : _imageUrlController.text.trim(),
        'created_at': DateTime.now().toIso8601String(),
        'is_active': false,
      });

      if (mounted) {
        _titleController.clear();
        _saranController.clear();
        _imageUrlController.clear();

        _showSnackBar(
          "Kontribusi $_selectedKategori Anda berhasil dikirim!",
          Colors.green,
        );
      }
    } catch (e) {
      _showSnackBar("Gagal mengirim data.", Colors.redAccent);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _showSnackBar(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: GoogleFonts.poppins(fontSize: 13, color: Colors.white),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        width: 400,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: softIvory,
      body: Column(
        children: [
          _buildWebAppBar(),
          Expanded(
            child: _isCheckingStatus
                ? const Center(
                    child: CircularProgressIndicator(color: midnightEmerald),
                  )
                : SingleChildScrollView(
                    child: Center(
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 1200),
                        padding: const EdgeInsets.symmetric(
                          vertical: 20,
                          horizontal: 20,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 4, child: _buildInfoSidebar()),
                            const SizedBox(width: 60),
                            Expanded(flex: 7, child: _buildFormSection()),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildWebAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10),
        ],
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          TextButton.icon(
            onPressed: widget.onBack,
            icon: const Icon(
              Icons.arrow_back_ios_new,
              size: 14,
              color: midnightEmerald,
            ),
            label: Text(
              "KEMBALI",
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: midnightEmerald,
              ),
            ),
          ),
          const Spacer(),
          const Text(
            "LOGO DISINI",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          Text(
            "REDAKSI ALUMNI IKA SMANSA",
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

  Widget _buildInfoSidebar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "RUANG\nKONTRIBUSI",
          style: GoogleFonts.poppins(
            fontSize: 48,
            fontWeight: FontWeight.w900,
            color: deepForest,
            height: 1.0,
          ),
        ),
        const SizedBox(height: 25),
        Container(width: 60, height: 6, color: brushedGold),
        const SizedBox(height: 35),
        Text(
          "Sampaikan ide, gagasan, atau saran Anda. Setiap tulisan yang masuk akan dikurasi oleh tim Redaksi IKA SMANSA sebelum ditampilkan pada beranda publik.",
          style: GoogleFonts.poppins(
            fontSize: 16,
            color: Colors.black54,
            height: 1.8,
          ),
        ),
      ],
    );
  }

  Widget _buildFormSection() {
    return Container(
      padding: const EdgeInsets.all(50),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 50,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _labelField("Kategori Kontribusi"),
          _buildDropdown(),
          const SizedBox(height: 25),

          _labelField("Judul Kontribusi"),
          _buildTextField(
            _titleController,
            "Contoh: Peran Alumni dalam Transformasi Digital",
            1,
            isBold: true,
          ),
          const SizedBox(height: 25),

          _labelField("Link Gambar Cover (Opsional)"),
          _buildTextField(
            _imageUrlController,
            "https://link-gambar.com/header.jpg",
            1,
          ),

          const SizedBox(height: 25),

          _labelField("Isi Konten / Narasi"),
          _buildTextField(
            _saranController,
            "Tuliskan isi karya atau aspirasi Anda di sini...",
            12,
          ),

          const SizedBox(height: 40),

          if (!_isAlumniVerified) _buildAccessWarning(),

          _buildSubmitButton(),
        ],
      ),
    );
  }

  Widget _buildDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: softIvory,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedKategori,
          isExpanded: true,
          dropdownColor: Colors.white,
          icon: const Icon(Icons.keyboard_arrow_down, color: midnightEmerald),
          items: _kategoriOptions
              .map(
                (v) => DropdownMenuItem(
                  value: v,
                  child: Text(
                    v,
                    style: GoogleFonts.poppins(fontSize: 14, color: deepForest),
                  ),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _selectedKategori = v!),
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String hint,
    int lines, {
    bool isBold = false,
  }) {
    return TextField(
      controller: controller,
      maxLines: lines,
      style: GoogleFonts.poppins(
        fontSize: 14,
        fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
        color: deepForest,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.poppins(
          color: Colors.black12,
          fontWeight: FontWeight.normal,
        ),
        filled: true,
        fillColor: softIvory,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade100),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade100),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: brushedGold, width: 1.5),
        ),
        contentPadding: const EdgeInsets.all(20),
      ),
    );
  }

  Widget _buildAccessWarning() {
    return Container(
      padding: const EdgeInsets.all(15),
      margin: const EdgeInsets.only(bottom: 25),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.redAccent.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.lock_person_rounded,
            color: Colors.redAccent,
            size: 22,
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              "Hanya alumni yang sudah diverifikasi Admin yang dapat mengirimkan kontribusi.",
              style: GoogleFonts.poppins(
                color: Colors.redAccent,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    bool isEnabled = !_isSending && _isAlumniVerified;

    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton(
        onPressed: isEnabled ? _kirimSaran : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: midnightEmerald,
          disabledBackgroundColor: Colors.grey.shade200,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        child: _isSending
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Text(
                "KIRIM KE REDAKSI",
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  color: isEnabled ? Colors.white : Colors.black26,
                  letterSpacing: 1.5,
                ),
              ),
      ),
    );
  }

  Widget _labelField(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 2),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: midnightEmerald,
          letterSpacing: 0.5,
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