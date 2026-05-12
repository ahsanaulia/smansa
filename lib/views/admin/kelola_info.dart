import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'form_info_page.dart'; // Tetap mengarah ke file form Anda

class HalamanKelolaInfo extends StatefulWidget {
  const HalamanKelolaInfo({super.key});

  @override
  State<HalamanKelolaInfo> createState() => _HalamanKelolaInfoState();
}

class _HalamanKelolaInfoState extends State<HalamanKelolaInfo> {
  final _supabase = Supabase.instance.client;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 9, 26, 11),
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text("KELOLA KONTEN IAPIM", 
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: const Color(0xFFD4AF37), fontSize: 16)),
        backgroundColor: const Color.fromARGB(255, 10, 99, 71),
      ),
      // Tombol Tambah Konten Baru
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFFD4AF37),
        child: const Icon(Icons.add, color: Colors.black),
        onPressed: () => Navigator.push(
          context, 
          MaterialPageRoute(builder: (context) => const FormInfoPage())
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _supabase.from('iapim_info').stream(primaryKey: ['id']).order('urutan'),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFFD4AF37)));
          }
          
          final data = snapshot.data ?? [];
          if (data.isEmpty) {
            return const Center(child: Text("Belum ada konten", style: TextStyle(color: Colors.white54)));
          }

          return ListView.builder(
            itemCount: data.length,
            padding: const EdgeInsets.all(12),
            itemBuilder: (context, index) {
              final item = data[index];
              return Card(
                color: Colors.white.withOpacity(0.05),
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                  side: const BorderSide(color: Colors.white10)
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFD4AF37).withOpacity(0.2),
                    child: Text("${item['urutan'] ?? 0}", style: const TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold)),
                  ),
                  title: Text(item['judul'] ?? '-', 
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  subtitle: Text("Kategori: ${item['kategori'] ?? '-'}", 
                    style: const TextStyle(color: Colors.white54, fontSize: 12)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Tombol Edit
                      IconButton(
                        icon: const Icon(Icons.edit_note, color: Colors.blue, size: 28),
                        onPressed: () => Navigator.push(
                          context, 
                          MaterialPageRoute(builder: (context) => FormInfoPage(item: item))
                        ),
                      ),
                      // Tombol Hapus
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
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

  void _konfirmasiHapus(dynamic id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color.fromARGB(255, 12, 45, 35),
        title: const Text("Hapus Konten?", style: TextStyle(color: Colors.white)),
        content: const Text("Tindakan ini akan menghapus data selamanya.", style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("BATAL")),
          TextButton(
            onPressed: () async {
              await _supabase.from('iapim_info').delete().eq('id', id);
              if (mounted) Navigator.pop(context);
            }, 
            child: const Text("HAPUS", style: TextStyle(color: Colors.redAccent))
          ),
        ],
      ),
    );
  }
}