import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class KaryaPage extends StatefulWidget {
  final int alumniId;

  const KaryaPage({super.key, required this.alumniId});

  @override
  State<KaryaPage> createState() => _KaryaPageState();
}

class _KaryaPageState extends State<KaryaPage> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = false;
  List<Map<String, dynamic>> _listKarya = [];

  static const Color midnightEmerald = Color(0xFF0A2A22);
  static const Color brushedGold = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    _fetchKarya();
  }

  Future<void> _fetchKarya() async {
    setState(() => _isLoading = true);
    try {
      final data = await _supabase
          .from('alumni_karya')
          .select()
          .eq('alumni_id', widget.alumniId)
          .order('tahun_rilis', ascending: false);
      setState(() => _listKarya = List<Map<String, dynamic>>.from(data));
    } catch (e) {
      _showSnackBar("Gagal memuat daftar karya", Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showFormKarya({Map<String, dynamic>? data}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: midnightEmerald,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => _KaryaForm(
        alumniId: widget.alumniId,
        existingData: data,
        onSave: () {
          Navigator.pop(context);
          _fetchKarya();
        },
      ),
    );
  }

  Future<void> _deleteKarya(int id) async {
    try {
      await _supabase.from('alumni_karya').delete().eq('id', id);
      _fetchKarya();
      _showSnackBar("Karya dihapus", Colors.orange);
    } catch (e) {
      _showSnackBar("Gagal menghapus", Colors.red);
    }
  }

  void _showSnackBar(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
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
        title: const Text("DAFTAR KARYA", style: TextStyle(color: brushedGold, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: brushedGold))
          : _listKarya.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _listKarya.length,
                  itemBuilder: (context, index) {
                    final item = _listKarya[index];
                    return _buildKaryaCard(item);
                  },
                ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: brushedGold,
        onPressed: () => _showFormKarya(),
        child: const Icon(Icons.add, color: midnightEmerald),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.auto_stories_outlined, color: brushedGold.withOpacity(0.3), size: 80),
          const SizedBox(height: 16),
          const Text("Belum ada karya terdaftar", style: TextStyle(color: Colors.white38)),
        ],
      ),
    );
  }

  Widget _buildKaryaCard(Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: item['is_monumental'] == true ? brushedGold : brushedGold.withOpacity(0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(item['jenis_karya'] ?? "Karya", style: const TextStyle(color: brushedGold, fontSize: 11, fontWeight: FontWeight.bold)),
                    if (item['is_monumental'] == true)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Icon(Icons.star, color: Colors.amber, size: 14),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(item['judul_karya'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                Text(item['penerbit_penyelenggara'] ?? "-", style: const TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 8),
                Text(item['deskripsi_karya'] ?? "", maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white38, fontSize: 11)),
                if (item['link_karya'] != null && item['link_karya'].toString().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: InkWell(
                      onTap: () => launchUrl(Uri.parse(item['link_karya'])),
                      child: Text("Lihat Tautan ↗", style: TextStyle(color: Colors.blueAccent[100], fontSize: 11)),
                    ),
                  ),
              ],
            ),
          ),
          Column(
            children: [
              IconButton(icon: const Icon(Icons.edit, color: Colors.white38, size: 20), onPressed: () => _showFormKarya(data: item)),
              IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20), onPressed: () => _deleteKarya(item['id'])),
            ],
          ),
        ],
      ),
    );
  }
}

class _KaryaForm extends StatefulWidget {
  final int alumniId;
  final Map<String, dynamic>? existingData;
  final VoidCallback onSave;

  const _KaryaForm({required this.alumniId, this.existingData, required this.onSave});

  @override
  State<_KaryaForm> createState() => _KaryaFormState();
}

class _KaryaFormState extends State<_KaryaForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _judulCtrl;
  late TextEditingController _tahunCtrl;
  late TextEditingController _penerbitCtrl;
  late TextEditingController _deskripsiCtrl;
  late TextEditingController _linkCtrl;
  
  String? _selectedJenis;
  bool _isMonumental = false;

  final List<String> _jenisList = ["Buku", "Jurnal/Karya Ilmiah", "Proyek/Infrastruktur", "Seni/Desain", "Aplikasi/Software", "Lainnya"];

  @override
  void initState() {
    super.initState();
    _judulCtrl = TextEditingController(text: widget.existingData?['judul_karya']);
    _tahunCtrl = TextEditingController(text: widget.existingData?['tahun_rilis']?.toString());
    _penerbitCtrl = TextEditingController(text: widget.existingData?['penerbit_penyelenggara']);
    _deskripsiCtrl = TextEditingController(text: widget.existingData?['deskripsi_karya']);
    _linkCtrl = TextEditingController(text: widget.existingData?['link_karya']);
    _selectedJenis = widget.existingData?['jenis_karya'];
    _isMonumental = widget.existingData?['is_monumental'] ?? false;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final payload = {
      'alumni_id': widget.alumniId,
      'jenis_karya': _selectedJenis,
      'judul_karya': _judulCtrl.text,
      'tahun_rilis': int.tryParse(_tahunCtrl.text),
      'penerbit_penyelenggara': _penerbitCtrl.text,
      'deskripsi_karya': _deskripsiCtrl.text,
      'link_karya': _linkCtrl.text,
      'is_monumental': _isMonumental,
    };

    try {
      if (widget.existingData == null) {
        await Supabase.instance.client.from('alumni_karya').insert(payload);
      } else {
        await Supabase.instance.client.from('alumni_karya').update(payload).eq('id', widget.existingData!['id']);
      }
      widget.onSave();
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 20, right: 20, top: 20),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("DATA KARYA", style: TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              _buildDropdownJenis(),
              _buildField(_judulCtrl, "Judul Karya", Icons.title, true),
              Row(
                children: [
                  Expanded(child: _buildField(_tahunCtrl, "Tahun Rilis", Icons.calendar_today, false, isNumber: true)),
                  const SizedBox(width: 10),
                  Expanded(child: _buildField(_penerbitCtrl, "Penerbit/Penyelenggara", Icons.business, false)),
                ],
              ),
              _buildField(_deskripsiCtrl, "Deskripsi Singkat Karya", Icons.description, false, maxLines: 3),
              _buildField(_linkCtrl, "Link Karya (URL)", Icons.link, false),
              SwitchListTile(
                title: const Text("Karya Monumental?", style: TextStyle(color: Colors.white70, fontSize: 13)),
                subtitle: const Text("Centang jika ini adalah karya besar Anda", style: TextStyle(color: Colors.white24, fontSize: 10)),
                value: _isMonumental,
                activeColor: Color(0xFFD4AF37),
                onChanged: (v) => setState(() => _isMonumental = v),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(backgroundColor: Color(0xFFD4AF37), minimumSize: const Size(double.infinity, 50)),
                child: const Text("SIMPAN KARYA", style: TextStyle(color: Color(0xFF0A2A22), fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDropdownJenis() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(10)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedJenis,
          hint: const Text("Pilih Jenis Karya", style: TextStyle(color: Colors.white24, fontSize: 12)),
          dropdownColor: const Color(0xFF0A2A22),
          isExpanded: true,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          items: _jenisList.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: (v) => setState(() => _selectedJenis = v),
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon, bool required, {bool isNumber = false, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctrl,
        maxLines: maxLines,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white38, fontSize: 12),
          prefixIcon: Icon(icon, color: Color(0xFFD4AF37), size: 18),
          filled: true,
          fillColor: Colors.white.withOpacity(0.05),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
        ),
        validator: (v) => (required && (v == null || v.isEmpty)) ? "Wajib diisi" : null,
      ),
    );
  }
}