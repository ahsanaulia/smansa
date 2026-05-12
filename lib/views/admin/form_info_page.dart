import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FormInfoPage extends StatefulWidget {
  final Map<String, dynamic>? item;
  const FormInfoPage({super.key, this.item});

  @override
  State<FormInfoPage> createState() => _FormInfoPageState();
}

class _FormInfoPageState extends State<FormInfoPage> {
  final _supabase = Supabase.instance.client;
  
  late TextEditingController judulCtrl;
  late TextEditingController kategoriCtrl;
  late TextEditingController urlCtrl;
  late TextEditingController urutanCtrl;
  late TextEditingController isiKontenCtrl; // Pengganti Quill
  
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    judulCtrl = TextEditingController(text: widget.item?['judul']);
    kategoriCtrl = TextEditingController(text: widget.item?['kategori']);
    urlCtrl = TextEditingController(text: widget.item?['image_url']);
    urutanCtrl = TextEditingController(text: widget.item?['urutan']?.toString() ?? '0');
    
    // Ambil data isi_konten sebagai teks murni
    isiKontenCtrl = TextEditingController(text: widget.item?['isi_konten']?.toString() ?? '');
  }

  @override
  void dispose() {
    judulCtrl.dispose();
    kategoriCtrl.dispose();
    urlCtrl.dispose();
    urutanCtrl.dispose();
    isiKontenCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpanData() async {
    if (judulCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Judul wajib diisi"), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final payload = {
        'judul': judulCtrl.text,
        'kategori': kategoriCtrl.text,
        'isi_konten': isiKontenCtrl.text, // Simpan teks murni
        'image_url': urlCtrl.text,
        'urutan': int.tryParse(urutanCtrl.text) ?? 0,
      };

      if (widget.item == null) {
        await _supabase.from('iapim_info').insert(payload);
      } else {
        await _supabase.from('iapim_info').update(payload).eq('id', widget.item!['id']);
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Berhasil Disimpan!"), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint("Error Simpan: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5), 
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: const Color(0xFF0A6347),
        title: Text("EDITOR KONTEN", 
          style: GoogleFonts.poppins(color: const Color(0xFFD4AF37), fontSize: 14, fontWeight: FontWeight.bold)),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF0A6347)))
        : Column(
            children: [
              // --- AREA PERMANEN DI ATAS (Tetap sesuai desain Anda) ---
              Container(
                color: Colors.white,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                      child: SizedBox(
                        width: double.infinity,
                        height: 45,
                        child: ElevatedButton.icon(
                          onPressed: _simpanData,
                          icon: const Icon(Icons.save, color: Colors.white, size: 20),
                          label: Text("SIMPAN KONTEN", 
                            style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0A6347),
                            elevation: 2,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                    ),
                    const Divider(height: 1, color: Colors.black12),
                  ],
                ),
              ),
              
              // --- AREA SCROLLABLE ---
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      _buildInput(judulCtrl, "Judul Konten", Icons.title),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: _buildInput(kategoriCtrl, "Kategori", Icons.folder)),
                          const SizedBox(width: 15),
                          Expanded(child: _buildInput(urutanCtrl, "Urutan", Icons.sort, isNumber: true)),
                        ],
                      ),
                      const SizedBox(height: 25),
                      
                      // CONTAINER EDITOR (Ganti Quill dengan TextField Multiline)
                      Container(
                        constraints: const BoxConstraints(minHeight: 500),
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.black12),
                        ),
                        child: TextField(
                          controller: isiKontenCtrl,
                          maxLines: null,
                          decoration: const InputDecoration(
                            hintText: "Tulis isi konten di sini...",
                            border: InputBorder.none,
                          ),
                          style: const TextStyle(fontSize: 14, height: 1.5, color: Colors.black87),
                        ),
                      ),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ],
          ),
    );
  }

  Widget _buildInput(TextEditingController ctrl, String label, IconData icon, {bool isNumber = false}) {
    return TextField(
      controller: ctrl,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      style: const TextStyle(color: Colors.black87, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.black54, fontSize: 12),
        prefixIcon: Icon(icon, color: const Color(0xFF0A6347), size: 18),
        enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.black12)),
        focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF0A6347))),
      ),
    );
  }
}