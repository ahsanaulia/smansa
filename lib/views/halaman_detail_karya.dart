import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Penting: Untuk fitur Clipboard
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:visibility_detector/visibility_detector.dart';
import 'package:share_plus/share_plus.dart'; // Penting: Untuk fitur Share
import 'dart:ui_web' as ui;
import 'package:web/web.dart' as web;

class HalamanDetailKarya extends StatefulWidget {
  final Map<String, dynamic> item;
  const HalamanDetailKarya({super.key, required this.item});

  @override
  State<HalamanDetailKarya> createState() => _HalamanDetailKaryaState();
}

class _HalamanDetailKaryaState extends State<HalamanDetailKarya> {
  final SupabaseClient supabase = Supabase.instance.client;
  final TextEditingController _commentController = TextEditingController();
  List<Map<String, dynamic>> _comments = [];
  bool _isLoadingComments = true;
  bool _isSending = false;
  bool _isPageVisible = true;

  // Warna tema (Sesuai database/admin setting)
  static const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
  static const Color brushedGold = Color(0xFFD4AF37);
  static const Color ivoryWhite = Color(0xFFF9F9F7);
  static const Color deepBlack = Color(0xFF1A1A1A);

  @override
  void initState() {
    super.initState();
    _fetchComments();
    if (kIsWeb) {
      _registerVideoIframe();
    }
  }

