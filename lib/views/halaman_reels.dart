// import 'dart:ui';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';
import 'package:google_fonts/google_fonts.dart';
// import 'package:share_plus/share_plus.dart';

// Import widget pendukung
// import 'halaman_live.dart';
import 'admin/dashboard_admin.dart'; 
import '../views/widgets/live_content_generator.dart';

class HalamanReels extends StatefulWidget {
  final User? user;
  final bool active;
  final VoidCallback? onLogoutSuccess;
  final Function(int)? onNavigate;

  const HalamanReels({
    super.key,
    this.user,
    this.active = false,
    this.onLogoutSuccess,
    this.onNavigate,
  });

  @override
  State<HalamanReels> createState() => _HalamanReelsState();
}

class _HalamanReelsState extends State<HalamanReels> {
  final _supabase = Supabase.instance.client;
  final PageController _pageController = PageController();
  bool isMuted = true;
  bool _isAdmin = false;
  int _totalItemsCount = 0; 
  StreamSubscription<AuthState>? _authSubscription;
  
  final List<Map<String, dynamic>> _extraSlots = [
    {'type': 'news', 'label': 'WARTA TERKINI', 'nav': 1},
    {'type': 'karya', 'label': 'KARYA & INSPIRASI', 'nav': 2},
    {'type': 'alumni', 'label': 'DATABASE ALUMNI', 'nav': 4},
  ];

  @override
  void initState() {
    super.initState();
    _checkAdminStatus();
    
    _authSubscription = _supabase.auth.onAuthStateChange.listen((data) {
      if (data.session == null) {
        if (mounted) setState(() => _isAdmin = false);
      } else {
        _checkAdminStatus();
      }
    });
  }

  Future<void> _checkAdminStatus() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;
    try {
      final res = await _supabase.from('alumni').select('is_admin').eq('user_id', user.id).maybeSingle();
      if (mounted) {
        setState(() => _isAdmin = (res != null && (res['is_admin'] == true || res['is_admin'].toString() == 'true')));
      }
    } catch (e) {
      if (mounted) setState(() => _isAdmin = false);
    }
  }

  void _handleNavigation() {
    if (_pageController.hasClients) {
      final int currentPage = _pageController.page?.round() ?? 0;

      if (currentPage < _totalItemsCount - 1) {
        _pageController.nextPage(
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOutQuart,
        );
      } else {
        _pageController.animateToPage(
          0,
          duration: const Duration(milliseconds: 1200),
          curve: Curves.fastOutSlowIn,
        );
      }
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, 
      extendBodyBehindAppBar: true,
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _supabase.from('jurnalistik_reels').select().order('created_at', ascending: false),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.white24));
          }
          
          final reelsData = snapshot.data ?? [];
          _totalItemsCount = reelsData.length + _extraSlots.length;

          return PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            itemCount: _totalItemsCount,
            itemBuilder: (context, index) {
              if (index < reelsData.length) {
                final item = reelsData[index];
                return VideoReelItem(
                  id: item['id'].toString(),
                  user: _supabase.auth.currentUser,
                  isAdmin: _isAdmin,
                  url: item['video_url'] ?? '',
                  judul: item['judul'] ?? 'Tanpa Judul',
                  deskripsi: item['deskripsi'] ?? '',
                  initialLikes: item['likes_count'] ?? 0,
                  isMuted: isMuted,
                  isActive: widget.active,
                  onMuteToggle: () => setState(() => isMuted = !isMuted),
                  onFinished: _handleNavigation,
                );
              } 
              else {
                final slotIndex = index - reelsData.length;
                final slot = _extraSlots[slotIndex];

                return SlotKontenOtomatis(
                  type: slot['type'],
                  label: slot['label'],
                  navTo: slot['nav'],
                  isAdmin: _isAdmin,
                  isMuted: isMuted,
                  isActive: widget.active,
                  onMuteToggle: () => setState(() => isMuted = !isMuted),
                  onFinished: _handleNavigation,
                  onNavigate: widget.onNavigate,
                );
              }
            },
          );
        },
      ),
    );
  }
}

// --- WIDGET SLOT NON-VIDEO (News/Karya/Alumni) ---
class SlotKontenOtomatis extends StatefulWidget {
  final String type;
  final String label;
  final int navTo;
  final bool isAdmin;
  final bool isMuted;
  final bool isActive;
  final VoidCallback onFinished;
  final VoidCallback onMuteToggle;
  final Function(int)? onNavigate;

  const SlotKontenOtomatis({
    super.key, required this.type, required this.label, required this.navTo,
    required this.isAdmin, required this.isMuted,
    required this.isActive, required this.onFinished, required this.onMuteToggle, this.onNavigate,
  });

  @override
  State<SlotKontenOtomatis> createState() => _SlotKontenOtomatisState();
}

