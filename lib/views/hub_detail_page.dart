import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'alumni_detail_page.dart';
import '../models/alumni_model.dart';

class HubDetailPage extends StatefulWidget {
  final String title;
  final String type;
  final dynamic value;

  const HubDetailPage({
    super.key,
    required this.title,
    required this.type,
    required this.value,
  });

  @override
  State<HubDetailPage> createState() => _HubDetailPageState();
}

class _HubDetailPageState extends State<HubDetailPage> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = true;
  List<Map<String, dynamic>> _alumniList = [];

  static const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
  static const Color brushedGold = Color(0xFFD4AF37);
  static const Color softIvory = Color(0xFFFDFDFB);

  @override
  void initState() {
    super.initState();
    _fetchCommunityMembers();
  }

  Future<void> _fetchCommunityMembers() async {
    try {
      final String? currentUserId = _supabase.auth.currentUser?.id;
      if (currentUserId == null) return;

      dynamic query;

      // 1. LOGIKA ANGKATAN
      if (widget.type == 'angkatan') {
        query = _supabase
            .from('alumni')
            .select('*')
            .eq('angkatan', widget.value)
            .eq('alumni_state', 'yes')
            .order('nama', ascending: true);
      } 
      
      // 2. LOGIKA KELAS (Eksklusif: Harus satu angkatan agar benar-benar teman sekelas)
      else if (widget.type == 'kelas') {
        final userData = await _supabase
            .from('alumni')
            .select('angkatan')
            .eq('user_id', currentUserId)
            .maybeSingle();

        if (userData != null) {
          query = _supabase
              .from('alumni_kelas_detail')
              .select('alumni!inner(*)')
              .eq('kelas_id', widget.value)
              .eq('alumni.angkatan', userData['angkatan']); 
        } else {
          query = _supabase.from('alumni_kelas_detail').select('alumni!inner(*)').eq('kelas_id', widget.value);
        }
      } 
      
      // 3. LOGIKA ORGANISASI (Inklusif: Irisan waktu/Overlap antar angkatan)
      else if (widget.type == 'organisasi') {
        final userPeriode = await _supabase
            .from('alumni_organisasi_detail')
            .select('masa_aktif_mulai, masa_aktif_selesai')
            .eq('user_id', currentUserId)
            .eq('organisasi_id', widget.value)
            .maybeSingle();

        if (userPeriode != null) {
          // Mencari siapa saja yang pernah aktif di rentang waktu yang sama
          query = _supabase
              .from('alumni_organisasi_detail')
              .select('alumni!inner(*)')
              .eq('organisasi_id', widget.value)
              .lte('masa_aktif_mulai', userPeriode['masa_aktif_selesai']) 
              .gte('masa_aktif_selesai', userPeriode['masa_aktif_mulai']);
        } else {
          query = _supabase.from('alumni_organisasi_detail').select('alumni!inner(*)').eq('organisasi_id', widget.value);
        }
      }

      final res = await query;
      List<Map<String, dynamic>> temp = [];
      for (var item in res) {
        if (widget.type == 'angkatan') {
          temp.add(item);
        } else if (item['alumni'] != null) {
          temp.add(item['alumni']);
        }
      }

      // Filter Duplikasi & Null Safety ID
      final ids = <String>{};
      temp.retainWhere((x) {
        final uId = x['user_id']?.toString();
        return uId != null && ids.add(uId);
      });

      // Sort Alfabetis Nama
      temp.sort((a, b) => (a['nama'] ?? "").toString().compareTo((b['nama'] ?? "").toString()));

      if (mounted) {
        setState(() {
          _alumniList = temp;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error Fetch: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: softIvory,
      // HEADER: Meniru frame main_screen agar menu/nav tetap terasa ada
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(110),
        child: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          automaticallyImplyLeading: false,
          toolbarHeight: 110,
          titleSpacing: 0,
          title: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_ios_new, size: 18, color: midnightEmerald),
                ),
                // LOGO BESAR 100
                Image.asset('assets/image/logoiapim.png', height: 100),
                const Spacer(),
                // const Icon(Icons.menu, color: midnightEmerald),
              ],
            ),
          ),
          shape: const Border(bottom: BorderSide(color: Color(0xFFEEEEEE))),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: midnightEmerald))
          : _buildMainContent(),
    );
  }

  Widget _buildMainContent() {
    if (_alumniList.isEmpty) return _buildEmpty();

    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 800),
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 20),
          itemCount: _alumniList.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) return _buildHeaderTitle();
            final person = _alumniList[index - 1];
            return _buildAlumniCard(person);
          },
        ),
      ),
    );
  }

  Widget _buildHeaderTitle() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20, left: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("CIRCLE COMMUNITY", style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.bold, color: brushedGold, letterSpacing: 1.5)),
          Text(widget.title.toUpperCase(), style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w900, color: midnightEmerald, height: 1.1)),
          const SizedBox(height: 5),
          Text("${_alumniList.length} Rekan ditemukan", style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey)),
          const Divider(height: 30, thickness: 1),
        ],
      ),
    );
  }

  Widget _buildAlumniCard(Map<String, dynamic> person) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: ListTile(
        dense: true, // LIST RAPAT
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: CircleAvatar(
          radius: 20,
          backgroundColor: softIvory,
          backgroundImage: (person['profile_url'] != null && person['profile_url'].toString().isNotEmpty)
              ? NetworkImage(person['profile_url'])
              : null,
          child: (person['profile_url'] == null || person['profile_url'].toString().isEmpty)
              ? const Icon(Icons.person, size: 20, color: midnightEmerald)
              : null,
        ),
        title: Text(person['nama'] ?? "-", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13, color: midnightEmerald)),
        subtitle: Text("${person['profesi'] ?? 'Alumni'} • Angkatan ${person['angkatan'] ?? '-'}", style: GoogleFonts.poppins(fontSize: 10, color: Colors.black54)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 10, color: Colors.black26),
        onTap: () {
          // CLICKABLE KE PROFILE
          final alumniObj = Alumni.fromMap(person);
          Navigator.push(context, MaterialPageRoute(builder: (context) => AlumniDetailPage(alumni: alumniObj)));
        },
      ),
    );
  }

  Widget _buildEmpty() {
    return const Center(child: Text("Data tidak ditemukan.", style: TextStyle(color: Colors.grey)));
  }
}