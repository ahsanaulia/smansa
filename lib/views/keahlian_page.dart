import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class KeahlianPage extends StatefulWidget {
  final int alumniId;

  const KeahlianPage({super.key, required this.alumniId});

  @override
  State<KeahlianPage> createState() => _KeahlianPageState();
}

class _KeahlianPageState extends State<KeahlianPage> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = false;
  List<Map<String, dynamic>> _listSkills = [];

  static const Color midnightEmerald = Color(0xFF0A2A22);
  static const Color brushedGold = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    _fetchSkills();
  }

  Future<void> _fetchSkills() async {
    setState(() => _isLoading = true);
    try {
      final data = await _supabase
          .from('alumni_skills')
          .select()
          .eq('alumni_id', widget.alumniId)
          .order('nama_keahlian', ascending: true);
      setState(() => _listSkills = List<Map<String, dynamic>>.from(data));
    } catch (e) {
      _showSnackBar("Gagal memuat keahlian", Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showFormSkill({Map<String, dynamic>? data}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: midnightEmerald,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => _SkillForm(
        alumniId: widget.alumniId,
        existingData: data,
        onSave: () {
          Navigator.pop(context);
          _fetchSkills();
        },
      ),
    );
  }

  Future<void> _deleteSkill(int id) async {
    try {
      await _supabase.from('alumni_skills').delete().eq('id', id);
      _fetchSkills();
      _showSnackBar("Keahlian dihapus", Colors.orange);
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
        title: const Text("DAFTAR KEAHLIAN", style: TextStyle(color: brushedGold, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: brushedGold))
          : _listSkills.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _listSkills.length,
                  itemBuilder: (context, index) {
                    final item = _listSkills[index];
                    return _buildSkillCard(item);
                  },
                ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: brushedGold,
        onPressed: () => _showFormSkill(),
        child: const Icon(Icons.add, color: midnightEmerald),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.psychology_outlined, color: brushedGold.withValues(alpha:0.3), size: 80),
          const SizedBox(height: 16),
          const Text("Belum ada data keahlian", style: TextStyle(color: Colors.white38)),
        ],
      ),
    );
  }

  Widget _buildSkillCard(Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha:0.05),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: brushedGold.withValues(alpha:0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item['nama_keahlian'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(item['kategori_keahlian'] ?? "Umum", style: const TextStyle(color: brushedGold, fontSize: 12)),
                    const Text(" • ", style: TextStyle(color: Colors.white24)),
                    Text(item['level_penguasaan'] ?? "Beginner", style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
                if (item['sertifikasi_url'] != null && item['sertifikasi_url'].toString().isNotEmpty)
                  GestureDetector(
                    onTap: () async {
                      final uri = Uri.parse(item['sertifikasi_url']);
                      if (await canLaunchUrl(uri)) await launchUrl(uri);
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Row(
                        children: const [
                          Icon(Icons.link, color: Colors.blueAccent, size: 14),
                          SizedBox(width: 4),
                          Text("Lihat Sertifikat", style: TextStyle(color: Colors.blueAccent, fontSize: 11, decoration: TextDecoration.underline)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(icon: const Icon(Icons.edit, color: Colors.white38, size: 20), onPressed: () => _showFormSkill(data: item)),
          IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20), onPressed: () => _deleteSkill(item['id'])),
        ],
      ),
    );
  }
}

class _SkillForm extends StatefulWidget {
  final int alumniId;
  final Map<String, dynamic>? existingData;
  final VoidCallback onSave;

  const _SkillForm({required this.alumniId, this.existingData, required this.onSave});

  @override
  State<_SkillForm> createState() => _SkillFormState();
}

class _SkillFormState extends State<_SkillForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _namaCtrl;
  late TextEditingController _urlCtrl;
  
  String? _selectedKategori;
  String? _selectedLevel;

  final List<String> _kategoriList = ["Technical", "Soft Skill", "Language", "Management", "Art/Design", "Other"];
  final List<String> _levelList = ["Beginner", "Intermediate", "Advanced", "Expert"];

  @override
  void initState() {
    super.initState();
    _namaCtrl = TextEditingController(text: widget.existingData?['nama_keahlian']);
    _urlCtrl = TextEditingController(text: widget.existingData?['sertifikasi_url']);
    _selectedKategori = widget.existingData?['kategori_keahlian'];
    _selectedLevel = widget.existingData?['level_penguasaan'];
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final payload = {
      'alumni_id': widget.alumniId,
      'nama_keahlian': _namaCtrl.text,
      'kategori_keahlian': _selectedKategori,
      'level_penguasaan': _selectedLevel,
      'sertifikasi_url': _urlCtrl.text,
    };

    try {
      if (widget.existingData == null) {
        await Supabase.instance.client.from('alumni_skills').insert(payload);
      } else {
        await Supabase.instance.client.from('alumni_skills').update(payload).eq('id', widget.existingData!['id']);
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
              const Text("TAMBAH KEAHLIAN", style: TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              _buildField(_namaCtrl, "Nama Keahlian (Misal: Public Speaking)", Icons.psychology, true),
              _buildDropdown("Kategori Keahlian", _selectedKategori, _kategoriList, (v) => setState(() => _selectedKategori = v)),
              _buildDropdown("Level Penguasaan", _selectedLevel, _levelList, (v) => setState(() => _selectedLevel = v)),
              _buildField(_urlCtrl, "URL Sertifikat (Optional)", Icons.link, false),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(backgroundColor: Color(0xFFD4AF37), minimumSize: const Size(double.infinity, 50)),
                child: const Text("SIMPAN", style: TextStyle(color: Color(0xFF0A2A22), fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown(String hint, String? value, List<String> items, Function(String?) onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha:0.05), borderRadius: BorderRadius.circular(10)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          hint: Text(hint, style: const TextStyle(color: Colors.white24, fontSize: 12)),
          dropdownColor: const Color(0xFF0A2A22),
          isExpanded: true,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          items: items.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon, bool required) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctrl,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white38, fontSize: 12),
          prefixIcon: Icon(icon, color: Color(0xFFD4AF37), size: 18),
          filled: true,
          fillColor: Colors.white.withValues(alpha:0.05),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
        ),
        validator: (v) => (required && (v == null || v.isEmpty)) ? "Wajib diisi" : null,
      ),
    );
  }
}