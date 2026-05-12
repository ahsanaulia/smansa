import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AnakPage extends StatefulWidget {
  final int alumniId;

  const AnakPage({super.key, required this.alumniId});

  @override
  State<AnakPage> createState() => _AnakPageState();
}

class _AnakPageState extends State<AnakPage> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = false;
  List<Map<String, dynamic>> _listAnak = [];

  static const Color midnightEmerald = Color(0xFF0A2A22);
  static const Color brushedGold = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    _fetchAnak();
  }

  Future<void> _fetchAnak() async {
    setState(() => _isLoading = true);
    try {
      final data = await _supabase
          .from('anak')
          .select()
          .eq('alumni_id', widget.alumniId)
          .order('anak_ke', ascending: true);
      setState(() => _listAnak = List<Map<String, dynamic>>.from(data));
    } catch (e) {
      _showSnackBar("Gagal memuat data anak", Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showFormAnak({Map<String, dynamic>? data}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: midnightEmerald,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => _AnakForm(
        alumniId: widget.alumniId,
        existingData: data,
        onSave: () {
          Navigator.pop(context);
          _fetchAnak();
        },
      ),
    );
  }

  Future<void> _deleteAnak(int id) async {
    try {
      await _supabase.from('anak').delete().eq('id', id);
      _fetchAnak();
      _showSnackBar("Data anak dihapus", Colors.orange);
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
        title: const Text("DATA ANAK", style: TextStyle(color: brushedGold, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: brushedGold))
          : _listAnak.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _listAnak.length,
                  itemBuilder: (context, index) {
                    final item = _listAnak[index];
                    return _buildAnakCard(item);
                  },
                ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: brushedGold,
        onPressed: () => _showFormAnak(),
        child: const Icon(Icons.add, color: midnightEmerald),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.child_care, color: brushedGold.withOpacity(0.3), size: 80),
          const SizedBox(height: 16),
          const Text("Belum ada data anak", style: TextStyle(color: Colors.white38)),
        ],
      ),
    );
  }

  Widget _buildAnakCard(Map<String, dynamic> item) {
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
                Text("${item['nama_anak']} (Anak ke-${item['anak_ke'] ?? '?'})", 
                  style: const TextStyle(color: brushedGold, fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 4),
                Text("${item['jenis_kelamin'] ?? ''} | ${item['jenjang_pendidikan'] ?? '-'}", 
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
                if (item['is_santri_immim'] == true)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.8), borderRadius: BorderRadius.circular(4)),
                    child: const Text("ALMAMATER SMANSA", style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.white38, size: 20),
            onPressed: () => _showFormAnak(data: item),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
            onPressed: () => _deleteAnak(item['id']),
          ),
        ],
      ),
    );
  }
}

class _AnakForm extends StatefulWidget {
  final int alumniId;
  final Map<String, dynamic>? existingData;
  final VoidCallback onSave;

  const _AnakForm({required this.alumniId, this.existingData, required this.onSave});

  @override
  State<_AnakForm> createState() => _AnakFormState();
}

class _AnakFormState extends State<_AnakForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _namaCtrl;
  late TextEditingController _anakKeCtrl;
  late TextEditingController _tglLahirCtrl;
  late TextEditingController _sekolahCtrl;
  late TextEditingController _prestasiCtrl;
  
  String? _selectedJK;
  String? _selectedJenjang;
  bool _isSantri = false;

  final List<String> _jenjangList = ["TK", "SD", "SMP", "SMA", "Diploma", "S1", "S2", "S3", "Tidak/Belum Sekolah"];

  @override
  void initState() {
    super.initState();
    _namaCtrl = TextEditingController(text: widget.existingData?['nama_anak']);
    _anakKeCtrl = TextEditingController(text: widget.existingData?['anak_ke']?.toString());
    _tglLahirCtrl = TextEditingController(text: widget.existingData?['tanggal_lahir']);
    _sekolahCtrl = TextEditingController(text: widget.existingData?['pendidikan_sekolah']);
    _prestasiCtrl = TextEditingController(text: widget.existingData?['prestasi_minat']);
    _selectedJK = widget.existingData?['jenis_kelamin'];
    _selectedJenjang = widget.existingData?['jenjang_pendidikan'];
    _isSantri = widget.existingData?['is_santri_immim'] ?? false;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final payload = {
      'alumni_id': widget.alumniId,
      'nama_anak': _namaCtrl.text,
      'jenis_kelamin': _selectedJK,
      'anak_ke': int.tryParse(_anakKeCtrl.text),
      'tanggal_lahir': _tglLahirCtrl.text.isEmpty ? null : _tglLahirCtrl.text,
      'pendidikan_sekolah': _sekolahCtrl.text,
      'jenjang_pendidikan': _selectedJenjang,
      'prestasi_minat': _prestasiCtrl.text,
      'is_santri_immim': _isSantri,
    };

    try {
      if (widget.existingData == null) {
        await Supabase.instance.client.from('anak').insert(payload);
      } else {
        await Supabase.instance.client.from('anak').update(payload).eq('id', widget.existingData!['id']);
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
              const Text("DATA ANAK", style: TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              _buildField(_namaCtrl, "Nama Lengkap Anak", Icons.person, true),
              Row(
                children: [
                  Expanded(child: _buildField(_anakKeCtrl, "Anak Ke-", Icons.format_list_numbered, true, isNumber: true)),
                  const SizedBox(width: 10),
                  Expanded(child: _buildDropdownJK()),
                ],
              ),
              _buildField(_tglLahirCtrl, "Tanggal Lahir", Icons.calendar_today, false, isDate: true),
              _buildDropdownJenjang(),
              const SizedBox(height: 12),
              _buildField(_sekolahCtrl, "Nama Sekolah / Kampus", Icons.school, false),
              _buildField(_prestasiCtrl, "Prestasi / Minat", Icons.star, false),
              SwitchListTile(
                title: const Text("ALMAMATER SMANSA?", style: TextStyle(color: Colors.white70, fontSize: 13)),
                value: _isSantri,
                activeColor: Color(0xFFD4AF37),
                onChanged: (v) => setState(() => _isSantri = v),
              ),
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

  Widget _buildDropdownJK() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(10)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedJK,
          hint: const Text("Gender", style: TextStyle(color: Colors.white24, fontSize: 12)),
          dropdownColor: const Color(0xFF0A2A22),
          isExpanded: true,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          items: ["Laki-laki", "Perempuan"].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: (v) => setState(() => _selectedJK = v),
        ),
      ),
    );
  }

  Widget _buildDropdownJenjang() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(10)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedJenjang,
          hint: const Text("Pilih Jenjang Pendidikan", style: TextStyle(color: Colors.white24, fontSize: 12)),
          dropdownColor: const Color(0xFF0A2A22),
          isExpanded: true,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          items: _jenjangList.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: (v) => setState(() => _selectedJenjang = v),
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon, bool required, {bool isDate = false, bool isNumber = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctrl,
        readOnly: isDate,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        onTap: isDate ? () async {
          DateTime? picked = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(1960), lastDate: DateTime.now());
          if (picked != null) ctrl.text = picked.toIso8601String().split('T')[0];
        } : null,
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