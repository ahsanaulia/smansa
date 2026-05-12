import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'form_news_page.dart'; // Pastikan file form diarahkan ke sini

class HalamanCrudNews extends StatefulWidget {
  const HalamanCrudNews({super.key});

  @override
  State<HalamanCrudNews> createState() => _HalamanCrudNewsState();
}

class _HalamanCrudNewsState extends State<HalamanCrudNews> {
  final _supabase = Supabase.instance.client;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A6347),
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text("MANAGE BERITA & NEWS", 
          style: GoogleFonts.poppins(color: const Color(0xFFD4AF37), fontWeight: FontWeight.bold, fontSize: 14)),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF0A6347),
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const FormNewsPage())),
      ),
      body: StreamBuilder(
        stream: _supabase.from('news').stream(primaryKey: ['id']).order('created_at', ascending: false),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Color(0xFF0A6347)));
          final data = snapshot.data!;
          return ListView.builder(
            itemCount: data.length,
            padding: const EdgeInsets.all(15),
            itemBuilder: (context, index) {
              final item = data[index];
              return Card(
                color: Colors.white,
                elevation: 1,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: const Icon(Icons.newspaper, color: Color(0xFF0A6347)),
                  title: Text(item['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  subtitle: Text("${item['category'] ?? 'Berita Umum'} | Likes: ${item['likes_count'] ?? 0}", style: const TextStyle(fontSize: 11)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(icon: const Icon(Icons.edit, color: Colors.blue, size: 20), 
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => FormNewsPage(item: item)))),
                      IconButton(icon: const Icon(Icons.delete, color: Colors.red, size: 20), 
                        onPressed: () => _hapusNews(item['id'])),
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

  void _hapusNews(dynamic id) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text("Hapus Berita?", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: const Text("Apakah Anda yakin ingin menghapus berita ini?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text("Batal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(c, true), 
            child: const Text("Hapus", style: TextStyle(color: Colors.white))),
        ],
      ),
    );
    if (konfirmasi == true) await _supabase.from('news').delete().eq('id', id);
  }
}