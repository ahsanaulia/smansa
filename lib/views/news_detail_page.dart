import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Penting: Untuk fitur Clipboard
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
// import 'package:url_launcher/url_launcher.dart';
import 'dart:ui_web' as ui; 
import 'package:web/web.dart' as web; 
import 'package:visibility_detector/visibility_detector.dart'; 
import '../models/news_model.dart';
import '../models/comment_model.dart';

class NewsDetailPage extends StatefulWidget {
  final News news;
  const NewsDetailPage({super.key, required this.news});

  @override
  State<NewsDetailPage> createState() => _NewsDetailPageState();
}

class _NewsDetailPageState extends State<NewsDetailPage> {
  final _supabase = Supabase.instance.client;
  final _commentController = TextEditingController();
  List<NewsComment> _comments = [];
  bool _isLoadingComments = true;
  bool _isPageVisible = true;

  // Palette warna
  static const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
  static const Color ivoryWhite = Color(0xFFF9F9F7);
  static const Color brushedGold = Color(0xFFD4AF37);
  static const Color deepBlack = Color(0xFF1A1A1A);

  @override
  void initState() {
    super.initState();
    _fetchComments();
    if (kIsWeb) {
      _registerVideoIframe();
    }
  }

  // --- LOGIC VIDEO ---
  String? _getYoutubeId(String? url) {
    if (url == null || url.isEmpty) return null;
    final regex = RegExp(r'^.*((youtu.be\/)|(v\/)|(\/u\/\w\/)|(embed\/)|(watch\?))\??v?=?([^#&?]*).*');
    final match = regex.firstMatch(url);
    return (match != null && match.group(7)!.length == 11) ? match.group(7) : null;
  }

  void _registerVideoIframe() {
    final videoId = _getYoutubeId(widget.news.imageUrl);
    if (videoId == null) return;

    // ignore: undefined_prefixed_name
    ui.platformViewRegistry.registerViewFactory(
      'youtube-detail-${widget.news.id}',
      (int viewId) {
        final iframe = web.HTMLIFrameElement()
          ..src = "https://www.youtube.com/embed/$videoId?autoplay=1&mute=1&rel=0"
          ..style.border = 'none'
          ..width = '100%'
          ..height = '100%'
          ..allow = "autoplay; encrypted-media";
        return iframe;
      },
    );
  }