class _SlotKontenOtomatisState extends State<SlotKontenOtomatis> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.isActive) _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 8), () {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: Container(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand, 
          children: [
            // Konten Generator (Background)
            Transform.scale(
              scale: 1.04, // Zoom sedikit agar benar-benar full layar
              child: LiveContentGenerator(
                contentType: widget.type,
                isActive: widget.isActive,
              ),
            ),
            
            // Overlay Gradient
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.5),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.8),
                  ],
                ),
              ),
            ),

            // TOP BAR (Ditambahkan agar tidak tertutup)
            Positioned(
              top: 0, left: 0, right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // Image.asset('assets/image/logoiapim.png', width: 80),
                      Row(
                        children: [
                          if (widget.isAdmin) 
                            IconButton(
                              icon: const Icon(Icons.admin_panel_settings, color: Colors.blueAccent), 
                              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const DashboardAdmin())),
                            ),
                          IconButton(
                            icon: Icon(widget.isMuted ? Icons.volume_off : Icons.volume_up, color: Colors.white), 
                            onPressed: widget.onMuteToggle,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Label & Progress Bar
            Positioned(
              bottom: 20, left: 20, right: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.label,
                    style: GoogleFonts.poppins(
                      fontSize: 12, fontWeight: FontWeight.w900,
                      color: Colors.white.withValues(alpha: 0.9), height: 0.9,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TweenAnimationBuilder<double>(
                    duration: const Duration(seconds: 8),
                    tween: Tween(begin: 0.0, end: 1.0),
                    builder: (context, value, _) => LinearProgressIndicator(
                      value: value,
                      backgroundColor: Colors.white10,
                      color: Colors.redAccent.withValues(alpha: 0.8),
                      minHeight: 3,
                    ),
                  ),
                ],
              ),
            ),

            // Klik untuk navigasi halaman
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(onTap: () => widget.onNavigate?.call(widget.navTo)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- SUB-WIDGET: VIDEO REEL ITEM ---
class VideoReelItem extends StatefulWidget {
  final String id;
  final User? user;
  final bool isAdmin; 
  final String url;
  final String judul;
  final String deskripsi;
  final int initialLikes;
  final bool isMuted;
  final bool isActive;
  final VoidCallback onFinished;
  final VoidCallback onMuteToggle;

  const VideoReelItem({
    super.key, required this.id, this.user, this.isAdmin = false,
    required this.url, required this.judul, required this.deskripsi,
    required this.initialLikes, required this.isMuted, required this.isActive,
    required this.onFinished, required this.onMuteToggle,
  });

  @override
  State<VideoReelItem> createState() => _VideoReelItemState();
}

class _VideoReelItemState extends State<VideoReelItem> {
  VideoPlayerController? _controller;
  final _supabase = Supabase.instance.client;
  bool _isInitialized = false;
  bool _isExpanded = false;
  bool _showHeart = false;
  late int _currentLikes;
  StreamSubscription? _likeSubscription;

  @override
  void initState() {
    super.initState();
    _currentLikes = widget.initialLikes;
    _initializeController();
    _setupRealtimeLikes();
  }

  void _initializeController() {
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..initialize().then((_) {
        if (!mounted) return;
        setState(() => _isInitialized = true);
        _controller?.setVolume(widget.isMuted ? 0 : 1);
        if (widget.isActive) _controller?.play();
        _controller?.addListener(() {
          if (_controller!.value.position >= _controller!.value.duration) widget.onFinished();
        });
      });
  }

  void _setupRealtimeLikes() {
    _likeSubscription = _supabase.from('jurnalistik_reels').stream(primaryKey: ['id']).eq('id', widget.id).listen((data) {
      if (data.isNotEmpty && mounted) setState(() => _currentLikes = data.first['likes_count'] ?? 0);
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    _likeSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_isInitialized && _controller != null)
          GestureDetector(
            onDoubleTap: () async {
              setState(() => _showHeart = true);
              Timer(const Duration(milliseconds: 1200), () => setState(() => _showHeart = false));
              await _supabase.rpc('increment_likes', params: {'row_id': widget.id});
            },
            onTap: () => _isExpanded ? setState(() => _isExpanded = false) : (_controller!.value.isPlaying ? _controller!.pause() : _controller!.play()),
            child: SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover, 
                child: SizedBox(
                  width: _controller!.value.size.width,
                  height: _controller!.value.size.height,
                  child: VideoPlayer(_controller!),
                ),
              ),
            ),
          )
        else
          const Center(child: CircularProgressIndicator(color: Colors.white24)),
        
        if (_showHeart) Center(child: Icon(Icons.favorite, color: Colors.greenAccent.withValues(alpha: 0.8), size: 100)),

        Positioned(
          top: 0, left: 0, right: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  // Image.asset('assets/image/logoiapim.png', width: 80),
                  Row(
                    children: [
                      if (widget.isAdmin) 
                        IconButton(icon: const Icon(Icons.admin_panel_settings, color: Colors.blueAccent), 
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const DashboardAdmin()))),
                      IconButton(icon: Icon(widget.isMuted ? Icons.volume_off : Icons.volume_up, color: Colors.white), onPressed: widget.onMuteToggle),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),

        Positioned(
          bottom: 40, left: 20, right: 80,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.judul, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              Text("$_currentLikes Suka", style: GoogleFonts.poppins(color: Colors.white70, fontSize: 11)),
              const SizedBox(height: 5),
              Text(widget.deskripsi, maxLines: 2, style: GoogleFonts.poppins(color: Colors.white, fontSize: 13, height: 1.2)),
            ],
          ),
        ),
        
        Positioned(
          bottom: 0, left: 0, right: 0,
          child: VideoProgressIndicator(
            _controller!, 
            allowScrubbing: true, 
            colors: const VideoProgressColors(playedColor: Colors.greenAccent, backgroundColor: Colors.white12)
          ),
        ),
      ],
    );
  }
}