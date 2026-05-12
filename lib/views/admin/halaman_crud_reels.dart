import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// --- HALAMAN UTAMA: LIST REELS ---
class HalamanCrudReels extends StatefulWidget {
  const HalamanCrudReels({super.key});

  @override
  State<HalamanCrudReels> createState() => _HalamanCrudReelsState(); // FIXED: Nama State disamakan
}

class _HalamanCrudReelsState extends State<HalamanCrudReels> { // FIXED: Nama State harus cocok
  final _supabase = Supabase.instance.client;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A6347),
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text("MANAGE JURNALISTIK REELS", 
          style: GoogleFonts.poppins(color: const Color(0xFFD4AF37), fontWeight: FontWeight.bold, fontSize: 14)),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF0A6347),
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const FormReelsPage())),
      ),
      body: StreamBuilder(
        stream: _supabase.from('jurnalistik_reels').stream(primaryKey: ['id']).order('created_at', ascending: false),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Color(0xFF0A6347)));
          
          final data = snapshot.data!;
          if (data.isEmpty) return const Center(child: Text("Belum ada data reels."));

          return ListView.builder(
            itemCount: data.length,
            padding: const EdgeInsets.all(15),
            itemBuilder: (context, index) {
              final item = data[index];
              return Card(
                color: Colors.white,
                elevation: 1,
                margin: const EdgeInsets.only(bottom: 10), // FIXED: Gunakan EdgeInsets.only
                child: ListTile(
                  leading: const Icon(Icons.play_circle_fill, color: Color(0xFF0A6347), size: 40),
                  title: Text(item['judul'] ?? 'No Title', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
                  subtitle: Text("Likes: ${item['likes_count']} | ${item['deskripsi'] ?? ''}", maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => FormReelsPage(item: item))),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _konfirmasiHapus(item['id']),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _konfirmasiHapus(String id) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text("Hapus Reels?"),
        content: const Text("Data yang dihapus tidak bisa dikembalikan."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text("Batal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await _supabase.from('jurnalistik_reels').delete().eq('id', id);
              if (mounted) Navigator.pop(c);
            }, 
            child: const Text("Hapus", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }
}


// --- HALAMAN FORM: INPUT & EDIT ---
class FormReelsPage extends StatefulWidget {
  final Map<String, dynamic>? item;
  const FormReelsPage({super.key, this.item});

  @override
  State<FormReelsPage> createState() => _FormReelsPageState();
}

class _FormReelsPageState extends State<FormReelsPage> {
  final _supabase = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();

  late TextEditingController judulCtrl;
  late TextEditingController videoUrlCtrl;
  late TextEditingController thumbCtrl;
  late TextEditingController descCtrl;
  late TextEditingController likesCtrl;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    judulCtrl = TextEditingController(text: widget.item?['judul']);
    videoUrlCtrl = TextEditingController(text: widget.item?['video_url']);
    thumbCtrl = TextEditingController(text: widget.item?['thumbnail']);
    descCtrl = TextEditingController(text: widget.item?['deskripsi']);
    likesCtrl = TextEditingController(text: widget.item?['likes_count']?.toString() ?? '1047');
  }

  @override
  void dispose() {
    judulCtrl.dispose();
    videoUrlCtrl.dispose();
    thumbCtrl.dispose();
    descCtrl.dispose();
    likesCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final payload = {
      'judul': judulCtrl.text,
      'video_url': videoUrlCtrl.text,
      'thumbnail': thumbCtrl.text,
      'deskripsi': descCtrl.text,
      'likes_count': int.tryParse(likesCtrl.text) ?? 1047,
    };

    try {
      if (widget.item == null) {
        await _supabase.from('jurnalistik_reels').insert(payload);
      } else {
        await _supabase.from('jurnalistik_reels').update(payload).eq('id', widget.item!['id']);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A6347),
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(widget.item == null ? "TAMBAH REELS BARU" : "EDIT DATA REELS", 
          style: GoogleFonts.poppins(color: const Color(0xFFD4AF37), fontWeight: FontWeight.bold, fontSize: 13)),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF0A6347)))
        : Column(
            children: [
              Container(
                padding: const EdgeInsets.all(15),
                decoration: const BoxDecoration(
                  color: Color(0xFFF8F8F8),
                  border: Border(bottom: BorderSide(color: Colors.black12))
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 45,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0A6347)),
                    onPressed: _simpan,
                    icon: const Icon(Icons.save, color: Colors.white),
                    label: const Text("SIMPAN DATA REELS", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        _inputAdmin(judulCtrl, "Judul Reels", Icons.movie_filter),
                        const SizedBox(height: 15),
                        _inputAdmin(videoUrlCtrl, "URL Video (.mp4 / link)", Icons.link),
                        const SizedBox(height: 15),
                        _inputAdmin(thumbCtrl, "URL Thumbnail / Cover", Icons.image_outlined),
                        const SizedBox(height: 15),
                        _inputAdmin(likesCtrl, "Likes Count", Icons.favorite, isNum: true),
                        const SizedBox(height: 15),
                        _inputAdmin(descCtrl, "Deskripsi Video", Icons.text_snippet, maxLines: 4),
                        const SizedBox(height: 50),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
    );
  }

  Widget _inputAdmin(TextEditingController ctrl, String label, IconData icon, {bool isNum = false, int maxLines = 1}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: isNum ? TextInputType.number : TextInputType.text,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.black, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.black54),
        prefixIcon: Icon(icon, color: const Color(0xFF0A6347)),
        border: const OutlineInputBorder(),
        focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: Color(0xFF0A6347), width: 2)),
      ),
      validator: (v) => v!.isEmpty ? "Data ini wajib diisi" : null,
    );
  }
}