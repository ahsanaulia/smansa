import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PasanganPage extends StatefulWidget {
  final int alumniId;

  const PasanganPage({super.key, required this.alumniId});

  @override
  State<PasanganPage> createState() => _PasanganPageState();
}

class _PasanganPageState extends State<PasanganPage> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = false;
  List<Map<String, dynamic>> _listPasangan = [];

  static const Color midnightEmerald = Color(0xFF0A2A22);
  static const Color brushedGold = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    _fetchPasangan();
  }

  Future<void> _fetchPasangan() async {
    setState(() => _isLoading = true);
    try {
      final data = await _supabase
          .from('pasangan')
          .select()
          .eq('alumni_id', widget.alumniId)
          .order('id', ascending: true);
      setState(() => _listPasangan = List<Map<String, dynamic>>.from(data));
    } catch (e) {
      _showSnackBar("Gagal memuat data", Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showFormPasangan({Map<String, dynamic>? data}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: midnightEmerald,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => _PasanganForm(
        alumniId: widget.alumniId,
        existingData: data,
        onSave: () {
          Navigator.pop(context);
          _fetchPasangan();
        },
      ),
    );
  }

  Future<void> _deletePasangan(int id) async {
    try {
      await _supabase.from('pasangan').delete().eq('id', id);
      _fetchPasangan();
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
        title: const Text("DATA PASANGAN", style: TextStyle(color: brushedGold, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: brushedGold))
          : _listPasangan.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _listPasangan.length,
                  itemBuilder: (context, index) {
                    final item = _listPasangan[index];
                    return _buildPasanganCard(item);
                  },
                ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: brushedGold,
        onPressed: () => _showFormPasangan(),
        child: const Icon(Icons.add, color: midnightEmerald),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_border, color: brushedGold.withOpacity(0.3), size: 80),
          const SizedBox(height: 16),
          const Text("Belum ada data pasangan", style: TextStyle(color: Colors.white38)),
        ],
      ),
    );
  }

  Widget _buildPasanganCard(Map<String, dynamic> item) {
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
                Text(item['nama_pasangan'], style: const TextStyle(color: brushedGold, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text(item['pekerjaan_pasangan'] ?? "-", style: const TextStyle(color: Colors.white70, fontSize: 12)),
                if (item['is_alumni_immim'] == true)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: brushedGold, borderRadius: BorderRadius.circular(4)),
                    child: const Text("ALUMNI SMANSA", style: TextStyle(color: midnightEmerald, fontSize: 8, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.white38, size: 20),
            onPressed: () => _showFormPasangan(data: item),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
            onPressed: () => _deletePasangan(item['id']),
          ),
        ],
      ),
    );
  }
}

// --- FORM WIDGET (MODAL) ---
class _PasanganForm extends StatefulWidget {
  final int alumniId;
  final Map<String, dynamic>? existingData;
  final VoidCallback onSave;

  const _PasanganForm({required this.alumniId, this.existingData, required this.onSave});

  @override
  State<_PasanganForm> createState() => _PasanganFormState();
}

class _PasanganFormState extends State<_PasanganForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _namaCtrl;
  late TextEditingController _tglLahirCtrl;
  late TextEditingController _tglNikahCtrl;
  late TextEditingController _pendidikanCtrl;
  late TextEditingController _pekerjaanCtrl;
  late TextEditingController _keahlianCtrl;
  late TextEditingController _waCtrl;
  bool _isAlumni = false;

  @override
  void initState() {
    super.initState();
    _namaCtrl = TextEditingController(text: widget.existingData?['nama_pasangan']);
    _tglLahirCtrl = TextEditingController(text: widget.existingData?['tanggal_lahir']);
    _tglNikahCtrl = TextEditingController(text: widget.existingData?['tanggal_menikah']);
    _pendidikanCtrl = TextEditingController(text: widget.existingData?['pendidikan_terakhir']);
    _pekerjaanCtrl = TextEditingController(text: widget.existingData?['pekerjaan_pasangan']);
    _keahlianCtrl = TextEditingController(text: widget.existingData?['keahlian_khusus']);
    _waCtrl = TextEditingController(text: widget.existingData?['whatsapp_pasangan']);
    _isAlumni = widget.existingData?['is_alumni_immim'] ?? false;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final payload = {
      'alumni_id': widget.alumniId,
      'nama_pasangan': _namaCtrl.text,
      'tanggal_lahir': _tglLahirCtrl.text.isEmpty ? null : _tglLahirCtrl.text,
      'tanggal_menikah': _tglNikahCtrl.text.isEmpty ? null : _tglNikahCtrl.text,
      'pendidikan_terakhir': _pendidikanCtrl.text,
      'pekerjaan_pasangan': _pekerjaanCtrl.text,
      'keahlian_khusus': _keahlianCtrl.text,
      'is_alumni_immim': _isAlumni,
      'whatsapp_pasangan': _waCtrl.text,
    };

    try {
      if (widget.existingData == null) {
        await Supabase.instance.client.from('pasangan').insert(payload);
      } else {
        await Supabase.instance.client.from('pasangan').update(payload).eq('id', widget.existingData!['id']);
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
              const Text("DATA PASANGAN", style: TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              _buildField(_namaCtrl, "Nama Lengkap Pasangan", Icons.person, true),
              _buildField(_pekerjaanCtrl, "Pekerjaan", Icons.work, false),
              _buildField(_waCtrl, "WhatsApp Pasangan", Icons.phone, false),
              _buildField(_tglLahirCtrl, "Tanggal Lahir", Icons.calendar_today, false, isDate: true),
              _buildField(_tglNikahCtrl, "Tanggal Menikah", Icons.favorite, false, isDate: true),
              _buildField(_pendidikanCtrl, "Pendidikan Terakhir", Icons.school, false),
              _buildField(_keahlianCtrl, "Keahlian Khusus", Icons.star, false),
              SwitchListTile(
                title: const Text("Alumni SMANSA?", style: TextStyle(color: Colors.white70, fontSize: 13)),
                value: _isAlumni,
                activeColor: Color(0xFFD4AF37),
                onChanged: (v) => setState(() => _isAlumni = v),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFFD4AF37),
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: const Text("SIMPAN", style: TextStyle(color: Color(0xFF0A2A22), fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon, bool required, {bool isDate = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctrl,
        readOnly: isDate,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        onTap: isDate ? () async {
          DateTime? picked = await showDatePicker(
            context: context,
            initialDate: DateTime.now(),
            firstDate: DateTime(1945),
            lastDate: DateTime.now(),
          );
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