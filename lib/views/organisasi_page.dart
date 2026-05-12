import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OrganisasiPage extends StatefulWidget {
  final int alumniId;

  const OrganisasiPage({super.key, required this.alumniId});

  @override
  State<OrganisasiPage> createState() => _OrganisasiPageState();
}

class _OrganisasiPageState extends State<OrganisasiPage> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = false;
  List<Map<String, dynamic>> _listOrg = [];

  static const Color midnightEmerald = Color(0xFF0A2A22);
  static const Color brushedGold = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    _fetchOrganisasi();
  }

  Future<void> _fetchOrganisasi() async {
    setState(() => _isLoading = true);
    try {
      final data = await _supabase
          .from('riwayat_organisasi')
          .select()
          .eq('alumni_id', widget.alumniId)
          .order('tahun_mulai', ascending: false);
      setState(() => _listOrg = List<Map<String, dynamic>>.from(data));
    } catch (e) {
      _showSnackBar("Gagal memuat data", Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showFormOrganisasi({Map<String, dynamic>? data}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: midnightEmerald,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => _OrganisasiForm(
        alumniId: widget.alumniId,
        existingData: data,
        onSave: () {
          Navigator.pop(context);
          _fetchOrganisasi();
        },
      ),
    );
  }

  Future<void> _deleteOrganisasi(int id) async {
    try {
      await _supabase.from('riwayat_organisasi').delete().eq('id', id);
      _fetchOrganisasi();
      _showSnackBar("Data dihapus", Colors.orange);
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
        title: const Text("RIWAYAT ORGANISASI", style: TextStyle(color: brushedGold, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: brushedGold))
          : _listOrg.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _listOrg.length,
                  itemBuilder: (context, index) {
                    final item = _listOrg[index];
                    return _buildOrgCard(item);
                  },
                ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: brushedGold,
        onPressed: () => _showFormOrganisasi(),
        child: const Icon(Icons.add, color: midnightEmerald),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.account_tree_outlined, color: brushedGold.withOpacity(0.3), size: 80),
          const SizedBox(height: 16),
          const Text("Belum ada riwayat organisasi", style: TextStyle(color: Colors.white38)),
        ],
      ),
    );
  }

  Widget _buildOrgCard(Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: brushedGold.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: brushedGold.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                      child: Text(item['skala_organisasi'] ?? "Lokal", style: const TextStyle(color: brushedGold, fontSize: 9, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 8),
                    Text("${item['tahun_mulai'] ?? ''} - ${item['tahun_selesai'] ?? 'Sekarang'}", 
                      style: const TextStyle(color: Colors.white38, fontSize: 11)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(item['nama_organisasi'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                Text(item['jabatan'] ?? "-", style: const TextStyle(color: brushedGold, fontSize: 13, fontWeight: FontWeight.w500)),
                if (item['keterangan_pencapaian'] != null && item['keterangan_pencapaian'].toString().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(item['keterangan_pencapaian'], style: const TextStyle(color: Colors.white60, fontSize: 11, fontStyle: FontStyle.italic)),
                  ),
              ],
            ),
          ),
          IconButton(icon: const Icon(Icons.edit, color: Colors.white38, size: 20), onPressed: () => _showFormOrganisasi(data: item)),
          IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20), onPressed: () => _deleteOrganisasi(item['id'])),
        ],
      ),
    );
  }
}

class _OrganisasiForm extends StatefulWidget {
  final int alumniId;
  final Map<String, dynamic>? existingData;
  final VoidCallback onSave;

  const _OrganisasiForm({required this.alumniId, this.existingData, required this.onSave});

  @override
  State<_OrganisasiForm> createState() => _OrganisasiFormState();
}

class _OrganisasiFormState extends State<_OrganisasiForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _namaCtrl;
  late TextEditingController _jabatanCtrl;
  late TextEditingController _thnMulaiCtrl;
  late TextEditingController _thnSelesaiCtrl;
  late TextEditingController _pencapaianCtrl;
  
  String? _selectedSkala;
  final List<String> _skalaList = ["Lokal", "Wilayah/Provinsi", "Nasional", "Internasional"];

  @override
  void initState() {
    super.initState();
    _namaCtrl = TextEditingController(text: widget.existingData?['nama_organisasi']);
    _jabatanCtrl = TextEditingController(text: widget.existingData?['jabatan']);
    _thnMulaiCtrl = TextEditingController(text: widget.existingData?['tahun_mulai']?.toString());
    _thnSelesaiCtrl = TextEditingController(text: widget.existingData?['tahun_selesai']?.toString());
    _pencapaianCtrl = TextEditingController(text: widget.existingData?['keterangan_pencapaian']);
    _selectedSkala = widget.existingData?['skala_organisasi'] ?? "Lokal";
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final payload = {
      'alumni_id': widget.alumniId,
      'nama_organisasi': _namaCtrl.text,
      'jabatan': _jabatanCtrl.text,
      'tahun_mulai': int.tryParse(_thnMulaiCtrl.text),
      'tahun_selesai': int.tryParse(_thnSelesaiCtrl.text),
      'skala_organisasi': _selectedSkala,
      'keterangan_pencapaian': _pencapaianCtrl.text,
    };

    try {
      if (widget.existingData == null) {
        await Supabase.instance.client.from('riwayat_organisasi').insert(payload);
      } else {
        await Supabase.instance.client.from('riwayat_organisasi').update(payload).eq('id', widget.existingData!['id']);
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
              const Text("RIWAYAT ORGANISASI", style: TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              _buildField(_namaCtrl, "Nama Organisasi", Icons.groups, true),
              _buildField(_jabatanCtrl, "Jabatan / Peran", Icons.badge, true),
              _buildDropdownSkala(),
              Row(
                children: [
                  Expanded(child: _buildField(_thnMulaiCtrl, "Tahun Mulai", Icons.calendar_today, false, isNumber: true)),
                  const SizedBox(width: 10),
                  Expanded(child: _buildField(_thnSelesaiCtrl, "Tahun Selesai", Icons.event_available, false, isNumber: true)),
                ],
              ),
              _buildField(_pencapaianCtrl, "Keterangan / Pencapaian", Icons.emoji_events, false, maxLines: 3),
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

  Widget _buildDropdownSkala() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(10)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedSkala,
          dropdownColor: const Color(0xFF0A2A22),
          isExpanded: true,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          items: _skalaList.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: (v) => setState(() => _selectedSkala = v),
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