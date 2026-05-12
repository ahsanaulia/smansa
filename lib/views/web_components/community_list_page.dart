import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class CommunityListPage extends StatefulWidget {
  const CommunityListPage({super.key});

  @override
  State<CommunityListPage> createState() => _CommunityListPageState();
}

class _CommunityListPageState extends State<CommunityListPage> {
  final _supabase = Supabase.instance.client;
  Map<String, List<Map<String, dynamic>>> _groupedCommunities = {};
  bool _isLoading = true;

  static const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
  static const Color brushedGold = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    _checkAccessAndFetch(); // Verifikasi akses sebelum ambil data
  }

  // Lapis Baja Keamanan: Cek status di database saat halaman dimuat
  Future<void> _checkAccessAndFetch() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      _handleAccessDenied("Sesi berakhir. Silahkan login kembali.");
      return;
    }

    try {
      final res = await _supabase
          .from('alumni')
          .select('alumni_state, privilege')
          .eq('user_id', user.id)
          .maybeSingle();

      if (res == null) {
        _handleAccessDenied("Data alumni tidak ditemukan.");
        return;
      }

      final String state = (res['alumni_state'] ?? "").toString().toLowerCase();
      final bool hasPrivilege = res['privilege'] == true || res['privilege'].toString() == 'true';

      // Hanya izinkan jika state 'yes' dan memiliki privilege
      if (state == 'yes' && hasPrivilege) {
        await _fetchData();
      } else {
        _handleAccessDenied("Akses Ditolak: Khusus Alumni dengan akses Premium.");
      }
    } catch (e) {
      _handleAccessDenied("Terjadi kesalahan verifikasi sistem.");
    }
  }

  void _handleAccessDenied(String message) {
    if (mounted) {
      Navigator.of(context).pop(); // Tendang balik ke halaman sebelumnya
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message, style: GoogleFonts.poppins(fontSize: 12)),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(20),
        ),
      );
    }
  }

  Future<void> _fetchData() async {
    try {
      final data = await _supabase
          .from('communities')
          .select()
          .eq('is_active', true)
          .order('urutan', ascending: true);

      final List<Map<String, dynamic>> fetched = List<Map<String, dynamic>>.from(data);
      Map<String, List<Map<String, dynamic>>> grouped = {};
      for (var item in fetched) {
        String platform = item['official_platform'] ?? 'Lainnya';
        grouped.putIfAbsent(platform, () => []).add(item);
      }

      if (mounted) {
        setState(() {
          _groupedCommunities = grouped;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: midnightEmerald, size: 16),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "IKA SMANSA HUB • REALTIME MIRROR",
          style: GoogleFonts.poppins(color: midnightEmerald, fontWeight: FontWeight.w800, fontSize: 13, letterSpacing: 1.5),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(width: 40, child: LinearProgressIndicator(color: midnightEmerald, backgroundColor: Colors.transparent)),
                  const SizedBox(height: 15),
                  Text("VERIFIKASI AKSES ALUMNI...", style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.w600)),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(15),
              children: _groupedCommunities.keys.map((platform) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildCompactHeader(platform),
                    _buildColossalGrid(_groupedCommunities[platform]!),
                    const SizedBox(height: 30),
                  ],
                );
              }).toList(),
            ),
    );
  }

  Widget _buildCompactHeader(String platform) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15, left: 5),
      child: Row(
        children: [
          Text(platform.toUpperCase(), style: GoogleFonts.poppins(color: midnightEmerald, fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1)),
          const SizedBox(width: 10),
          Expanded(child: Divider(color: midnightEmerald.withOpacity(0.1))),
        ],
      ),
    );
  }

  Widget _buildColossalGrid(List<Map<String, dynamic>> communities) {
    return LayoutBuilder(
      builder: (context, constraints) {
        int crossAxisCount = constraints.maxWidth > 1100 ? 3 : (constraints.maxWidth > 700 ? 2 : 1);
        double spacing = 12;
        double itemWidth = (constraints.maxWidth - (spacing * (crossAxisCount - 1))) / crossAxisCount;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: communities.map((comm) => SizedBox(
            width: itemWidth,
            child: _buildCompactCard(comm),
          )).toList(),
        );
      },
    );
  }

  Widget _buildCompactCard(Map<String, dynamic> comm) {
    return Container(
      height: 420,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
        border: Border.all(color: Colors.black.withOpacity(0.05)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            color: const Color(0xFFF8F9FA),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _buildMiniLogo(comm['logo_url']),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            comm['community_name']?.toString().toUpperCase() ?? "",
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 13, color: midnightEmerald),
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            comm['official_platform'] ?? "Platform",
                            style: const TextStyle(fontSize: 9, color: brushedGold, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _launchURL(comm['platform_link']),
                      icon: const Icon(Icons.open_in_new, size: 16, color: midnightEmerald),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  comm['deskripsi'] ?? "Wadah kolaborasi alumni.",
                  style: GoogleFonts.poppins(fontSize: 10, color: Colors.black54, height: 1.3),
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              color: const Color(0xFFE5DDD5).withOpacity(0.5),
              child: _RealtimeChatMirror(groupName: comm['community_name'] ?? ""),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniLogo(String? url) {
    return Container(
      height: 36, width: 36,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: url != null ? Image.network(url, fit: BoxFit.cover, errorBuilder: (c, e, s) => _defaultIcon()) : _defaultIcon(),
      ),
    );
  }

  Widget _defaultIcon() => const Icon(Icons.groups_rounded, color: midnightEmerald, size: 18);

  Future<void> _launchURL(String? url) async {
    if (url == null || url.isEmpty) return;
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }
}

class _RealtimeChatMirror extends StatefulWidget {
  final String groupName;
  const _RealtimeChatMirror({required this.groupName});

  @override
  State<_RealtimeChatMirror> createState() => _RealtimeChatMirrorState();
}

class _RealtimeChatMirrorState extends State<_RealtimeChatMirror> {
  final ScrollController _scrollController = ScrollController();
  final _supabase = Supabase.instance.client;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _supabase
          .from('wa_group_mirror')
          .stream(primaryKey: ['id'])
          .eq('group_name', widget.groupName)
          .order('id', ascending: true),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: SizedBox(width: 20, child: LinearProgressIndicator(minHeight: 1)));

        final messages = snapshot.data!;
        
        if (messages.isNotEmpty) {
          _scrollToBottom();
        }

        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(10),
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final msg = messages[index];
            bool isMe = msg['is_me'] ?? false;

            return Align(
              alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.7),
                decoration: BoxDecoration(
                  color: isMe ? const Color(0xFFE2FFC7) : Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 1)],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!isMe)
                      Text(msg['sender_name'] ?? "User", style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Color(0xFF075E54))),
                    Text(msg['message_content'] ?? "", style: const TextStyle(fontSize: 10, color: Colors.black87, height: 1.2)),
                    const SizedBox(height: 2),
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Text(msg['wa_timestamp'] ?? "", style: const TextStyle(fontSize: 7, color: Colors.black38)),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}