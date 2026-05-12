
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import '../models/alumni_model.dart';
import '../models/reels_comment_model.dart';
import 'login_page.dart';

class HomeReelsPage extends StatefulWidget {
  final bool active;
  final User? user;
  final VoidCallback onLogoutSuccess;
  
  const HomeReelsPage({
    super.key,
    required this.active,
    required this.onLogoutSuccess,
    this.user,
  });

  @override
  State<HomeReelsPage> createState() => _HomeReelsPageState();
}

class _HomeReelsPageState extends State<HomeReelsPage> {
  final PageController _pageController = PageController();
  final Map<int, bool> _likedStatusMap = {};
  late Future<List<dynamic>> _alumniFuture;

  // Variabel Warna Utama
  static const Color midnightEmerald = Color(0xFF0A2A22);
  static const Color brushedGold = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  void _refreshData() {
    setState(() {
      _alumniFuture = Supabase.instance.client
          .from('alumni')
          .select()
          .eq('status', 'Approved')
          .ilike('alumni_state', 'yes')
          .not('video_url', 'is', null)
          .neq('video_url', '')
          .order('id');
    });
  }

  void _updateAuthStatus() {
    if (!mounted) return;
    _refreshData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: midnightEmerald, // Mengganti Colors.black
      body: FutureBuilder<List<dynamic>>(
        future: _alumniFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: brushedGold),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                "Error: ${snapshot.error}",
                style: const TextStyle(color: Colors.white),
              ),
            );
          }

          final List<Alumni> alumniList = (snapshot.data as List)
              .map((data) => Alumni.fromMap(data))
              .toList();

          if (alumniList.isEmpty) {
            return const Center(
              child: Text(
                "Belum ada video alumni",
                style: TextStyle(color: Colors.white54),
              ),
            );
          }

          return PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            itemCount: alumniList.length,
            itemBuilder: (context, index) {
              final alumni = alumniList[index];
              return ReelPlayer(
                key: ValueKey(alumni.id),
                alumni: alumni,
                isPageActive: widget.active,
                isLoggedIn: widget.user != null,
                user: widget.user,
                onAuthTrigger: _updateAuthStatus,
                onLogout: widget.onLogoutSuccess,
                isInitiallyLiked: _likedStatusMap[alumni.id] ?? false,
                onLikeChanged: (newStatus) =>
                    _likedStatusMap[alumni.id] = newStatus,
                onVideoFinished: () {
                  if (index < alumniList.length - 1) {
                    _pageController.nextPage(
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeInOut,
                    );
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}

class ReelPlayer extends StatefulWidget {
  final bool isPageActive;
  final Alumni alumni;
  final VoidCallback onVideoFinished;
  final bool isInitiallyLiked;
  final Function(bool) onLikeChanged;
  final VoidCallback onAuthTrigger;
  final VoidCallback onLogout;
  final bool isLoggedIn;
  final User? user;

  const ReelPlayer({
    super.key,
    required this.alumni,
    required this.onVideoFinished,
    required this.isInitiallyLiked,
    required this.onLikeChanged,
    required this.isLoggedIn,
    required this.onAuthTrigger,
    required this.onLogout,
    required this.isPageActive,
    this.user,
  });

  @override
  State<ReelPlayer> createState() => _ReelPlayerState();
}

class _ReelPlayerState extends State<ReelPlayer> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;
  bool _isFinished = false;
  late bool _isLiked;
  int _extraLikes = 0;
  bool _isMuted = true;

  // Konstanta Warna Lokal
  static const Color midnightEmerald = Color(0xFF0A2A22);
  static const Color brushedGold = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    _isLiked = widget.isInitiallyLiked;
    _initPlayer();
  }

  @override
  void didUpdateWidget(covariant ReelPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isInitialized) {
      if (!widget.isPageActive) {
        _controller.pause();
      } else {
        _controller.play();
      }
    }
  }

  void _initPlayer() {
    _controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.alumni.videoUrl),
    );

    _controller.initialize().then((_) {
      if (!mounted) return;
      setState(() {
        _isInitialized = true;
        _controller.setVolume(_isMuted ? 0 : 1.0);
        if (widget.isPageActive) _controller.play();
      });

      _controller.addListener(() {
        if (!mounted) return;
        if (_controller.value.position >= _controller.value.duration &&
            !_isFinished &&
            !_controller.value.isLooping) {
          _isFinished = true;
          widget.onVideoFinished();
        }
      });
    });
  }

  IconData _getKategoriIcon(String? kategori) {
    switch (kategori) {
      case "Politics": return Icons.gavel;
      case "Public Sector": return Icons.account_balance;
      case "Corporate & Industry": return Icons.factory;
      case "Commerce": return Icons.storefront;
      case "Agro-Marine": return Icons.agriculture;
      case "Tech & Digital": return Icons.biotech;
      case "Infrastructure": return Icons.construction;
      case "Education": return Icons.auto_stories;
      case "Professional Services": return Icons.verified_user;
      default: return Icons.work_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Latar Belakang Gradasi Mahal (Tampil saat video belum full/loading)
        Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [midnightEmerald, Color(0xFF051411)],
            ),
          ),
          child: _isInitialized
              ? GestureDetector(
                  onTap: () {
                    setState(() {
                      _controller.value.isPlaying
                          ? _controller.pause()
                          : _controller.play();
                    });
                  },
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: _controller.value.aspectRatio,
                      child: VideoPlayer(_controller),
                    ),
                  ),
                )
              : const Center(
                  child: CircularProgressIndicator(color: brushedGold),
                ),
        ),

        // Gradient Overlay (Shadow agar teks terbaca)
        Positioned.fill(
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    midnightEmerald.withOpacity(0.8),
                    midnightEmerald,
                  ],
                  stops: const [0.6, 0.85, 1.0],
                ),
              ),
            ),
          ),
        ),

        // Badge Kiri (Angkatan & Profesi)
        Positioned(
          left: 15,
          bottom: 220,
          child: Column(
            children: [
              if (widget.alumni.angkatan != null)
                _badgeCircle("A-${widget.alumni.angkatan}"),
              const SizedBox(height: 12),
              _badgeIcon(_getKategoriIcon(widget.alumni.kategoriprofesi)),
            ],
          ),
        ),

        // Info Bottom (Nama & Caption)
        Positioned(
          bottom: 40,
          left: 20,
          right: 90,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.alumni.namaLengkap,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "${widget.alumni.kategoriprofesi ?? ''} • ${widget.alumni.kota}",
                style: const TextStyle(
                  color: brushedGold, // Menggunakan Brushed Gold
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.alumni.caption ?? '',
                style: const TextStyle(color: Colors.white70, fontSize: 14),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),

        // Actions Side (Bio, Like, Comment, WA)
        Positioned(
          right: 15,
          bottom: 100,
          child: Column(
            children: [
              _sideAction(
                Icons.assignment_ind,
                "Bio",
                color: brushedGold,
                onTap: _openBiodata,
              ),
              const SizedBox(height: 18),
              _sideAction(
                _isLiked ? Icons.favorite : Icons.favorite_border,
                "${(widget.alumni.likes ?? 0) + _extraLikes}",
                color: _isLiked ? Colors.redAccent : Colors.white,
                onTap: _handleLike,
              ),
              const SizedBox(height: 18),
              _sideAction(Icons.comment, "Komen", onTap: _openComments),
              const SizedBox(height: 18),
              _sideAction(
                Icons.chat,
                "WA",
                color: Colors.greenAccent,
                onTap: () => _launchWA(widget.alumni.whatsapp),
              ),
            ],
          ),
        ),

        // Top Controls (Mute & Login/Logout)
        Positioned(
          top: 60,
          right: 20,
          child: Column(
            children: [
              GestureDetector(
                onTap: widget.isLoggedIn ? _handleLogout : _showLoginDialog,
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: widget.isLoggedIn
                          ? brushedGold.withOpacity(0.9)
                          : Colors.black45,
                      child: Icon(
                        widget.isLoggedIn ? Icons.person : Icons.login_rounded,
                        color: widget.isLoggedIn ? midnightEmerald : Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.isLoggedIn ? "Logout" : "Login",
                      style: TextStyle(
                        color: widget.isLoggedIn ? brushedGold : Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        shadows: const [Shadow(blurRadius: 4, color: Colors.black)],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () {
                  setState(() {
                    _isMuted = !_isMuted;
                    _controller.setVolume(_isMuted ? 0 : 1.0);
                  });
                },
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.black45,
                  child: Icon(
                    _isMuted ? Icons.volume_off : Icons.volume_up,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBioSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 15, bottom: 10),
          child: Text(title, style: const TextStyle(color: brushedGold, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
        ),
        ...children,
        const SizedBox(height: 5),
      ],
    );
  }

  Widget _bioTile(IconData icon, String label, String val) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: brushedGold.withOpacity(0.7), size: 18),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: Colors.white38, fontSize: 11)),
              const SizedBox(height: 2),
              Text(
                val, 
                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _badgeCircle(String text) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: brushedGold, width: 2),
        color: midnightEmerald.withOpacity(0.5),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _badgeIcon(IconData icon) {
    return Container(
      width: 38,
      height: 38,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: brushedGold,
      ),
      child: Icon(icon, color: midnightEmerald, size: 18),
    );
  }

  Widget _sideAction(IconData icon, String label, {VoidCallback? onTap, Color color = Colors.white}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  void _showLoginDialog() {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: midnightEmerald,
        title: const Text("Login Alumni", style: TextStyle(color: brushedGold)),
        content: const Text("Silakan login untuk fitur interaksi.", style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text("Tutup", style: TextStyle(color: Colors.white38))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: brushedGold),
            onPressed: () {
              Navigator.pop(c);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const LoginPage()));
            },
            child: const Text("Login", style: TextStyle(color: midnightEmerald)),
          ),
        ],
      ),
    );
  }

  Future<void> _handleLogout() async {
    await Supabase.instance.client.auth.signOut();
    widget.onLogout();
  }

  Future<void> _handleLike() async {
    if (!widget.isLoggedIn) {
      _showLoginDialog();
      return;
    }
    setState(() {
      _isLiked = !_isLiked;
      _isLiked ? _extraLikes++ : _extraLikes--;
    });
    widget.onLikeChanged(_isLiked);
    try {
      final rpc = _isLiked ? 'increment_likes' : 'decrement_likes';
      await Supabase.instance.client.rpc(rpc, params: {'target_id': widget.alumni.id});
    } catch (e) {
      debugPrint("Like error: $e");
    }
  }

  void _openComments() {
    if (!widget.isLoggedIn) {
      _showLoginDialog();
      return;
    }
    if (_controller.value.isPlaying) _controller.pause();

    final TextEditingController commentController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          height: MediaQuery.of(context).size.height * 0.75,
          decoration: const BoxDecoration(
            color: Color(0xFF071A16), // Lebih gelap dari Midnight Emerald
            borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text("Komentar Alumni", style: TextStyle(color: brushedGold, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
              const Divider(color: Colors.white10),
              Expanded(
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: Supabase.instance.client.from('reels_comments').stream(primaryKey: ['id']).eq('alumni_id', widget.alumni.id).order('created_at', ascending: false),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: brushedGold));
                    final comments = (snapshot.data ?? []).map((item) => ReelsComment.fromMap(item)).toList();
                    return ListView.builder(
                      itemCount: comments.length,
                      itemBuilder: (context, index) {
                        final c = comments[index];
                        return ListTile(
                          leading: CircleAvatar(backgroundColor: brushedGold, child: Text(c.userFullName.isNotEmpty ? c.userFullName[0].toUpperCase() : "?", style: const TextStyle(color: midnightEmerald, fontWeight: FontWeight.bold))),
                          title: Text(c.userFullName, style: const TextStyle(color: brushedGold, fontWeight: FontWeight.bold, fontSize: 14)),
                          subtitle: Text(c.commentBody, style: const TextStyle(color: Colors.white)),
                        );
                      },
                    );
                  },
                ),
              ),
              Padding(
                padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom + 20, left: 16, right: 16, top: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: commentController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: "Tulis komentar...",
                          hintStyle: const TextStyle(color: Colors.white24),
                          fillColor: Colors.white10,
                          filled: true,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CircleAvatar(
                      backgroundColor: brushedGold,
                      child: IconButton(
                        icon: const Icon(Icons.send, color: midnightEmerald, size: 20),
                        onPressed: () async {
                          if (commentController.text.trim().isEmpty) return;
                          final fullName = widget.user?.userMetadata?['full_name'] ?? 'Alumni';
                          await Supabase.instance.client.from('reels_comments').insert({
                            'alumni_id': widget.alumni.id,
                            'user_id': widget.user?.id,
                            'user_full_name': fullName,
                            'comment_body': commentController.text.trim(),
                          });
                          commentController.clear();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ).then((_) {
      if (mounted && widget.isPageActive) _controller.play();
    });
  }


  void _openBiodata() {
    if (!widget.isLoggedIn) {
      _showLoginDialog();
      return;
    }
    
    // Pause video saat buka biodata agar fokus
    if (_controller.value.isPlaying) _controller.pause();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (c) => Container(
        height: MediaQuery.of(context).size.height * 0.7, // Tinggi 70% layar
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        decoration: const BoxDecoration(
          color: Color(0xFF071A16),
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          children: [
            // Handle Bar
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            
            // Header: Nama & Gelar
            Text(
              "${widget.alumni.namaLengkap}${widget.alumni.gelar != null ? ', ${widget.alumni.gelar}' : ''}",
              textAlign: TextAlign.center,
              style: const TextStyle(color: brushedGold, fontSize: 20, fontWeight: FontWeight.bold),
            ),
            Text(
              "Panggilan: ${widget.alumni.panggilan ?? '-'}",
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
            
            const Divider(color: Colors.white10, height: 30),
            
            Expanded(
              child: ListView(
                children: [
                  _buildBioSection("RIWAYAT ", [
                    _bioTile(Icons.group, "Angkatan", widget.alumni.angkatan?.toString() ?? "-"),
                    _bioTile(Icons.calendar_today, "Tahun Masuk", widget.alumni.masukthn?.toString() ?? "-"),
                    _bioTile(Icons.location_city, "Asal Kota", widget.alumni.kabupatenasal ?? "-"),
                  ]),
                  
                  _buildBioSection("PROFESI & KEAHLIAN", [
                    _bioTile(Icons.category, "Kategori", widget.alumni.kategoriprofesi ?? "-"),
                    _bioTile(Icons.work, "Profesi", widget.alumni.profesi ?? "-"),
                    _bioTile(Icons.business, "Lembaga", widget.alumni.lembaga ?? "-"),
                    _bioTile(Icons.interests, "Hobi", widget.alumni.hobi ?? "-"),
                  ]),
                  
                  _buildBioSection("DOMISILI SAAT INI", [
                    _bioTile(Icons.map, "Alamat", widget.alumni.alamat ?? "-"),
                    _bioTile(Icons.location_on, "Kota/Prov", "${widget.alumni.kota ?? '-'}, ${widget.alumni.negara ?? '-'}"),
                    _bioTile(Icons.public, "Negara", widget.alumni.negara ?? "-"),
                  ]),

                  const SizedBox(height: 20),
                  // Tombol Hubungi Langsung di dalam Bio
                  ElevatedButton.icon(
                    onPressed: () => _launchWA(widget.alumni.whatsapp),
                    icon: const Icon(Icons.chat, size: 18),
                    label: const Text("HUBUNGI VIA WHATSAPP"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.withOpacity(0.2),
                      foregroundColor: Colors.greenAccent,
                      side: const BorderSide(color: Colors.greenAccent),
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ],
        ),
      ),
    ).then((_) {
      // Play kembali video saat bottomsheet ditutup
      if (mounted && widget.isPageActive) _controller.play();
    });
  }



  Future<void> _launchWA(String? phone) async {
    if (phone == null || !widget.isLoggedIn) {
      _showLoginDialog();
      return;
    }
    final url = Uri.parse("https://wa.me/${phone.replaceAll(RegExp(r'[^0-9]'), '')}");
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}