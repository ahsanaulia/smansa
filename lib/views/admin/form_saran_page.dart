import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FormSaranPage extends StatefulWidget {
  final Map<String, dynamic> item;
  const FormSaranPage({super.key, required this.item});

  @override
  State<FormSaranPage> createState() => _FormSaranPageState();
}

class _FormSaranPageState extends State<FormSaranPage> {
  final _supabase = Supabase.instance.client;

  late TextEditingController _titleController;
  late TextEditingController _contentController;
  late TextEditingController _imageController;
  late bool _isActive;

  String? _selectedKategori;
  dynamic _selectedAlumniId;

  bool _isSaving = false;
  bool _isLoadingDropdown = true;

  List<Map<String, dynamic>> _kategoriOptions = [];
  List<Map<String, dynamic>> _alumniOptions = [];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.item['judul_saran'] ?? '',
    );
    _contentController = TextEditingController(
      text: widget.item['isi_saran'] ?? '',
    );
    _imageController = TextEditingController(
      text: widget.item['picture_url'] ?? '',
    );
    _isActive = widget.item['is_active'] ?? false;

    // Simpan nilai awal dari widget item
    _selectedKategori = widget.item['kategori'];
    _selectedAlumniId = widget.item['alumni_id'];

    _loadDropdownData();
  }

  Future<void> _loadDropdownData() async {
    try {
      // Ambil data kategori
      final categoriesData = await _supabase
          .from('saran_categories')
          .select('name')
          .eq('is_active', true)
          .order('priority', ascending: false);

      // Ambil user_id dan nama dari tabel alumni (BUKAN alumni_id karena kolom itu tidak ada di tabel alumni)
      final alumniData = await _supabase
          .from('alumni')
          .select('user_id, nama') 
          .not('user_id', 'is', null)
          .order('nama', ascending: true);

      if (mounted) {
        setState(() {
          _kategoriOptions = List<Map<String, dynamic>>.from(categoriesData);
          _alumniOptions = List<Map<String, dynamic>>.from(alumniData);

          // VALIDASI: Pastikan _selectedKategori ada di list
          bool kategoriExists = _kategoriOptions.any((e) => e['name'] == _selectedKategori);
          if (!kategoriExists) _selectedKategori = null;

          // VALIDASI: Cek apakah user_id yang ada di record saran saat ini tersedia di daftar alumni
          // Kita gunakan pembanding .toString() untuk keamanan tipe data Text vs UUID
          bool alumniExists = _alumniOptions.any(
            (e) => e['user_id'].toString() == _selectedAlumniId.toString(),
          );
          if (!alumniExists) {
            _selectedAlumniId = null;
          } else {
            // Pastikan nilai yang terpilih sesuai dengan value di items (String)
            _selectedAlumniId = _selectedAlumniId.toString();
          }

          _isLoadingDropdown = false;
        });
      }
    } catch (e) {
      debugPrint("Error loading dropdown: $e");
      if (mounted) setState(() => _isLoadingDropdown = false);
    }
  }

  Future<void> _updateSaran() async {
    setState(() => _isSaving = true);
    try {
      await _supabase
          .from('saran_alumni')
          .update({
            'judul_saran': _titleController.text.trim(),
            'isi_saran': _contentController.text.trim(),
            'picture_url': _imageController.text.trim().isEmpty
                ? null
                : _imageController.text.trim(),
            'kategori': _selectedKategori,
            'alumni_id': _selectedAlumniId, // Simpan user_id terpilih ke kolom alumni_id
            'is_active': _isActive,
          })
          .eq('id', widget.item['id']);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Perubahan berhasil disimpan"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint("Update error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Gagal menyimpan data"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A6347),
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          "EDIT KONTEN",
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          _isSaving
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(15),
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  ),
                )
              : IconButton(
                  onPressed: _updateSaran,
                  icon: const Icon(Icons.save, color: Color(0xFFD4AF37)),
                ),
        ],
      ),
      body: _isLoadingDropdown
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF0A6347)),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label("Penulis (Alumni)"),
                  DropdownButtonFormField<dynamic>(
                    value: _selectedAlumniId,
                    decoration: _inputDecoration("Pilih Alumni"),
                    items: _alumniOptions.map((e) {
                      return DropdownMenuItem(
                        // Menggunakan user_id sebagai value (identifier unik)
                        value: e['user_id'].toString(),
                        child: Text(
                          e['nama'] ?? 'Tanpa Nama',
                          style: const TextStyle(fontSize: 14),
                        ),
                      );
                    }).toList(),
                    onChanged: (v) {
                      setState(() {
                        _selectedAlumniId = v;
                      });
                    },
                  ),
                  const SizedBox(height: 20),

                  _label("Kategori & Status Publikasi"),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _selectedKategori,
                          decoration: _inputDecoration("Kategori"),
                          items: _kategoriOptions.map((e) {
                            return DropdownMenuItem(
                              value: e['name'].toString(),
                              child: Text(e['name'].toString()),
                            );
                          }).toList(),
                          onChanged: (v) =>
                              setState(() => _selectedKategori = v),
                        ),
                      ),
                      const SizedBox(width: 15),
                      Row(
                        children: [
                          const Text(
                            "Aktif: ",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Switch(
                            value: _isActive,
                            activeColor: Colors.green,
                            onChanged: (v) => setState(() => _isActive = v),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  _label("Judul Karya"),
                  TextField(
                    controller: _titleController,
                    decoration: _inputDecoration("Masukkan Judul..."),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),

                  _label("URL Gambar Cover"),
                  TextField(
                    controller: _imageController,
                    decoration: _inputDecoration("https://..."),
                  ),
                  const SizedBox(height: 20),

                  _label("Isi Konten (Text Only - Support Copy Paste)"),
                  TextField(
                    controller: _contentController,
                    maxLines: null,
                    minLines: 15,
                    keyboardType: TextInputType.multiline,
                    decoration: _inputDecoration(
                      "Paste teks panjang Anda di sini...",
                    ),
                    style: const TextStyle(fontSize: 14, height: 1.5),
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.all(15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _imageController.dispose();
    super.dispose();
  }
}