import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

class UserRiwayatSekolah extends StatefulWidget {
  const UserRiwayatSekolah({super.key});

  @override
  State<UserRiwayatSekolah> createState() => _UserRiwayatSekolahState();
}

class _UserRiwayatSekolahState extends State<UserRiwayatSekolah> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = false;

  List _masterKelas = [];
  List _masterOrganisasi = [];
  
  // Map untuk menyimpan data isian sebelumnya (tingkat as key)
  final Map<int, int?> _selectedKelasIds = {1: null, 2: null, 3: null};
  final Map<int, TextEditingController> _tahunControllers = {
    1: TextEditingController(),
    2: TextEditingController(),
    3: TextEditingController(),
  };

  static const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
  static const Color deepBg = Color.fromARGB(255, 9, 26, 11);
  static const Color brushedGold = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    _initData();
  }

  @override
  void dispose() {
    _tahunControllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  Future<void> _initData() async {
    setState(() => _isLoading = true);
    try {
      // 1. Ambil Master Data
      final k = await _supabase.from('ref_kelas').select().order('nama_kelas');
      final o = await _supabase.from('ref_organisasi').select().order('nama_organisasi');
      
      // 2. Ambil Data Riwayat User yang sudah ada
      final userId = _supabase.auth.currentUser?.id;
      if (userId != null) {
        final existingKelas = await _supabase
            .from('alumni_kelas_detail')
            .select()
            .eq('user_id', userId);

        for (var data in existingKelas) {
          int tingkat = data['tingkat'];
          if (_tahunControllers.containsKey(tingkat)) {
            _selectedKelasIds[tingkat] = data['kelas_id'];
            _tahunControllers[tingkat]!.text = data['tahun_masuk_kelas']?.toString() ?? "";
          }
        }
      }

      setState(() {
        _masterKelas = k;
        _masterOrganisasi = o;
      });
    } catch (e) {
      debugPrint("Error loading data: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveKelas(int tingkat) async {
    final kelasId = _selectedKelasIds[tingkat];
    final tahun = _tahunControllers[tingkat]!.text;

    if (kelasId == null || tahun.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lengkapi nama kelas dan tahun terlebih dahulu")),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final userId = _supabase.auth.currentUser!.id;
      
      // UPSERT berdasarkan user_id dan tingkat
      // Pastikan di DB anda, (user_id, tingkat) adalah UNIQUE
      await _supabase.from('alumni_kelas_detail').upsert({
        'user_id': userId,
        'tingkat': tingkat,
        'kelas_id': kelasId,
        'tahun_masuk_kelas': int.tryParse(tahun),
      }, onConflict: 'user_id, tingkat'); 

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Berhasil memperbarui data Kelas tingkat $tingkat")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gagal menyimpan: $e")),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: deepBg,
      appBar: AppBar(
        backgroundColor: midnightEmerald,
        elevation: 0,
        title: Text("RIWAYAT SEKOLAH", 
          style: GoogleFonts.poppins(color: brushedGold, fontWeight: FontWeight.bold, fontSize: 16)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white), 
          onPressed: () => Navigator.pop(context)
        ),
      ),
      body: _isLoading && _masterKelas.isEmpty
          ? const Center(child: CircularProgressIndicator(color: brushedGold))
          : Stack(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionTitle("PENEMPATAN KELAS"),
                      _buildKelasCard(1),
                      const SizedBox(height: 12),
                      _buildKelasCard(2),
                      const SizedBox(height: 12),
                      _buildKelasCard(3),
                      const SizedBox(height: 35),
                      _buildSectionTitle("ORGANISASI / EKSKUL"),
                      _buildOrganisasiList(),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: brushedGold, 
                            foregroundColor: deepBg, 
                            padding: const EdgeInsets.all(15),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                          ),
                          onPressed: _showAddOrgDialog,
                          icon: const Icon(Icons.add_circle_outline),
                          label: Text("TAMBAH ORGANISASI", 
                            style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(height: 50),
                    ],
                  ),
                ),
                if (_isLoading)
                  Container(
                    color: Colors.black26,
                    child: const Center(child: CircularProgressIndicator(color: brushedGold)),
                  )
              ],
            ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15, left: 5),
      child: Text(title, 
        style: GoogleFonts.poppins(color: brushedGold, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1.1)),
    );
  }

  Widget _buildKelasCard(int tingkat) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05), 
        borderRadius: BorderRadius.circular(15), 
        border: Border.all(color: Colors.white10)
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Tingkat $tingkat", style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<int>(
                  value: _selectedKelasIds[tingkat],
                  dropdownColor: Colors.grey[900],
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: "Pilih Kelas",
                    hintStyle: const TextStyle(color: Colors.white24),
                    filled: true,
                    fillColor: Colors.black26,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                  items: _masterKelas.map((k) {
                    return DropdownMenuItem<int>(
                      value: k['id'], 
                      child: Text(k['nama_kelas'], overflow: TextOverflow.ellipsis)
                    );
                  }).toList(),
                  onChanged: (v) => setState(() => _selectedKelasIds[tingkat] = v),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _tahunControllers[tingkat],
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: "Tahun",
                    hintStyle: const TextStyle(color: Colors.white24),
                    filled: true,
                    fillColor: Colors.black26,
                    contentPadding: EdgeInsets.zero,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => _saveKelas(tingkat),
                icon: const Icon(Icons.check_circle, color: brushedGold, size: 30),
              )
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrganisasiList() {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return const SizedBox();

    return StreamBuilder(
      stream: _supabase.from('alumni_organisasi_detail').stream(primaryKey: ['id']).eq('user_id', userId),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(15)),
            child: const Center(child: Text("Belum ada data organisasi", style: TextStyle(color: Colors.white24))),
          );
        }

        return Column(
          children: snapshot.data!.map((item) {
            final orgData = _masterOrganisasi.firstWhere(
              (o) => o['id'] == item['organisasi_id'], 
              orElse: () => {'nama_organisasi': 'Memuat...'}
            );
            
            return Card(
              color: Colors.white.withOpacity(0.05),
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                title: Text(orgData['nama_organisasi'], 
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text("${item['sebagai']} (${item['masa_aktif_mulai']} - ${item['masa_aktif_selesai']})", 
                  style: const TextStyle(color: Colors.white54, fontSize: 12)),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_sweep_outlined, color: Colors.redAccent),
                  onPressed: () async {
                    await _supabase.from('alumni_organisasi_detail').delete().eq('id', item['id']);
                  },
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  void _showAddOrgDialog() {
    int? selectedOrg;
    final mulaiCtrl = TextEditingController();
    final selesaiCtrl = TextEditingController();
    final sebagaiCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Text("Tambah Organisasi", 
          style: GoogleFonts.poppins(color: brushedGold, fontWeight: FontWeight.bold, fontSize: 16)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                dropdownColor: Colors.black87,
                style: const TextStyle(color: Colors.white),
                items: _masterOrganisasi.map((o) => DropdownMenuItem<int>(
                  value: o['id'], child: Text(o['nama_organisasi']))).toList(),
                onChanged: (v) => selectedOrg = v,
                decoration: const InputDecoration(
                  labelText: "Pilih Organisasi", 
                  labelStyle: TextStyle(color: Colors.white54),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                ),
              ),
              TextField(
                controller: sebagaiCtrl, 
                style: const TextStyle(color: Colors.white), 
                decoration: const InputDecoration(
                  labelText: "Jabatan / Sebagai", 
                  labelStyle: TextStyle(color: Colors.white54),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                )
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: mulaiCtrl, 
                      style: const TextStyle(color: Colors.white), 
                      decoration: const InputDecoration(labelText: "Tahun Mulai", labelStyle: TextStyle(color: Colors.white54)), 
                      keyboardType: TextInputType.number
                    )
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: TextField(
                      controller: selesaiCtrl, 
                      style: const TextStyle(color: Colors.white), 
                      decoration: const InputDecoration(labelText: "Tahun Selesai", labelStyle: TextStyle(color: Colors.white54)), 
                      keyboardType: TextInputType.number
                    )
                  ),
                ],
              )
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), 
            child: const Text("BATAL", style: TextStyle(color: Colors.white54))
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: brushedGold),
            onPressed: () async {
              if (selectedOrg != null && sebagaiCtrl.text.isNotEmpty) {
                await _supabase.from('alumni_organisasi_detail').insert({
                  'user_id': _supabase.auth.currentUser!.id,
                  'organisasi_id': selectedOrg,
                  'masa_aktif_mulai': mulaiCtrl.text,
                  'masa_aktif_selesai': selesaiCtrl.text,
                  'sebagai': sebagaiCtrl.text,
                });
                if (mounted) Navigator.pop(context);
              }
            },
            child: const Text("SIMPAN", style: TextStyle(color: deepBg, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }
}