import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'edit_alumni_detail.dart';

class HalamanKelolaAlumni extends StatefulWidget {
  const HalamanKelolaAlumni({super.key});

  @override
  State<HalamanKelolaAlumni> createState() => _HalamanKelolaAlumniState();
}

class _HalamanKelolaAlumniState extends State<HalamanKelolaAlumni> {
  final _supabase = Supabase.instance.client;
  String _searchQuery = '';

  Future<void> _updateQuickData(String id, String column, dynamic value) async {
    try {
      await _supabase.from('alumni').update({column: value}).eq('id', id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Update $column Berhasil"), 
            backgroundColor: Colors.green,
            duration: const Duration(milliseconds: 600),
          ),
        );
      }
    } catch (e) {
      debugPrint("Gagal update: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 9, 26, 11),
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text("KELOLA DATA ALUMNI", 
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: const Color(0xFFD4AF37), fontSize: 16)),
        backgroundColor: const Color.fromARGB(255, 10, 99, 71),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(70),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Cari nama alumni...",
                hintStyle: const TextStyle(color: Colors.white38, fontSize: 14),
                prefixIcon: const Icon(Icons.search, color: Color(0xFFD4AF37)),
                filled: true,
                fillColor: Colors.black26,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
              ),
            ),
          ),
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _supabase.from('alumni').stream(primaryKey: ['id']),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Color(0xFFD4AF37)));
          
          List<Map<String, dynamic>> listData = snapshot.data!.where((item) {
            final nama = (item['nama'] ?? '').toString().toLowerCase();
            return nama.contains(_searchQuery);
          }).toList();

          // URUTAN: PENDING -> PRIVILEGE FALSE -> NAMA A-Z
          listData.sort((a, b) {
            String statusA = a['status']?.toString() ?? 'Pending';
            String statusB = b['status']?.toString() ?? 'Pending';
            if (statusA == 'Pending' && statusB != 'Pending') return -1;
            if (statusA != 'Pending' && statusB == 'Pending') return 1;

            bool privA = a['privilege'] == true;
            bool privB = b['privilege'] == true;
            if (privA == false && privB == true) return -1;
            if (privA == true && privB == false) return 1;

            return (a['nama'] ?? '').toString().compareTo((b['nama'] ?? '').toString());
          });

          return ListView.builder(
            itemCount: listData.length,
            padding: const EdgeInsets.only(bottom: 100, top: 10),
            itemBuilder: (context, index) {
              final data = listData[index];
              final String status = data['status']?.toString() ?? 'Pending';
              final String state = data['alumni_state']?.toString().toLowerCase() ?? 'no';
              final bool isPrivilege = data['privilege'] == true;
              bool isPending = status == 'Pending';

              return Card(
                color: isPending ? const Color(0xFFD4AF37).withOpacity(0.1) : Colors.white.withOpacity(0.05),
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                  side: BorderSide(
                    color: isPending ? const Color(0xFFD4AF37) : Colors.white10,
                    width: isPending ? 1.5 : 0.5
                  ),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  title: Text(data['nama'] ?? '-', 
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Angkatan: ${data['angkatan'] ?? '-'}", style: const TextStyle(color: Colors.white60, fontSize: 12)),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 8,
                        children: [
                          _buildBadge(isPrivilege ? "PRIVILEGE AKTIF" : "TANPA PRIVILEGE", 
                              isPrivilege ? Colors.purpleAccent : Colors.blueGrey),
                          _buildBadge(status.toUpperCase(), 
                              isPending ? Colors.orange : (status == 'Approved' ? Colors.green : Colors.red)),
                          _buildBadge("STATE: ${state.toUpperCase()}", 
                              state == 'yes' ? Colors.teal : Colors.redAccent),
                        ],
                      ),
                    ],
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.settings_suggest, color: Color(0xFFD4AF37), size: 28),
                    onPressed: () => _showEditDialog(data),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.4), width: 1),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold)),
    );
  }

  void _showEditDialog(Map<String, dynamic> data) {
    String currentStatus = data['status']?.toString() ?? 'Pending';
    String currentState = data['alumni_state']?.toString().toLowerCase() ?? 'yes';
    bool isPrivilege = data['privilege'] == true;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color.fromARGB(255, 12, 45, 35),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(left: 20, right: 20, top: 15, bottom: MediaQuery.of(context).viewInsets.bottom + 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 20),
              Text("EDIT STATUS CEPAT", style: GoogleFonts.poppins(color: const Color(0xFFD4AF37), fontWeight: FontWeight.bold)),
              const SizedBox(height: 25),
              _buildDropdownRow("Status Approval", currentStatus, ['Pending', 'Approved', 'Rejected'], (val) {
                setModalState(() => currentStatus = val!);
                _updateQuickData(data['id'].toString(), 'status', val);
              }),
              _buildDropdownRow("Alumni State", currentState, ['yes', 'no'], (val) {
                setModalState(() => currentState = val!);
                _updateQuickData(data['id'].toString(), 'alumni_state', val);
              }),
              const Divider(color: Colors.white10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text("Privilege Khusus", style: TextStyle(color: Colors.white, fontSize: 14)),
                value: isPrivilege,
                activeColor: Colors.purpleAccent,
                onChanged: (val) {
                  setModalState(() => isPrivilege = val);
                  _updateQuickData(data['id'].toString(), 'privilege', val);
                },
              ),
              const SizedBox(height: 25),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD4AF37), 
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                ),
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => HalamanEditAlumniDetail(alumniData: data)));
                },
                child: const Text("EDIT PROFIL LENGKAP", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDropdownRow(String label, String value, List<String> items, Function(String?) onChanged) {
    if (!items.contains(value)) value = items.first;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 14)),
        DropdownButton<String>(
          value: value,
          underline: Container(),
          dropdownColor: const Color.fromARGB(255, 10, 99, 71),
          style: const TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold),
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e.toUpperCase()))).toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}