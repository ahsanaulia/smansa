import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HalamanCrudSponsor extends StatefulWidget {
  const HalamanCrudSponsor({super.key});

  @override
  State<HalamanCrudSponsor> createState() => _HalamanCrudSponsorState();
}

class _HalamanCrudSponsorState extends State<HalamanCrudSponsor> {
  final _supabase = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();

  // Colors
  static const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
  static const Color brushedGold = Color(0xFFD4AF37);

  // Controllers
  final TextEditingController _logoUrlController = TextEditingController();
  final TextEditingController _linkUrlController = TextEditingController();
  final TextEditingController _positionController = TextEditingController(text: "TopBar");
  final TextEditingController _priorityController = TextEditingController(text: "1");
  bool _isActive = true;

  Future<void> _tambahAtauUpdateSponsor({int? id}) async {
    final data = {
      'logo_url': _logoUrlController.text,
      'link_url': _linkUrlController.text,
      'position': _positionController.text,
      'priority': int.tryParse(_priorityController.text) ?? 1,
      'is_active': _isActive,
    };

    try {
      if (id == null) {
        await _supabase.from('app_sponsors').insert(data);
      } else {
        await _supabase.from('app_sponsors').update(data).eq('id', id);
      }
      if (mounted) Navigator.pop(context);
      _bersihkanForm();
      setState(() {});
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  void _bersihkanForm() {
    _logoUrlController.clear();
    _linkUrlController.clear();
    _positionController.text = "TopBar";
    _priorityController.text = "1";
    _isActive = true;
  }

  void _showFormSponsor({Map<String, dynamic>? item}) {
    if (item != null) {
      _logoUrlController.text = item['logo_url'] ?? '';
      _linkUrlController.text = item['link_url'] ?? '';
      _positionController.text = item['position'] ?? 'TopBar';
      _priorityController.text = item['priority'].toString();
      _isActive = item['is_active'] ?? true;
    } else {
      _bersihkanForm();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color.fromARGB(255, 15, 35, 18),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 20, right: 20, top: 20),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(item == null ? "Tambah Sponsor" : "Edit Sponsor", 
                  style: GoogleFonts.poppins(color: brushedGold, fontWeight: FontWeight.bold, fontSize: 18)),
                const SizedBox(height: 20),
                _buildTextField(_logoUrlController, "URL Logo (Hostinger/Supabase URL)", Icons.image),
                const SizedBox(height: 10),
                _buildTextField(_linkUrlController, "Link Tujuan (https://...)", Icons.link),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _buildTextField(_positionController, "Posisi", Icons.place)),
                    const SizedBox(width: 10),
                    Expanded(child: _buildTextField(_priorityController, "Prioritas", Icons.priority_high, isNumber: true)),
                  ],
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  title: Text("Status Aktif", style: GoogleFonts.poppins(color: Colors.white, fontSize: 14)),
                  value: _isActive,
                  activeColor: brushedGold,
                  onChanged: (val) => setState(() => _isActive = val),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: midnightEmerald, minimumSize: const Size(double.infinity, 50)),
                  onPressed: () {
                    if (_formKey.currentState!.validate()) _tambahAtauUpdateSponsor(id: item?['id']);
                  },
                  child: Text("SIMPAN DATA", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {bool isNumber = false}) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white54, fontSize: 12),
        prefixIcon: Icon(icon, color: brushedGold, size: 20),
        enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.white10), borderRadius: BorderRadius.circular(10)),
        focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: brushedGold), borderRadius: BorderRadius.circular(10)),
      ),
      validator: (val) => val == null || val.isEmpty ? "Wajib diisi" : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 9, 26, 11),
      appBar: AppBar(
        title: Text("KELOLA SPONSOR", style: GoogleFonts.poppins(color: brushedGold, fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: midnightEmerald,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: FutureBuilder(
        future: _supabase.from('app_sponsors').select().order('priority', ascending: true),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: brushedGold));
          final data = snapshot.data as List;

          return ListView.builder(
            padding: const EdgeInsets.all(15),
            itemCount: data.length,
            itemBuilder: (context, index) {
              final item = data[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.white10)),
                child: ListTile(
                  leading: Container(
                    width: 50, height: 50,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(item['logo_url'] ?? '', fit: BoxFit.contain, errorBuilder: (c, e, s) => const Icon(Icons.broken_image)),
                    ),
                  ),
                  title: Text(item['position'] ?? 'No Position', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                  subtitle: Text("Prioritas: ${item['priority']}", style: const TextStyle(color: Colors.white54, fontSize: 11)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(icon: const Icon(Icons.edit, color: Colors.blueAccent), onPressed: () => _showFormSponsor(item: item)),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.redAccent),
                        onPressed: () async {
                          await _supabase.from('app_sponsors').delete().eq('id', item['id']);
                          setState(() {});
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: brushedGold,
        onPressed: () => _showFormSponsor(),
        child: const Icon(Icons.add, color: midnightEmerald),
      ),
    );
  }
}