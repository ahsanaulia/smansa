import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AspirasiPage extends StatefulWidget {
  final int alumniId;

  const AspirasiPage({super.key, required this.alumniId});

  @override
  State<AspirasiPage> createState() => _AspirasiPageState();
}

class _AspirasiPageState extends State<AspirasiPage> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = false;
  int? _existingId;

  // --- STATES ---
  bool _mencariTeman = false;
  bool _mencariLoker = false;
  bool _mencariBisnis = false;
  bool _mencariIlmu = false;
  bool _mencariBeasiswa = false;
  bool _siapMentor = false;
  bool _siapLoker = false;
  bool _siapDonasi = false;
  bool _siapInvestasi = false;
  final _harapanCtrl = TextEditingController();

  static const Color midnightEmerald = Color(0xFF0A2A22);
  static const Color brushedGold = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    _fetchAspirasi();
  }

  Future<void> _fetchAspirasi() async {
    setState(() => _isLoading = true);
    try {
      final data = await _supabase
          .from('alumni_aspirations')
          .select()
          .eq('alumni_id', widget.alumniId)
          .maybeSingle();

      if (data != null) {
        setState(() {
          _existingId = data['id'];
          _mencariTeman = data['ingin_mencari_teman'] ?? false;
          _mencariLoker = data['ingin_mencari_loker'] ?? false;
          _mencariBisnis = data['ingin_mencari_bisnis'] ?? false;
          _mencariIlmu = data['ingin_mencari_ilmu_mentor'] ?? false;
          _mencariBeasiswa = data['ingin_mencari_beasiswa'] ?? false;
          _siapMentor = data['siap_menjadi_mentor'] ?? false;
          _siapLoker = data['siap_berbagi_loker'] ?? false;
          _siapDonasi = data['siap_donasi_sosial'] ?? false;
          _siapInvestasi = data['siap_investasi_bisnis'] ?? false;
          _harapanCtrl.text = data['harapan_custom'] ?? "";
        });
      }
    } catch (e) {
      debugPrint("Error fetch: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveAspirasi() async {
    setState(() => _isLoading = true);
    final payload = {
      'alumni_id': widget.alumniId,
      'ingin_mencari_teman': _mencariTeman,
      'ingin_mencari_loker': _mencariLoker,
      'ingin_mencari_bisnis': _mencariBisnis,
      'ingin_mencari_ilmu_mentor': _mencariIlmu,
      'ingin_mencari_beasiswa': _mencariBeasiswa,
      'siap_menjadi_mentor': _siapMentor,
      'siap_berbagi_loker': _siapLoker,
      'siap_donasi_sosial': _siapDonasi,
      'siap_investasi_bisnis': _siapInvestasi,
      'harapan_custom': _harapanCtrl.text.trim(),
    };

    try {
      if (_existingId == null) {
        await _supabase.from('alumni_aspirations').insert(payload);
      } else {
        await _supabase.from('alumni_aspirations').update(payload).eq('id', _existingId!);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Aspirasi Berhasil Disimpan"), backgroundColor: Colors.green)
        );
        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Gagal menyimpan aspirasi"), backgroundColor: Colors.red)
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: midnightEmerald,
      appBar: AppBar(
        backgroundColor: midnightEmerald,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: brushedGold, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("ASPIRASI & MINAT", style: TextStyle(color: brushedGold, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
        centerTitle: true,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: brushedGold))
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionTitle("SAYA SEDANG MENCARI"),
                _buildSwitch("Networking / Teman Baru", _mencariTeman, (v) => setState(() => _mencariTeman = v)),
                _buildSwitch("Lowongan Kerja", _mencariLoker, (v) => setState(() => _mencariLoker = v)),
                _buildSwitch("Peluang Bisnis / Partner", _mencariBisnis, (v) => setState(() => _mencariBisnis = v)),
                _buildSwitch("Ilmu / Mentor", _mencariIlmu, (v) => setState(() => _mencariIlmu = v)),
                _buildSwitch("Informasi Beasiswa", _mencariBeasiswa, (v) => setState(() => _mencariBeasiswa = v)),

                const SizedBox(height: 20),
                _buildSectionTitle("SAYA SIAP BERKONTRIBUSI"),
                _buildSwitch("Menjadi Mentor", _siapMentor, (v) => setState(() => _siapMentor = v)),
                _buildSwitch("Berbagi Info Lowongan Kerja", _siapLoker, (v) => setState(() => _siapLoker = v)),
                _buildSwitch("Donasi Sosial", _siapDonasi, (v) => setState(() => _siapDonasi = v)),
                _buildSwitch("Investasi pada Bisnis Alumni", _siapInvestasi, (v) => setState(() => _siapInvestasi = v)),

                const SizedBox(height: 20),
                _buildSectionTitle("HARAPAN UNTUK IKATAN ALUMNI"),
                TextField(
                  controller: _harapanCtrl,
                  maxLines: 4,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: "Tuliskan harapan atau saran Anda...",
                    hintStyle: const TextStyle(color: Colors.white24),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.05),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 30),
                ElevatedButton(
                  onPressed: _saveAspirasi,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: brushedGold,
                    minimumSize: const Size(double.infinity, 55),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text("SIMPAN ASPIRASI", style: TextStyle(color: midnightEmerald, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Text(title, style: const TextStyle(color: brushedGold, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
    );
  }

  Widget _buildSwitch(String label, bool value, Function(bool) onChanged) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(10),
      ),
      child: SwitchListTile(
        title: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
        value: value,
        activeColor: brushedGold,
        dense: true,
        onChanged: onChanged,
      ),
    );
  }
}