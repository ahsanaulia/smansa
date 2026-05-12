import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminMasterSekolah extends StatefulWidget {
  const AdminMasterSekolah({super.key});

  @override
  State<AdminMasterSekolah> createState() => _AdminMasterSekolahState();
}

class _AdminMasterSekolahState extends State<AdminMasterSekolah> with SingleTickerProviderStateMixin {
  final _supabase = Supabase.instance.client;
  late TabController _tabController;

  // Tema Warna Konsisten Dashboard
  static const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
  static const Color deepBg = Color.fromARGB(255, 9, 26, 11);
  static const Color brushedGold = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // --- CRUD: INSERT ---
  Future<void> _addItem(String table, Map<String, dynamic> data) async {
    try {
      await _supabase.from(table).insert(data);
      if (mounted) {
        Navigator.pop(context);
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Data berhasil ditambahkan")),
        );
      }
    } catch (e) {
      debugPrint("Error Insert: $e");
    }
  }

  // --- CRUD: DELETE ---
  Future<void> _deleteItem(String table, int id) async {
    try {
      await _supabase.from(table).delete().eq('id', id);
      setState(() {});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Data berhasil dihapus")),
        );
      }
    } catch (e) {
      debugPrint("Error Delete: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: deepBg,
      appBar: AppBar(
        backgroundColor: midnightEmerald,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "MASTER DATA SEKOLAH",
          style: GoogleFonts.poppins(
            color: brushedGold,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: brushedGold,
          unselectedLabelColor: Colors.white54,
          indicatorColor: brushedGold,
          indicatorWeight: 3,
          tabs: const [
            Tab(text: "DAFTAR KELAS"),
            Tab(text: "ORGANISASI"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildMasterList("ref_kelas", "nama_kelas"),
          _buildMasterList("ref_organisasi", "nama_organisasi"),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: brushedGold,
        elevation: 4,
        onPressed: () => _showAddDialog(
          _tabController.index == 0 ? "ref_kelas" : "ref_organisasi",
        ),
        child: const Icon(Icons.add, color: deepBg, size: 30),
      ),
    );
  }

  Widget _buildMasterList(String table, String displayColumn) {
    return FutureBuilder(
      // Mengambil data terbaru setiap kali widget dibuild (setState dipanggil)
      future: _supabase.from(table).select().order(displayColumn, ascending: true),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: brushedGold));
        }
        
        if (!snapshot.hasData || (snapshot.data as List).isEmpty) {
          return Center(
            child: Text(
              "Belum ada data.",
              style: GoogleFonts.poppins(color: Colors.white24),
            ),
          );
        }

        final data = snapshot.data as List;
        return ListView.builder(
          padding: const EdgeInsets.all(15),
          itemCount: data.length,
          itemBuilder: (context, i) {
            final item = data[i];
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
                title: Text(
                  item[displayColumn],
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  "Masa Berlaku: ${item['tahun_mulai'] ?? '???'} - ${item['tahun_akhir'] ?? 'Sekarang'}",
                  style: GoogleFonts.poppins(color: Colors.white38, fontSize: 11),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_sweep_outlined, color: Colors.redAccent, size: 24),
                  onPressed: () => _confirmDelete(table, item['id'], item[displayColumn]),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _confirmDelete(String table, int id, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: Text("Hapus Data?", style: GoogleFonts.poppins(color: Colors.white, fontSize: 16)),
        content: Text("Apakah Anda yakin ingin menghapus '$name'?", 
          style: GoogleFonts.poppins(color: Colors.white70, fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("BATAL")),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteItem(table, id);
            }, 
            child: const Text("HAPUS", style: TextStyle(color: Colors.redAccent))
          ),
        ],
      ),
    );
  }

  void _showAddDialog(String table) {
    final nameCtrl = TextEditingController();
    final startCtrl = TextEditingController();
    final endCtrl = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Text(
          "Tambah ${table == 'ref_kelas' ? 'Kelas' : 'Organisasi'}",
          style: GoogleFonts.poppins(color: brushedGold, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildPopupTextField(nameCtrl, "Nama (Contoh: 2 Fisika 4)"),
              const SizedBox(height: 15),
              _buildPopupTextField(startCtrl, "Tahun Mulai Berlaku", isNumber: true),
              const SizedBox(height: 15),
              _buildPopupTextField(endCtrl, "Tahun Berakhir (Kosongi jika aktif)", isNumber: true),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("BATAL", style: GoogleFonts.poppins(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: brushedGold),
            onPressed: () {
              if (nameCtrl.text.isNotEmpty) {
                _addItem(table, {
                  table == 'ref_kelas' ? 'nama_kelas' : 'nama_organisasi': nameCtrl.text,
                  'tahun_mulai': int.tryParse(startCtrl.text),
                  'tahun_akhir': int.tryParse(endCtrl.text),
                });
              }
            },
            child: Text("SIMPAN", style: GoogleFonts.poppins(color: deepBg, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  Widget _buildPopupTextField(TextEditingController ctrl, String hint, {bool isNumber = false}) {
    return TextField(
      controller: ctrl,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        labelText: hint,
        labelStyle: const TextStyle(color: Colors.white24, fontSize: 12),
        enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white10)),
        focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: brushedGold)),
      ),
    );
  }
}