  // --- SHARE & COPY LOGIC (SAMA DENGAN DETAIL KARYA) ---
  void _shareNews() async {
    // Susunan konten: Judul -> Link -> Cuplikan Isi -> Penutup
    final String shareText = """
${widget.news.title}

${widget.news.imageUrl ?? ''}

${widget.news.content.length > 500 ? '${widget.news.content.substring(0, 500)}...' : widget.news.content}

Selengkapnya via smansa.or.id
""";
    
    // 1. Salin ke Memori (Clipboard)
    await Clipboard.setData(ClipboardData(text: shareText));

    // 2. Beri Feedback SnackBar
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Berita disalin ke memori & siap dibagikan"),
          backgroundColor: midnightEmerald,
          duration: Duration(seconds: 2),
        ),
      );
    }

    // 3. Jalankan Fungsi Share System (Tanpa if kIsWeb lagi, seragam untuk semua)
    await Share.share(shareText, subject: widget.news.title);
  }

  // --- DATA FETCHING ---
  Future<void> _fetchComments() async {
    try {
      final data = await _supabase
          .from('news_comments')
          .select()
          .eq('news_id', widget.news.id)
          .order('created_at', ascending: false);

      if (!mounted) return;
      setState(() {
        _comments = (data as List).map((e) => NewsComment.fromMap(e)).toList();
        _isLoadingComments = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoadingComments = false);
    }
  }

  Future<void> _submitComment() async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      _showWarning("Silakan login terlebih dahulu.");
      return;
    }
    if (_commentController.text.trim().isEmpty) return;

    try {
      final alumniData = await _supabase.from('alumni').select('nama, gelar').eq('user_id', user.id).maybeSingle();
      String namaResmi = alumniData?['nama'] ?? "Alumni";
      if (alumniData?['gelar'] != null && alumniData?['gelar'] != '') {
        namaResmi += ", ${alumniData!['gelar']}";
      }

      await _supabase.from('news_comments').insert({
        'news_id': widget.news.id,
        'user_id': user.id,
        'user_name': namaResmi,
        'comment': _commentController.text.trim(),
      });

      _commentController.clear();
      _fetchComments();
      FocusScope.of(context).unfocus();
    } catch (e) {
      _showWarning("Gagal mengirim komentar.");
    }
  }

  void _showWarning(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.redAccent));
  }

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
      key: Key('news-detail-${widget.news.id}'),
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
                  _buildModernAppBar(),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(25, 25, 25, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildBadge(widget.news.category),
                              // Tombol Share di Body (Sama seperti Karya)
                              IconButton(
                                icon: const Icon(Icons.share_outlined, color: midnightEmerald, size: 28),
                                onPressed: _shareNews,
                                tooltip: "Salin & Bagikan",
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Text(
                            widget.news.title,
                            style: GoogleFonts.poppins(
                              fontSize: 26, 
                              fontWeight: FontWeight.bold, 
                              color: deepBlack, 
                              height: 1.3
                            ),
                          ),
                          const SizedBox(height: 15),
                          Row(
                            children: [
                              const Icon(Icons.access_time_rounded, color: Colors.grey, size: 16),
                              const SizedBox(width: 8),
                              Text(
                                "Publikasi: ${widget.news.createdAt.day}/${widget.news.createdAt.month}/${widget.news.createdAt.year}",
                                style: GoogleFonts.poppins(color: Colors.grey, fontSize: 13),
                              ),
                            ],
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 25),
                            child: Divider(color: Colors.black12, thickness: 1),
                          ),
                          Text(
                            widget.news.content,
                            style: GoogleFonts.poppins(
                              fontSize: 16, 
                              color: deepBlack.withValues(alpha: 0.8), 
                              height: 1.8,
                              letterSpacing: 0.3
                            ),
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
            _buildModernInput(),
          ],
        ),
      ),
    );
  }

  Widget _buildModernAppBar() {
    final videoId = _getYoutubeId(widget.news.imageUrl);
    final double topPadding = MediaQuery.of(context).padding.top + 10;

    return SliverAppBar(
      expandedHeight: 480, 
      pinned: true,
      elevation: 0,
      backgroundColor: midnightEmerald,
      leading: Padding(
        padding: const EdgeInsets.only(left: 10),
        child: Center(
          child: CircleAvatar(
            backgroundColor: Colors.black45,
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
      ),
      actions: [
        // Tombol Share di AppBar
        CircleAvatar(
          backgroundColor: Colors.black45,
          child: IconButton(
            icon: const Icon(Icons.share, color: Colors.white, size: 20),
            onPressed: _shareNews,
          ),
        ),
        const SizedBox(width: 15),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: EdgeInsets.only(top: topPadding + 40), 
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                child: _buildHeaderMedia(videoId),
              ),
            ),
            Positioned(
              top: 0, left: 0, right: 0,
              height: topPadding + 50,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black54, Colors.transparent],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderMedia(String? videoId) {
    if (videoId != null && _isPageVisible) {
      return HtmlElementView(viewType: 'youtube-detail-${widget.news.id}');
    } else if (widget.news.imageUrl != null) {
      return Image.network(
        videoId != null 
            ? "https://img.youtube.com/vi/$videoId/maxresdefault.jpg" 
            : widget.news.imageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(color: midnightEmerald),
      );
    }
    return Container(color: midnightEmerald);
  }

  Widget _buildBadge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: midnightEmerald,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label.toUpperCase(),
        style: GoogleFonts.poppins(color: brushedGold, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2),
      ),
    );
  }

  Widget _buildDiscussionHeader() {
    return Row(
      children: [
        Container(
          width: 4, height: 24,
          decoration: BoxDecoration(color: midnightEmerald, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 12),
        Text(
          "Diskusi Alumni",
          style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: deepBlack),
        ),
        const Spacer(),
        Text("${_comments.length} Komentar", style: GoogleFonts.poppins(color: Colors.grey, fontSize: 13)),
      ],
    );
  }

  Widget _buildCommentList() {
    if (_isLoadingComments) {
      return const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator(color: midnightEmerald)));
    }
    if (_comments.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            children: [
              Icon(Icons.chat_bubble_outline, color: Colors.grey[300], size: 50),
              const SizedBox(height: 10),
              Text("Belum ada komentar", style: GoogleFonts.poppins(color: Colors.grey)),
            ],
          ),
        ),
      );
    }
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) => _buildModernCommentItem(_comments[index]),
        childCount: _comments.length,
      ),
    );
  }

  Widget _buildModernCommentItem(NewsComment comment) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 25, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: midnightEmerald.withOpacity(0.1),
                radius: 15,
                child: Text(comment.userName.isNotEmpty ? comment.userName[0] : "A", style: const TextStyle(color: midnightEmerald, fontSize: 12, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(comment.userName, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 14, color: midnightEmerald)),
              ),
              Text("${comment.createdAt.day}/${comment.createdAt.month}", style: const TextStyle(color: Colors.grey, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 10),
          Text(comment.comment, style: GoogleFonts.poppins(color: deepBlack.withOpacity(0.7), fontSize: 14, height: 1.5)),
        ],
      ),
    );
  }

  Widget _buildModernInput() {
    return Container(
      padding: EdgeInsets.fromLTRB(20, 15, 20, MediaQuery.of(context).viewInsets.bottom + 15),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, -5))],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(color: ivoryWhite, borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.black12)),
              child: TextField(
                controller: _commentController,
                decoration: InputDecoration(
                  hintText: "Tulis komentar...",
                  hintStyle: GoogleFonts.poppins(fontSize: 14, color: Colors.grey),
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: _submitComment,
            child: const CircleAvatar(
              backgroundColor: midnightEmerald,
              radius: 24,
              child: Icon(Icons.send_rounded, color: brushedGold, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}