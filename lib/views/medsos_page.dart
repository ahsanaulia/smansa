import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
// import 'package:url_launcher/url_launcher.dart';

class MedsosPage extends StatefulWidget {
  final int alumniId;

  const MedsosPage({super.key, required this.alumniId});

  @override
  State<MedsosPage> createState() => _MedsosPageState();
}

class _MedsosPageState extends State<MedsosPage> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = false;
  List<Map<String, dynamic>> _listMedsos = [];

  static const Color midnightEmerald = Color(0xFF0A2A22);
  static const Color brushedGold = Color(0xFFD4AF37);

  final List<String> _platforms = ["Instagram", "LinkedIn", "Facebook", "TikTok", "X / Twitter", "YouTube", "Website Personal"];

  @override
  void initState() {
    super.initState();
    _fetchMedsos();
  }

  Future<void> _fetchMedsos() async {
    setState(() => _isLoading = true);
    try {
      final data = await _supabase
          .from('medsos_alumni')
          .select()
          .eq('alumni_id', widget.alumniId);
      setState(() => _listMedsos = List<Map<String, dynamic>>.from(data));
    } catch (e) {
      _showSnackBar("Gagal memuat media sosial", Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showFormMedsos({Map<String, dynamic>? data}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: midnightEmerald,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => _MedsosForm(
        alumniId: widget.alumniId,
        existingData: data,
        platforms: _platforms,
        onSave: () {
          Navigator.pop(context);
          _fetchMedsos();
        },
      ),
    );
  }

  Future<void> _deleteMedsos(int id) async {
    try {
      await _supabase.from('medsos_alumni').delete().eq('id', id);
      _fetchMedsos();
      _showSnackBar("Media sosial dihapus", Colors.orange);
    } catch (e) {
      _showSnackBar("Gagal menghapus", Colors.red);
    }
  }

  void _showSnackBar(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  IconData _getIcon(String platform) {
    switch (platform.toLowerCase()) {
      case 'instagram': return Icons.camera_alt_outlined;
      case 'linkedin': return Icons.business_outlined;
      case 'facebook': return Icons.facebook_outlined;
      case 'website personal': return Icons.language_outlined;
      case 'youtube': return Icons.play_circle_outline;
      default: return Icons.link;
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
        title: const Text("MEDIA SOSIAL", style: TextStyle(color: brushedGold, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: brushedGold))
          : _listMedsos.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _listMedsos.length,
                  itemBuilder: (context, index) {
                    final item = _listMedsos[index];
                    return _buildMedsosCard(item);
                  },
                ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: brushedGold,
        onPressed: () => _showFormMedsos(),
        child: const Icon(Icons.add, color: midnightEmerald),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.share_outlined, color: brushedGold.withValues(alpha: 0.3), size: 80),
          const SizedBox(height: 16),
          const Text("Belum ada media sosial", style: TextStyle(color: Colors.white38)),
        ],
      ),
    );
  }

  Widget _buildMedsosCard(Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: brushedGold.withValues(alpha: 0.2)),
      ),
      child: ListTile(
        leading: Icon(_getIcon(item['platform']), color: brushedGold),
        title: Text(item['platform'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(item['username_or_link'], style: const TextStyle(color: Colors.white70, fontSize: 12)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(icon: const Icon(Icons.edit, color: Colors.white38, size: 20), onPressed: () => _showFormMedsos(data: item)),
            IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20), onPressed: () => _deleteMedsos(item['id'])),
          ],
        ),
      ),
    );
  }
}

class _MedsosForm extends StatefulWidget {
  final int alumniId;
  final Map<String, dynamic>? existingData;
  final List<String> platforms;
  final VoidCallback onSave;

  const _MedsosForm({required this.alumniId, this.existingData, required this.platforms, required this.onSave});

  @override
  State<_MedsosForm> createState() => _MedsosFormState();
}

class _MedsosFormState extends State<_MedsosForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _linkCtrl;
  String? _selectedPlatform;

  @override
  void initState() {
    super.initState();
    _linkCtrl = TextEditingController(text: widget.existingData?['username_or_link']);
    _selectedPlatform = widget.existingData?['platform'];
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _selectedPlatform == null) return;
    final payload = {
      'alumni_id': widget.alumniId,
      'platform': _selectedPlatform,
      'username_or_link': _linkCtrl.text.trim(),
    };

    try {
      if (widget.existingData == null) {
        await Supabase.instance.client.from('medsos_alumni').insert(payload);
      } else {
        await Supabase.instance.client.from('medsos_alumni').update(payload).eq('id', widget.existingData!['id']);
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("HUBUNGKAN MEDIA SOSIAL", style: TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            _buildDropdown(),
            _buildField(_linkCtrl, "Username atau Link Profil", Icons.link, true),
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
    );
  }

  Widget _buildDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(10)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedPlatform,
          hint: const Text("Pilih Platform", style: TextStyle(color: Colors.white24, fontSize: 13)),
          dropdownColor: const Color(0xFF0A2A22),
          isExpanded: true,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          items: widget.platforms.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: (v) => setState(() => _selectedPlatform = v),
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon, bool required) {
    return TextFormField(
      controller: ctrl,
      style: const TextStyle(color: Colors.white, fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white38, fontSize: 12),
        prefixIcon: Icon(icon, color: const Color(0xFFD4AF37), size: 18),
        filled: true,
        fillColor: Colors.white.withValues(alpha:0.05),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
      ),
      validator: (v) => (required && (v == null || v.isEmpty)) ? "Wajib diisi" : null,
    );
  }
}