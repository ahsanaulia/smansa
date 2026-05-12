import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HalamanUpdateLiveVideo extends StatefulWidget {
  const HalamanUpdateLiveVideo({super.key});

  @override
  State<HalamanUpdateLiveVideo> createState() => _HalamanUpdateLiveVideoState();
}

class _HalamanUpdateLiveVideoState extends State<HalamanUpdateLiveVideo> {
  final _supabase = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();

  late TextEditingController titleCtrl;
  late TextEditingController liveUrlCtrl;
  late TextEditingController channelUrlCtrl;
  late TextEditingController descCtrl;
  late TextEditingController iklanUrlCtrl;
  late TextEditingController iklanLinkCtrl;
  
  bool _isLive = false;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _existingId;

  @override
  void initState() {
    super.initState();
    titleCtrl = TextEditingController();
    liveUrlCtrl = TextEditingController();
    channelUrlCtrl = TextEditingController();
    descCtrl = TextEditingController();
    iklanUrlCtrl = TextEditingController();
    iklanLinkCtrl = TextEditingController();
    _loadExistingData();
  }

  // Load data terakhir (asumsi hanya ada 1 baris konfigurasi live)
  Future<void> _loadExistingData() async {
    try {
      final data = await _supabase.from('live_video').select().maybeSingle();
      if (data != null) {
        setState(() {
          _existingId = data['id'];
          titleCtrl.text = data['title'] ?? 'IAPIM LIVE TV';
          liveUrlCtrl.text = data['live_url'] ?? '';
          channelUrlCtrl.text = data['channel_url'] ?? '';
          descCtrl.text = data['description'] ?? '';
          iklanUrlCtrl.text = data['iklan_url'] ?? '';
          iklanLinkCtrl.text = data['iklan_link_url'] ?? '';
          _isLive = data['is_live'] ?? false;
        });
      }
    } catch (e) {
      debugPrint("Error loading: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final payload = {
      'title': titleCtrl.text,
      'live_url': liveUrlCtrl.text,
      'channel_url': channelUrlCtrl.text,
      'description': descCtrl.text,
      'iklan_url': iklanUrlCtrl.text,
      'iklan_link_url': iklanLinkCtrl.text,
      'is_live': _isLive,
      'live_time': _isLive ? DateTime.now().toIso8601String() : null,
    };

    try {
      if (_existingId == null) {
        await _supabase.from('live_video').insert(payload);
      } else {
        await _supabase.from('live_video').update(payload).eq('id', _existingId!);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Konfigurasi Live Berhasil Disimpan")));
        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal Simpan: $e")));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A6347),
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text("KONTROL LIVE STREAMING", 
          style: GoogleFonts.poppins(color: const Color(0xFFD4AF37), fontWeight: FontWeight.bold, fontSize: 14)),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF0A6347)))
        : Column(
            children: [
              // HEADER STATUS LIVE (PERMANEN DI ATAS)
              Container(
                padding: const EdgeInsets.all(15),
                color: _isLive ? Colors.red.shade50 : Colors.grey.shade100,
                child: Row(
                  children: [
                    Icon(Icons.live_tv, color: _isLive ? Colors.red : Colors.grey, size: 30),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Status Siaran:", style: GoogleFonts.poppins(fontSize: 12, color: Colors.black54)),
                          Text(_isLive ? "SEDANG LIVE (ON AIR)" : "OFFLINE", 
                            style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: _isLive ? Colors.red : Colors.black)),
                        ],
                      ),
                    ),
                    Switch(
                      value: _isLive, 
                      activeColor: Colors.red,
                      onChanged: (val) => setState(() => _isLive = val),
                    )
                  ],
                ),
              ),

              // TOMBOL SIMPAN (PERMANEN DI ATAS)
              Padding(
                padding: const EdgeInsets.all(15),
                child: SizedBox(
                  width: double.infinity,
                  height: 45,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0A6347)),
                    onPressed: _isSaving ? null : _simpan,
                    icon: const Icon(Icons.cloud_upload, color: Colors.white),
                    label: const Text("SAVE DATA LIVE TV", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
              const Divider(height: 1),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        _inputField(titleCtrl, "Judul Siaran (Contoh: IAPIM TV)", Icons.title),
                        const SizedBox(height: 15),
                        _inputField(liveUrlCtrl, "URL Live Stream (YouTube/HLS)", Icons.play_circle_fill),
                        const SizedBox(height: 15),
                        _inputField(channelUrlCtrl, "URL Channel Utama", Icons.link),
                        const SizedBox(height: 15),
                        _inputField(descCtrl, "Deskripsi Siaran", Icons.description, maxLines: 2),
                        const SizedBox(height: 30),
                        
                        // BAGIAN IKLAN
                        Text("PENGATURAN IKLAN (OPSIONAL)", 
                          style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF0A6347))),
                        const SizedBox(height: 10),
                        _inputField(iklanUrlCtrl, "URL Banner Iklan (Image)", Icons.ad_units),
                        const SizedBox(height: 10),
                        _inputField(iklanLinkCtrl, "Link Tujuan Iklan", Icons.open_in_browser),
                        
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
    );
  }

  Widget _inputField(TextEditingController ctrl, String label, IconData icon, {int maxLines = 1}) {
    return TextFormField(
      controller: ctrl,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.black, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF0A6347)),
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      ),
    );
  }
}