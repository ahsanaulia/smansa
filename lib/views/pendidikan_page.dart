import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PendidikanPage extends StatefulWidget {
  final int alumniId;

  const PendidikanPage({super.key, required this.alumniId});

  @override
  State<PendidikanPage> createState() => _PendidikanPageState();
}

class _PendidikanPageState extends State<PendidikanPage> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = false;
  List<Map<String, dynamic>> _listPendidikan = [];

  static const Color midnightEmerald = Color(0xFF0A2A22);
  static const Color brushedGold = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    _fetchPendidikan();
  }

  Future<void> _fetchPendidikan() async {
    setState(() => _isLoading = true);
    try {
      final data = await _supabase
          .from('alumni_pendidikan')
          .select()
          .eq('alumni_id', widget.alumniId)
          .order('tahun_masuk', ascending: false);
      setState(() => _listPendidikan = List<Map<String, dynamic>>.from(data));
    } catch (e) {
      _showSnackBar("Gagal memuat data", Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showFormPendidikan({Map<String, dynamic>? data}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: midnightEmerald,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => _PendidikanForm(
        alumniId: widget.alumniId,
        existingData: data,
        onSave: () {
          Navigator.pop(context);
          _fetchPendidikan();
        },
      ),
    );
  }

  Future<void> _deletePendidikan(int id) async {
    try {
      await _supabase.from('alumni_pendidikan').delete().eq('id', id);
      _fetchPendidikan();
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
        title: const Text("RIWAYAT PENDIDIKAN", style: TextStyle(color: brushedGold, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: brushedGold))
          : _listPendidikan.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _listPendidikan.length,
                  itemBuilder: (context, index) {
                    final item = _listPendidikan[index];
                    return _buildPendidikanCard(item);
                  },
                ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: brushedGold,
        onPressed: () => _showFormPendidikan(),
        child: const Icon(Icons.add, color: midnightEmerald),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.school_outlined, color: brushedGold.withOpacity(0.3), size: 80),
          const SizedBox(height: 16),
          const Text("Belum ada riwayat pendidikan", style: TextStyle(color: Colors.white38)),
        ],
      ),
    );
  }

  Widget _buildPendidikanCard(Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: item['is_pendidikan_terakhir'] == true ? brushedGold : brushedGold.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(item['jenjang'] ?? "-", style: const TextStyle(color: brushedGold, fontWeight: FontWeight.bold, fontSize: 12)),
                    if (item['is_pendidikan_terakhir'] == true)
                      const Padding(
                        padding: EdgeInsets.only(left: 8.0),
                        child: Icon(Icons.check_circle, color: Colors.green, size: 14),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(item['institusi'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                Text(item['fakultas_jurusan'] ?? "-", style: const TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 4),
                Text("${item['tahun_masuk'] ?? ''} - ${item['tahun_lulus'] ?? 'Sekarang'}", 
                  style: const TextStyle(color: Colors.white38, fontSize: 11)),
              ],
            ),
          ),
          IconButton(icon: const Icon(Icons.edit, color: Colors.white38, size: 20), onPressed: () => _showFormPendidikan(data: item)),
          IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20), onPressed: () => _deletePendidikan(item['id'])),
        ],
      ),
    );
  }
}

class _PendidikanForm extends StatefulWidget {
  final int alumniId;
  final Map<String, dynamic>? existingData;
  final VoidCallback onSave;

  const _PendidikanForm({required this.alumniId, this.existingData, required this.onSave});

  @override
  State<_PendidikanForm> createState() => _PendidikanFormState();
}

class _PendidikanFormState extends State<_PendidikanForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _institusiCtrl;
  late TextEditingController _jurusanCtrl;
  late TextEditingController _thnMasukCtrl;
  late TextEditingController _thnLulusCtrl;
  late TextEditingController _gelarCtrl;
  
  String? _selectedJenjang;
  bool _isTerakhir = false;

  final List<String> _jenjangList = ["TK/PAUD","SD","SMP","SMA/Sederajat", "D3", "D4", "S1", "S2", "S3", "Spesialis", "Lainnya"];

  @override
  void initState() {
    super.initState();
    _institusiCtrl = TextEditingController(text: widget.existingData?['institusi']);
    _jurusanCtrl = TextEditingController(text: widget.existingData?['fakultas_jurusan']);
    _thnMasukCtrl = TextEditingController(text: widget.existingData?['tahun_masuk']?.toString());
    _thnLulusCtrl = TextEditingController(text: widget.existingData?['tahun_lulus']?.toString());
    _gelarCtrl = TextEditingController(text: widget.existingData?['gelar_akademik']);
    _selectedJenjang = widget.existingData?['jenjang'];
    _isTerakhir = widget.existingData?['is_pendidikan_terakhir'] ?? false;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final payload = {
      'alumni_id': widget.alumniId,
      'jenjang': _selectedJenjang,
      'institusi': _institusiCtrl.text,
      'fakultas_jurusan': _jurusanCtrl.text,
      'tahun_masuk': int.tryParse(_thnMasukCtrl.text),
      'tahun_lulus': int.tryParse(_thnLulusCtrl.text),
      'gelar_akademik': _gelarCtrl.text,
      'is_pendidikan_terakhir': _isTerakhir,
    };

    try {
      if (widget.existingData == null) {
        await Supabase.instance.client.from('alumni_pendidikan').insert(payload);
      } else {
        await Supabase.instance.client.from('alumni_pendidikan').update(payload).eq('id', widget.existingData!['id']);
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
              const Text("RIWAYAT PENDIDIKAN", style: TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              _buildDropdownJenjang(),
              _buildField(_institusiCtrl, "Nama Institusi / Universitas", Icons.account_balance, true),
              _buildField(_jurusanCtrl, "Fakultas / Jurusan", Icons.book, false),
              Row(
                children: [
                  Expanded(child: _buildField(_thnMasukCtrl, "Thn Masuk", Icons.calendar_today, false, isNumber: true)),
                  const SizedBox(width: 10),
                  Expanded(child: _buildField(_thnLulusCtrl, "Thn Lulus", Icons.school, false, isNumber: true)),
                ],
              ),
              _buildField(_gelarCtrl, "Gelar Akademik (Misal: S.T, M.M)", Icons.workspace_premium, false),
              SwitchListTile(
                title: const Text("Pendidikan Terakhir saat ini?", style: TextStyle(color: Colors.white70, fontSize: 13)),
                value: _isTerakhir,
                activeColor: Color(0xFFD4AF37),
                onChanged: (v) => setState(() => _isTerakhir = v),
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

  Widget _buildDropdownJenjang() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(10)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedJenjang,
          hint: const Text("Pilih Jenjang", style: TextStyle(color: Colors.white24, fontSize: 12)),
          dropdownColor: const Color(0xFF0A2A22),
          isExpanded: true,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          items: _jenjangList.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: (v) => setState(() => _selectedJenjang = v),
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon, bool required, {bool isNumber = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctrl,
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