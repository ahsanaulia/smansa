import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FormNewsPage extends StatefulWidget {
  final Map<String, dynamic>? item;
  const FormNewsPage({super.key, this.item});

  @override
  State<FormNewsPage> createState() => _FormNewsPageState();
}

class _FormNewsPageState extends State<FormNewsPage> {
  final _supabase = Supabase.instance.client;
  
  late TextEditingController titleCtrl;
  late TextEditingController imgUrlCtrl;
  late TextEditingController contentCtrl; 
  
  // Data Kategori Dinamis
  List<String> categories = [];
  String? selectedCategory;
  bool _isLoading = true; // Set true saat awal untuk loading kategori

  @override
  void initState() {
    super.initState();
    titleCtrl = TextEditingController(text: widget.item?['title'] ?? '');
    imgUrlCtrl = TextEditingController(text: widget.item?['image_url'] ?? '');
    contentCtrl = TextEditingController(text: widget.item?['content'] ?? '');
    
    _loadCategories();
  }

  // --- AMBIL DATA DARI TABEL NEWS_CATEGORIES ---
  Future<void> _loadCategories() async {
    try {
      final data = await _supabase
          .from('news_categories')
          .select('name')
          .eq('is_active', true)
          .order('priority', ascending: true);

      if (data != null) {
        final List<String> fetchedCats = (data as List).map((e) => e['name'].toString()).toList();
        
        setState(() {
          categories = fetchedCats;
          
          // Logika penentuan selectedCategory
          if (widget.item != null && widget.item?['category'] != null) {
            String dbValue = widget.item!['category'].toString().trim();
            // Cek apakah kategori lama masih ada di daftar aktif
            selectedCategory = categories.contains(dbValue) ? dbValue : (categories.isNotEmpty ? categories.first : null);
          } else {
            selectedCategory = categories.isNotEmpty ? categories.first : null;
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      _showSnack("Gagal memuat kategori: $e", Colors.red);
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    imgUrlCtrl.dispose();
    contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpanData() async {
    if (titleCtrl.text.trim().isEmpty) {
      _showSnack("Judul wajib diisi", Colors.orange);
      return;
    }

    if (selectedCategory == null) {
      _showSnack("Pilih kategori terlebih dahulu", Colors.orange);
      return;
    }

    if (contentCtrl.text.trim().isEmpty) {
      _showSnack("Isi berita tidak boleh kosong", Colors.orange);
      return;
    }

    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      _showSnack("Sesi habis, silakan login ulang", Colors.red);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final payload = {
        'title': titleCtrl.text.trim(),
        'category': selectedCategory,
        'content': contentCtrl.text.trim(),
        'image_url': imgUrlCtrl.text.trim().isEmpty ? null : imgUrlCtrl.text.trim(),
        'author_id': userId,
      };

      if (widget.item == null) {
        await _supabase.from('news').insert(payload);
      } else {
        await _supabase.from('news').update(payload).eq('id', widget.item!['id']);
      }
      
      if (mounted) {
        _showSnack("Berita Berhasil Disimpan!", Colors.green);
        Navigator.pop(context, true); // Kirim 'true' agar halaman daftar di-refresh
      }
    } catch (e) {
      _showSnack("Gagal simpan: $e", Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.poppins(fontSize: 12)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5), 
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: const Color(0xFF0A6347),
        title: Text(widget.item == null ? "BUAT BERITA BARU" : "EDIT BERITA", 
          style: GoogleFonts.poppins(color: const Color(0xFFD4AF37), fontSize: 14, fontWeight: FontWeight.bold)),
        actions: [
          if (!_isLoading)
            IconButton(
              onPressed: _simpanData, 
              icon: const Icon(Icons.save, color: Color(0xFFD4AF37))
            )
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF0A6347)))
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLabel("Informasi Utama"),
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.black12)
                  ),
                  child: Column(
                    children: [
                      _buildTextField(titleCtrl, "Judul Berita", Icons.title, isBold: true),
                      const Divider(height: 20),
                      
                      // Dropdown Dinamis dari Database
                      DropdownButtonFormField<String>(
                        initialValue: selectedCategory,
                        isExpanded: true,
                        style: GoogleFonts.poppins(fontSize: 14, color: Colors.black),
                        items: categories.map((c) => DropdownMenuItem(
                          value: c, 
                          child: Text(c, style: GoogleFonts.poppins(fontSize: 14))
                        )).toList(),
                        onChanged: (val) => setState(() => selectedCategory = val),
                        decoration: _inputDecoration("Kategori Berita", Icons.category),
                      ),
                      
                      const Divider(height: 20),
                      _buildTextField(imgUrlCtrl, "URL Gambar / Video YouTube", Icons.link),
                    ],
                  ),
                ),
                const SizedBox(height: 25),
                _buildLabel("Isi Berita"),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.black12)
                  ),
                  child: TextField(
                    controller: contentCtrl,
                    maxLines: null,
                    minLines: 15,
                    style: GoogleFonts.poppins(fontSize: 14, height: 1.6),
                    decoration: const InputDecoration(
                      hintText: "Tulis isi berita di sini...",
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.all(10)
                    ),
                  ),
                ),
                const SizedBox(height: 100),
              ],
            ),
          ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 5),
      child: Text(text.toUpperCase(), 
        style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String label, IconData icon, {bool isBold = false}) {
    return TextField(
      controller: ctrl,
      style: GoogleFonts.poppins(fontSize: 14, fontWeight: isBold ? FontWeight.bold : FontWeight.normal),
      decoration: _inputDecoration(label, icon),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontSize: 12, color: Colors.grey),
      prefixIcon: Icon(icon, color: const Color(0xFF0A6347), size: 18),
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
    );
  }
}