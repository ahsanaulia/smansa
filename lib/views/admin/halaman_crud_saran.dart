import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'form_saran_page.dart';

class HalamanCrudSaran extends StatefulWidget {
  const HalamanCrudSaran({super.key});

  @override
  State<HalamanCrudSaran> createState() => _HalamanCrudSaranState();
}

class _HalamanCrudSaranState extends State<HalamanCrudSaran> {
  final _supabase = Supabase.instance.client;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A6347),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        title: Text(
          "KELOLA KARYA ALUMNI",
          style: GoogleFonts.poppins(
            color: const Color(0xFFD4AF37),
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ),
      body: StreamBuilder(
        stream: _supabase
            .from('saran_alumni')
            .stream(primaryKey: ['id'])
            .order('created_at', ascending: false),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF0A6347)),
            );
          }
          final data = snapshot.data!;

          return ListView.builder(
            itemCount: data.length,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
            itemBuilder: (context, index) {
              final item = data[index];
              bool isActive = item['is_active'] ?? false;
              bool isHeadline = item['is_headline'] ?? false;

              return Card(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 1.5,
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 10,
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    // Status Indikator (Aktif/Pending)
                    leading: CircleAvatar(
                      radius: 12,
                      backgroundColor: isActive ? Colors.green.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
                      child: Icon(
                        isActive ? Icons.check_circle : Icons.pending,
                        size: 16,
                        color: isActive ? Colors.green : Colors.orange,
                      ),
                    ),
                    
                    // INFO TEKS
                    title: Text(
                      item['judul_saran'] ?? '(Tanpa Judul)',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      item['kategori'] ?? 'Tanpa Kategori',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.blueGrey,
                      ),
                    ),

                    // TOMBOL AKSI
                    trailing: IntrinsicWidth(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // KONTROL HEADLINE
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                "HL",
                                style: TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              StatefulBuilder(
                                builder: (context, setStateRow) {
                                  return SizedBox(
                                    height: 30,
                                    width: 38,
                                    child: Transform.scale(
                                      scale: 0.7,
                                      child: Switch(
                                        value: isHeadline,
                                        activeColor: const Color(0xFFD4AF37),
                                        onChanged: (bool newValue) async {
                                          setStateRow(() => isHeadline = newValue);
                                          try {
                                            await _supabase
                                                .from('saran_alumni')
                                                .update({'is_headline': newValue})
                                                .eq('id', item['id']);
                                          } catch (e) {
                                            setStateRow(() => isHeadline = !newValue);
                                          }
                                        },
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),

                          const VerticalDivider(width: 15, indent: 10, endIndent: 10),

                          // TOMBOL EDIT
                          _actionButton(
                            icon: Icons.edit_note,
                            color: Colors.blue,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (c) => FormSaranPage(item: item),
                              ),
                            ),
                          ),

                          // TOMBOL DELETE
                          _actionButton(
                            icon: Icons.delete_outline,
                            color: Colors.red,
                            onTap: () => _hapusSaran(item['id']),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(icon, size: 22, color: color),
      ),
    );
  }

  void _hapusSaran(dynamic id) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text(
          "Hapus Data?",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: const Text("Teks karya akan dihapus permanen dari database."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, elevation: 0),
            onPressed: () => Navigator.pop(c, true),
            child: const Text("Hapus", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (konfirmasi == true) {
      await _supabase.from('saran_alumni').delete().eq('id', id);
    }
  }
}