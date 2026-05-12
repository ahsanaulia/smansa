import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'hub_detail_page.dart';

class IkasmansaHubPage extends StatefulWidget {
  final User? user;
  final VoidCallback? onBack;

  const IkasmansaHubPage({super.key, this.user, this.onBack});

  @override
  State<IkasmansaHubPage> createState() => _IkasmansaHubPageState();
}

class _IkasmansaHubPageState extends State<IkasmansaHubPage> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = false;
  Map<String, dynamic>? _userData;
  List<Map<String, dynamic>> _myHubs = [];

  @override
  void initState() {
    super.initState();
    _loadHubData(); // Tarik data saat pertama kali aplikasi jalan
  }

  // INI KUNCINYA BANG!
  // Biar pas login di tab lain, data di tab Hub ini langsung ke-update
  @override
  void didUpdateWidget(covariant IkasmansaHubPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Jika tadinya user null (belum login) sekarang jadi ada user (sudah login)
    if (widget.user != oldWidget.user && widget.user != null) {
      _loadHubData();
    }
  }

  Future<void> _loadHubData() async {
    // Ambil user dari widget atau langsung dari Supabase
    final user = widget.user ?? _supabase.auth.currentUser;

    if (user == null) {
      if (mounted)
        setState(() {
          _isLoading = false;
          _myHubs = [];
        });
      return;
    }

    if (mounted) setState(() => _isLoading = true);

    try {
      // Query data alumni menggunakan 'nama' sesuai database
      final profile = await _supabase
          .from('alumni')
          .select('nama, angkatan, alumni_state')
          .eq('user_id', user.id)
          .maybeSingle();

      if (profile == null) {
        if (mounted)
          setState(() {
            _isLoading = false;
            _myHubs = [];
          });
        return;
      }

      // Cek apakah sudah diverifikasi 'yes'
      if (profile['alumni_state']?.toString().toLowerCase() != 'yes') {
        if (mounted)
          setState(() {
            _userData = profile;
            _myHubs = [];
            _isLoading = false;
          });
        return;
      }

      // Tarik data kelas dan organisasi
      final results = await Future.wait([
        _supabase
            .from('alumni_kelas_detail')
            .select('tingkat, kelas_id, ref_kelas(nama_kelas)')
            .eq('user_id', user.id),
        _supabase
            .from('alumni_organisasi_detail')
            .select('organisasi_id, ref_organisasi(nama_organisasi)')
            .eq('user_id', user.id),
      ]);

      List<Map<String, dynamic>> hubs = [];

      // Angkatan
      if (profile['angkatan'] != null) {
        hubs.add({
          'title': 'Angkatan ${profile['angkatan']}',
          'subtitle': 'Alumni SMANSA ${profile['angkatan']}',
          'icon': Icons.school_rounded,
          'type': 'angkatan',
          'value': profile['angkatan'],
        });
      }

      // Mapping Kelas
      for (var k in (results[0] as List)) {
        hubs.add({
          'title':
              'Kelas ${k['tingkat']} - ${k['ref_kelas']?['nama_kelas'] ?? ""}',
          'subtitle': 'Lingkaran Kelas',
          'icon': Icons.groups_3_rounded,
          'type': 'kelas',
          'value': k['kelas_id'],
        });
      }

      // Mapping Organisasi
      for (var o in (results[1] as List)) {
        hubs.add({
          'title': o['ref_organisasi']?['nama_organisasi'] ?? "Organisasi",
          'subtitle': 'Rekan Organisasi',
          'icon': Icons.account_tree_rounded,
          'type': 'organisasi',
          'value': o['organisasi_id'],
        });
      }

      if (mounted) {
        setState(() {
          _userData = profile;
          _myHubs = hubs;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(90), // <--- ATUR TINGGI DI SINI
        child: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          automaticallyImplyLeading: false,
          titleSpacing: 0,
          // Gunakan ToolbarHeight agar konten di dalamnya ikut menyesuaikan posisi vertikal
          toolbarHeight: 90,
          title: Padding(
            padding: const EdgeInsets.only(
              left: 10,
              right: 15,
              top: 10,
            ), // Tambah top padding jika perlu
            child: Row(
              crossAxisAlignment: CrossAxisAlignment
                  .center, // Biar logo & tombol center vertikal
              children: [
                IconButton(
                  onPressed: () {
                    if (widget.onBack != null) {
                      widget.onBack!();
                    } else if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    }
                  },
                  icon: const Icon(
                    Icons.arrow_back_ios_new,
                    size: 18,
                    color: Color(0xFF0A6347),
                  ),
                ),
                // Logo sekarang punya ruang lega
                Image.asset('assets/image/logoiapim.png', height: 70),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF0A6347)),
            )
          : RefreshIndicator(
              // Biar bisa ditarik ke bawah buat refresh manual
              onRefresh: _loadHubData,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const SizedBox(height: 20),
                  Text(
                    "HALO, ${_userData?['nama']?.toString().toUpperCase() ?? 'ALUMNI'}",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF0A6347),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Silahkan pilih Community Hub Anda",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black45),
                  ),
                  const SizedBox(height: 40),
                  if (_myHubs.isEmpty)
                    Center(
                      child: Column(
                        children: [
                          const Text(
                            "Data Kosong / Belum Verifikasi",
                            style: TextStyle(color: Colors.red),
                          ),
                          TextButton(
                            onPressed: _loadHubData,
                            child: const Text("Cek Ulang Data"),
                          ),
                        ],
                      ),
                    )
                  else
                    ..._myHubs.map((hub) => _buildCard(hub)).toList(),
                ],
              ),
            ),
    );
  }

  Widget _buildCard(Map<String, dynamic> hub) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10),
        ],
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF0A6347).withOpacity(0.1),
          child: Icon(hub['icon'], color: const Color(0xFF0A6347), size: 20),
        ),
        title: Text(
          hub['title'],
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        subtitle: Text(hub['subtitle'], style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right, size: 18),
        onTap: () {
          // Pakai rootNavigator: true biar gak kena Assertion Error di IndexedStack
          Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(
              builder: (c) => HubDetailPage(
                title: hub['title'],
                type: hub['type'],
                value: hub['value'],
              ),
            ),
          );
        },
      ),
    );
  }
}