  // --- FUNGSI SHARE & COPY TO MEMORY ---
  Future<void> _handleShare() async {
    final penulis = widget.item['data_penulis'];
    String namaPenulis = penulis?['nama'] ?? "Alumni";
    String gelar = (penulis?['gelar'] != null && penulis?['gelar'] != '') ? ", ${penulis['gelar']}" : "";
    String angkatan = penulis?['angkatan'] != null ? " (Angk. ${penulis['angkatan']})" : "";
    
    // Susunan konten: Judul -> Link -> Penulis -> Isi
    String shareContent = """
${widget.item['judul_saran'] ?? 'Karya Alumni IKA SMANSA'}

${widget.item['picture_url'] ?? ''}

Penulis: $namaPenulis$gelar$angkatan
Selengkapnya via ikasmansa.online

${widget.item['isi_saran'] ?? ''}


""";

    // 1. Salin ke Memori (Clipboard)
    await Clipboard.setData(ClipboardData(text: shareContent));

    // 2. Beri Feedback SnackBar
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Konten disalin ke memori & siap dibagikan"),
          backgroundColor: midnightEmerald,
          duration: Duration(seconds: 2),
        ),
      );
    }

    // 3. Buka Dialog Share System (WA, FB, IG, dll)
    await Share.share(shareContent, subject: widget.item['judul_saran']);
  }

  String? _getYoutubeId(String? url) {
    if (url == null || url.isEmpty) return null;
    final regex = RegExp(
        r'^.*((youtu.be\/)|(v\/)|(\/u\/\w\/)|(embed\/)|(watch\?))\??v?=?([^#&?]*).*');
    final match = regex.firstMatch(url);
    return (match != null && match.group(7)!.length == 11) ? match.group(7) : null;
  }

  void _registerVideoIframe() {
    final videoId = _getYoutubeId(widget.item['picture_url']);
    if (videoId == null) return;

    // ignore: undefined_prefixed_name
    ui.platformViewRegistry.registerViewFactory(
      'youtube-karya-${widget.item['id']}',
      (int viewId) => web.HTMLIFrameElement()
        ..src = "https://www.youtube.com/embed/$videoId?autoplay=1&mute=1&rel=0"
        ..style.border = 'none'
        ..width = '100%'
        ..height = '100%'
        ..allow = "autoplay; encrypted-media",
    );
  }

  Future<void> _fetchComments() async {
    try {
      if (!mounted) return;
      setState(() => _isLoadingComments = true);

      final resKomentar = await supabase
          .from('komentar_karya')
          .select('*')
          .eq('karya_id', widget.item['id'])
          .order('created_at', ascending: false);

      final resAlumni = await supabase.from('alumni').select('user_id, nama, gelar');
      final List<Map<String, dynamic>> listKomentar = List<Map<String, dynamic>>.from(resKomentar);
      final List<Map<String, dynamic>> listAlumni = List<Map<String, dynamic>>.from(resAlumni);

      List<Map<String, dynamic>> gabungKomentar = listKomentar.map((komentar) {
        final profil = listAlumni.firstWhere(
          (a) => a['user_id'].toString() == komentar['user_id'].toString(),
          orElse: () => {'nama': 'Alumni'},
        );
        return {
          ...komentar,
          'nama_pengirim': profil['nama'],
          'gelar_pengirim': profil['gelar'] ?? '',
        };
      }).toList();

      if (mounted) {
        setState(() {
          _comments = gabungKomentar;
          _isLoadingComments = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingComments = false);
    }
  }

  Future<void> _postComment() async {
    final user = supabase.auth.currentUser;
    if (user == null || _commentController.text.trim().isEmpty) return;

    setState(() => _isSending = true);
    try {
      await supabase.from('komentar_karya').insert({
        'karya_id': widget.item['id'],
        'user_id': user.id,
        'isi_komentar': _commentController.text.trim(),
      });
      _commentController.clear();
      _fetchComments();
      FocusScope.of(context).unfocus();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal mengirim komentar")));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = supabase.auth.currentUser;
    final videoId = _getYoutubeId(widget.item['picture_url']);
    
    final penulis = widget.item['data_penulis'];
    String namaPenulis = penulis?['nama'] ?? "Alumni - IKA SMANSA";
    String gelar = (penulis?['gelar'] != null && penulis?['gelar'] != '') ? ", ${penulis['gelar']}" : "";
    String angkatan = penulis?['angkatan'] != null ? " (Angk. ${penulis['angkatan']})" : "";

    return VisibilityDetector(
      key: Key('karya-detail-${widget.item['id']}'),
      onVisibilityChanged: (info) {
        if (mounted) setState(() => _isPageVisible = info.visibleFraction > 0.5);
      },
      child: Scaffold(
        backgroundColor: ivoryWhite,
        body: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  _buildModernAppBar(videoId),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(25, 30, 25, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildBadge(widget.item['kategori'] ?? "Karya"),
                              // TOMBOL SHARE DI BODY
                              IconButton(
                                icon: const Icon(Icons.share_outlined, color: midnightEmerald, size: 28),
                                onPressed: _handleShare,
                                tooltip: "Salin & Bagikan",
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Text(
                            widget.item['judul_saran'] ?? "Tanpa Judul",
                            style: GoogleFonts.poppins(fontSize: 32, fontWeight: FontWeight.w900, color: deepBlack, height: 1.2),
                          ),
                          const SizedBox(height: 15),
                          Text(
                            "$namaPenulis$gelar$angkatan",
                            style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600, color: midnightEmerald),
                          ),
                          const SizedBox(height: 20),
                          const Divider(color: Colors.black12, thickness: 1),
                          const SizedBox(height: 25),
                          Text(
                            widget.item['isi_saran'] ?? '',
                            style: GoogleFonts.poppins(fontSize: 17, height: 1.8, color: deepBlack.withOpacity(0.8)),
                          ),
                          const SizedBox(height: 50),
                          _buildDiscussionHeader(),
                        ],
                      ),
                    ),
                  ),
                  _buildCommentList(),
                  const SliverToBoxAdapter(child: SizedBox(height: 120)),
                ],
              ),
            ),
            _buildModernInput(user != null),
          ],
        ),
      ),
    );
  }

  Widget _buildModernAppBar(String? videoId) {
    return SliverAppBar(
      expandedHeight: 450,
      pinned: true,
      elevation: 0,
      backgroundColor: midnightEmerald,
      leading: Padding(
        padding: const EdgeInsets.only(left: 10),
        child: Center(
          child: CircleAvatar(
            backgroundColor: Colors.black45,
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
      ),
      actions: [
        // TOMBOL SHARE DI APPBAR
        Padding(
          padding: const EdgeInsets.only(right: 10),
          child: CircleAvatar(
            backgroundColor: Colors.black45,
            child: IconButton(
              icon: const Icon(Icons.share, color: Colors.white, size: 18),
              onPressed: _handleShare,
            ),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 55),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                child: _buildHeaderMedia(videoId),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderMedia(String? videoId) {
    if (videoId != null && _isPageVisible) {
      return HtmlElementView(viewType: 'youtube-karya-${widget.item['id']}');
    } else if (widget.item['picture_url'] != null) {
      return Image.network(
        videoId != null 
          ? "https://img.youtube.com/vi/$videoId/maxresdefault.jpg" 
          : widget.item['picture_url'],
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(color: midnightEmerald, child: const Icon(Icons.broken_image, color: Colors.white24)),
      );
    }
    return Container(color: midnightEmerald);
  }

  Widget _buildBadge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(color: midnightEmerald, borderRadius: BorderRadius.circular(6)),
      child: Text(
        label.toUpperCase(),
        style: GoogleFonts.poppins(color: brushedGold, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2),
      ),
    );
  }

  Widget _buildDiscussionHeader() {
    return Row(
      children: [
        Container(width: 4, height: 24, decoration: BoxDecoration(color: midnightEmerald, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 12),
        Text("Diskusi Karya", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: deepBlack)),
        const Spacer(),
        Text("${_comments.length} Komentar", style: GoogleFonts.poppins(color: Colors.grey, fontSize: 13)),
      ],
    );
  }

  Widget _buildCommentList() {
    if (_isLoadingComments) {
      return const SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(color: midnightEmerald))));
    }
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 20),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final c = _comments[index];
            return Container(
              margin: const EdgeInsets.only(bottom: 15),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "${c['nama_pengirim']}${c['gelar_pengirim'] != '' ? ', ${c['gelar_pengirim']}' : ''}",
                    style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13, color: midnightEmerald),
                  ),
                  const SizedBox(height: 5),
                  Text(c['isi_komentar'], style: GoogleFonts.poppins(fontSize: 14, color: deepBlack.withOpacity(0.7))),
                ],
              ),
            );
          },
          childCount: _comments.length,
        ),
      ),
    );
  }

  Widget _buildModernInput(bool isLoggedIn) {
    if (!isLoggedIn) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        color: Colors.amber.shade50,
        child: SafeArea(child: Text("Silakan login untuk memberikan komentar.", textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 13, color: Colors.orange.shade900))),
      );
    }
    return Container(
      padding: EdgeInsets.fromLTRB(20, 15, 20, MediaQuery.of(context).viewInsets.bottom + 15),
      decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, -5))]),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(color: ivoryWhite, borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.black12)),
              child: TextField(
                controller: _commentController,
                decoration: const InputDecoration(hintText: "Tulis komentar...", border: InputBorder.none),
              ),
            ),
          ),
          const SizedBox(width: 12),
          _isSending
              ? const CircularProgressIndicator(color: midnightEmerald)
              : GestureDetector(
                  onTap: _postComment,
                  child: const CircleAvatar(backgroundColor: midnightEmerald, radius: 24, child: Icon(Icons.send_rounded, color: brushedGold, size: 22)),
                ),
        ],
      ),
    );
  }
}