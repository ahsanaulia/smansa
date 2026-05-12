import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:math' as math;
import 'dart:async';

import '../profile_page.dart';
import '../login_page.dart';
import '../admin/dashboard_admin.dart';
import '../widgets/live_content_generator.dart';
import 'community_list_page.dart';
import '../ikasmansa_hub_page.dart';

// --- BackgroundPatternPainter (TETAP SAMA) ---
class BackgroundPatternPainter extends CustomPainter {
  final double animationValue;
  BackgroundPatternPainter({required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    final paintBase = Paint()
      ..color = const Color.fromARGB(255, 250, 252, 247)
      ..style = PaintingStyle.fill;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paintBase);
    final dotPaint = Paint()..style = PaintingStyle.fill;

    void drawWaveDots(
      double yOffset,
      double amplitude,
      double frequency,
      double baseDotSize,
      Color color,
    ) {
      for (double x = 0; x < size.width; x += 22) {
        double waveY =
            (math.sin((x / size.width * frequency) + yOffset + animationValue) *
                amplitude) +
            (math.sin(
                  (x / size.width * frequency * 2.5) +
                      yOffset +
                      (animationValue * 0.5),
                ) *
                (amplitude * 0.3)) +
            (size.height * 0.6);
        for (int i = -3; i <= 3; i++) {
          double opacityFactor = (1.0 - (i.abs() / 4.0)).clamp(0.0, 1.0) * 0.70;
          dotPaint.color = color.withOpacity(opacityFactor);
          double currentY = waveY + (i * 15);
          if (currentY > 0 && currentY < size.height) {
            double sizeFactor =
                math
                    .cos(
                      (x / size.width * math.pi) + (i * 0.2) + animationValue,
                    )
                    .abs() *
                baseDotSize;
            canvas.drawCircle(Offset(x, currentY), sizeFactor, dotPaint);
          }
        }
      }
    }

    drawWaveDots(1.5, 60.0, 4.0, 5.0, const Color.fromARGB(230, 197, 219, 161));
    drawWaveDots(3.5, 80.0, 2.5, 7.0, const Color.fromARGB(210, 237, 240, 101));
    drawWaveDots(5.5, 40.0, 3.0, 3.5, const Color.fromARGB(213, 221, 236, 6));

    final linePaint = Paint()
      ..color = Colors.redAccent.withOpacity(0.08)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(size.width * 0.05, 0),
      Offset(size.width * 0.05, size.height),
      linePaint,
    );
  }

  @override
  bool shouldRepaint(BackgroundPatternPainter oldDelegate) =>
      oldDelegate.animationValue != animationValue;
}

class LandingPageWeb extends StatefulWidget {
  final User? user;
  final Function(int) onNavigate;

  const LandingPageWeb({super.key, this.user, required this.onNavigate});

  @override
  State<LandingPageWeb> createState() => _LandingPageWebState();
}

class _LandingPageWebState extends State<LandingPageWeb>
    with SingleTickerProviderStateMixin {
  final _supabase = Supabase.instance.client;
  final PageController _pageController = PageController(viewportFraction: 0.22);
  int _currentPage = 0;
  List<Map<String, dynamic>> _reels = [];
  List<Map<String, dynamic>> _headerSponsors = [];
  List<Map<String, dynamic>> _footerSponsors = [];
  List<Map<String, dynamic>> _appInfo = [];
  bool _isLoading = true;
  bool _isMuted = true;
  bool _isAdmin = false;
  // bool _isCheckingProfile = false;
  late AnimationController _bgController;
  Timer? _autoSlideTimer;

  final int _totalSlots = 4;

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..repeat();
    _initializeData();
    _checkAdminStatus();
    _startTimer();
  }

  @override
  void dispose() {
    _bgController.dispose();
    _pageController.dispose();
    _autoSlideTimer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _autoSlideTimer?.cancel();
    _autoSlideTimer = Timer.periodic(
      const Duration(seconds: 8),
      (timer) => _moveToNext(),
    );
  }

  void _moveToNext() {
    if (!mounted) return;
    int next = (_currentPage + 1) % _totalSlots;
    _pageController.animateToPage(
      next,
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutQuart,
    );
  }

  Future<void> _checkAdminStatus() async {
    final user = widget.user ?? _supabase.auth.currentUser;
    if (user == null) return;
    try {
      final res = await _supabase
          .from('alumni')
          .select('is_admin')
          .eq('user_id', user.id)
          .maybeSingle();
      if (mounted)
        setState(() => _isAdmin = (res != null && res['is_admin'] == true));
    } catch (e) {
      debugPrint("Admin check error: $e");
    }
  }

  // --- FUNGSI BARU: VERIFIKASI AKSES PREMIUM ---
  // Future<void> _handleCommunityAccess() async {
  //   final user = _supabase.auth.currentUser;

  //   if (user == null) {
  //     _showAccessWarning(
  //       "Mohon login terlebih dahulu untuk mengakses fitur ini.",
  //     );
  //     return;
  //   }

  //   try {
  //     final res = await _supabase
  //         .from('alumni')
  //         .select('alumni_state, privilege')
  //         .eq('user_id', user.id)
  //         .maybeSingle();

  //     if (res != null) {
  //       final String state = (res['alumni_state'] ?? "")
  //           .toString()
  //           .toLowerCase();
  //       final bool hasPrivilege =
  //           res['privilege'] == true || res['privilege'].toString() == 'true';

  //       if (state == 'yes' && hasPrivilege) {
  //         if (mounted)
  //           Navigator.push(
  //             context,
  //             MaterialPageRoute(
  //               builder: (context) => const CommunityListPage(),
  //             ),
  //           );
  //       } else {
  //         _showAccessWarning("Ruang ini hanya untuk Member Premium Verified.");
  //       }
  //     } else {
  //       _showAccessWarning("Data alumni tidak ditemukan.");
  //     }
  //   } catch (e) {
  //     _showAccessWarning("Terjadi gangguan saat memverifikasi akses.");
  //   }
  // }
  // --- UPDATE FUNGSI VERIFIKASI AKSES ---
Future<void> _handleCommunityAccess() async {
  final user = _supabase.auth.currentUser;

  if (user == null) {
    _showAccessWarning("Mohon login terlebih dahulu untuk mengakses fitur ini.");
    return;
  }

  try {
    // Ambil data alumni_state untuk verifikasi
    final res = await _supabase
        .from('alumni')
        .select('alumni_state')
        .eq('user_id', user.id)
        .maybeSingle();

    if (res != null) {
      final String state = (res['alumni_state'] ?? "").toString().toLowerCase();

      // Syarat masuk HUB: Alumni State harus 'yes'
      if (state == 'yes') {
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => IkasmansaHubPage(user: user),
            ),
          );
        }
      } else {
        _showAccessWarning("Fitur ini hanya untuk Alumni yang sudah diverifikasi (State: Yes).");
      }
    } else {
      _showAccessWarning("Data alumni Anda belum terdaftar di database.");
    }
  } catch (e) {
    _showAccessWarning("Terjadi gangguan saat memverifikasi akses.");
  }
}

  

  void _showAccessWarning(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.orange.shade800,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.symmetric(horizontal: 100, vertical: 40),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _initializeData() async {
    await Future.wait([_fetchReels(), _fetchSponsors(), _fetchAppInfo()]);
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _fetchAppInfo() async {
    try {
      final data = await _supabase
          .from('app_info')
          .select()
          .eq('is_active', true);
      if (mounted)
        setState(() => _appInfo = List<Map<String, dynamic>>.from(data));
    } catch (e) {
      debugPrint("Error fetch info: $e");
    }
  }

  Future<void> _fetchReels() async {
    try {
      final data = await _supabase
          .from('jurnalistik_reels')
          .select()
          .order('created_at', ascending: false);
      if (mounted) _reels = List<Map<String, dynamic>>.from(data);
    } catch (e) {
      debugPrint("Error reels: $e");
    }
  }

  Future<void> _fetchSponsors() async {
    try {
      final data = await _supabase.from('app_sponsors').select();
      if (data != null && mounted) {
        final all = List<Map<String, dynamic>>.from(data);
        setState(() {
          _headerSponsors = all
              .where(
                (s) =>
                    s['position']?.toString().toLowerCase().trim() ==
                        'header' &&
                    s['is_active'] == true,
              )
              .toList();
          _footerSponsors = all
              .where(
                (s) =>
                    s['position']?.toString().toLowerCase().trim() ==
                        'footer' &&
                    s['is_active'] == true,
              )
              .toList();
        });
      }
    } catch (e) {
      debugPrint("Error sponsors: $e");
    }
  }

  Future<void> _launchURL(String? url) async {
    if (url == null || url.isEmpty) return;
    if (!await launchUrl(Uri.parse(url))) debugPrint("Could not launch $url");
  }

  Future<void> _handleInfoTap(String title, String content) async {
    String url = '';
    String cleanTitle = title.toUpperCase();
    if (cleanTitle.contains('WA')) {
      String phone = content.replaceAll(RegExp(r'[^0-9]'), '');
      if (phone.startsWith('0')) phone = '62${phone.substring(1)}';
      url = "https://wa.me/$phone";
    } else if (cleanTitle.contains('EMAIL')) {
      url = "mailto:$content";
    }
    if (url.isNotEmpty) {
      final Uri uri = Uri.parse(url);
      if (await canLaunchUrl(uri))
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading)
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: Colors.black12)),
      );

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F7),
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _bgController,
              builder: (context, child) => CustomPaint(
                painter: BackgroundPatternPainter(
                  animationValue: _bgController.value * 2 * math.pi,
                ),
              ),
            ),
          ),
          if (_headerSponsors.isNotEmpty) _buildFloatingBillboardOverlay(),
          Column(
            children: [
              _buildHeaderLayoutOnly(),
              Expanded(
                child: Center(
                  child: SizedBox(
                    height: 550,
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (i) {
                        setState(() => _currentPage = i);
                        _startTimer();
                      },
                      itemCount: _totalSlots,
                      itemBuilder: (context, index) {
                        bool isActive = _currentPage == index;
                        if (index == 0) {
                          return AnimatedWebVideoCard(
                            key: const ValueKey('v_slot_0'),
                            data: _reels.isNotEmpty
                                ? _reels[0]
                                : {
                                    'judul': 'SMANSA REELS',
                                    'thumbnail': '',
                                    'video_url': '',
                                  },
                            isActive: isActive,
                            onVideoEnd: _moveToNext,
                            isMuted: _isMuted,
                            onToggleMute: () =>
                                setState(() => _isMuted = !_isMuted),
                          );
                        } else {
                          String type = (index == 1)
                              ? 'news'
                              : (index == 2 ? 'karya' : 'alumni');
                          int navTo = (index == 1) ? 1 : (index == 2 ? 2 : 4);
                          return GestureDetector(
                            onTap: () {
                              if (!isActive) {
                                _pageController.animateToPage(
                                  index,
                                  duration: const Duration(milliseconds: 800),
                                  curve: Curves.easeOutQuart,
                                );
                              } else {
                                widget.onNavigate(navTo);
                              }
                            },
                            child: LiveContentGenerator(
                              contentType: type,
                              isActive: isActive,
                            ),
                          );
                        }
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 100),
            ],
          ),
          if (_currentPage > 0)
            Positioned(
              left: 40,
              top: 0,
              bottom: 0,
              child: Center(
                child: _buildNavBtn(
                  Icons.arrow_back_ios_new,
                  () => _pageController.previousPage(
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutQuart,
                  ),
                ),
              ),
            ),
          if (_currentPage < _totalSlots - 1)
            Positioned(
              right: 40,
              top: 0,
              bottom: 0,
              child: Center(
                child: _buildNavBtn(
                  Icons.arrow_forward_ios,
                  () => _pageController.nextPage(
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutQuart,
                  ),
                ),
              ),
            ),
          Positioned(
            bottom: 15,
            left: 0,
            right: 0,
            child: _buildFooterSponsors(),
          ),
          Positioned(left: 80, bottom: 60, child: _buildSideText()),
          Positioned(right: 80, bottom: 60, child: _buildWebNavigation()),
        ],
      ),
    );
  }

  Widget _buildHeaderLayoutOnly() {
    final bool isLoggedIn = widget.user != null;
    final String userLabel = isLoggedIn
        ? (widget.user!.userMetadata?['nama_panggilan']
                  ?.toString()
                  .toUpperCase() ??
              "MY PROFILE")
        : "LOGIN";
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 80, vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Image.asset('assets/image/logoiapim.png', height: 170),
          Row(
            children: [
              _buildLoginButton(userLabel, isLoggedIn),
              const SizedBox(width: 25),
              _buildWebMenu(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLoginButton(String label, bool loggedIn) {
    return InkWell(
      onTap: () async {
        if (loggedIn) {
          final currentUser = _supabase.auth.currentUser;
          if (currentUser != null) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ProfilePage(
                  user: currentUser,
                  onLogoutSuccess: () async {
                    await _supabase.auth.signOut();
                    if (mounted) setState(() => _isAdmin = false);
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
              ),
            );
          }
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (c) => const LoginPage()),
          );

        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          border: loggedIn ? Border.all(color: Colors.black12) : null,
          borderRadius: BorderRadius.circular(30),
          color: loggedIn ? Colors.white.withOpacity(0.5) : Colors.transparent,
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            fontSize: 12,
            color: loggedIn ? Colors.redAccent : Colors.black,
          ),
        ),
      ),
    );
  }

  Widget _buildWebMenu() {
    return PopupMenuButton<dynamic>(
      key: ValueKey('menu_iapim_${_isAdmin}_${widget.user?.id}'),
      icon: const Icon(Icons.menu, color: Colors.black, size: 28),
      onSelected: (value) async {
        if (value == 'community_hub') {
          _handleCommunityAccess(); // GUNAKAN VERIFIKASI AKSES DISINI
        } else if (value == 'admin') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (c) => const DashboardAdmin()),
          );
        } else if (value == 'logout') {
          await _supabase.auth.signOut();
          if (mounted) setState(() => _isAdmin = false);
        } else if (value is int) {
          if (value == 8) {
            _showRedaksiDialog();
          } else {
            widget.onNavigate(value);
          }
        }
      },
      itemBuilder: (context) {
        List<PopupMenuEntry<dynamic>> items = [
          _buildPopupItemDynamic("PORTAL BERITA", Icons.newspaper, 1),
          _buildPopupItemDynamic(
            "KOLOM DAN KARYA ALUMNI",
            Icons.auto_stories_outlined,
            2,
          ),
          _buildPopupItemDynamic("PROFILE ORGANISASI IKA SMANSA", Icons.hub, 3),
          _buildPopupItemDynamic(
            "DATABASE & PROFIL ALUMNI",
            Icons.contact_page,
            4,
          ),
          _buildPopupItemDynamic(
            "IKA SMANSA COMMUNITY",
            Icons.groups_3_outlined,
            'community_hub',
            color: const Color.fromARGB(255, 10, 99, 71),
          ),
          _buildPopupItemDynamic("IKA SMANSA BIG DATA", Icons.auto_awesome, 6),
          _buildPopupItemDynamic("NOTIFIKASI", Icons.notifications_none, 7),
          const PopupMenuDivider(),
          _buildPopupItemDynamic("KIRIM KARYA DAN SARAN", Icons.message, 5),
          _buildPopupItemDynamic("TENTANG REDAKSI", Icons.info_outline, 8),
        ];

        if (_isAdmin) {
          items.add(const PopupMenuDivider());
          items.add(
            _buildPopupItemDynamic(
              "DASHBOARD ADMIN",
              Icons.admin_panel_settings,
              'admin',
              color: Colors.blueAccent,
            ),
          );
        }

        if (widget.user != null) {
          items.add(const PopupMenuDivider());
          items.add(
            _buildPopupItemDynamic(
              "LOGOUT",
              Icons.logout,
              'logout',
              color: Colors.redAccent,
            ),
          );
        }

        return items;
      },
    );
  }

  PopupMenuItem<dynamic> _buildPopupItemDynamic(
    String title,
    IconData icon,
    dynamic value, {
    Color? color,
  }) {
    return PopupMenuItem<dynamic>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 18, color: color ?? Colors.black54),
          const SizedBox(width: 12),
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: color != null ? FontWeight.bold : FontWeight.w600,
              color: color ?? Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingBillboardOverlay() {
    return Positioned(
      top: 20,
      left: 0,
      right: 0,
      height: 160,
      child: Center(
        child: GestureDetector(
          onTap: () => _launchURL(_headerSponsors.first['link_url']),
          child: SizedBox(
            width: MediaQuery.of(context).size.width * 0.4,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                Image.network(
                  _headerSponsors.first['logo_url'],
                  height: 140,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const SizedBox(),
                ),
                Positioned(
                  top: -15,
                  child: Text(
                    "OFFICIAL PARTNER",
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      letterSpacing: 4,
                      fontWeight: FontWeight.w900,
                      color: Colors.black.withOpacity(0.15),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavBtn(IconData icon, VoidCallback onPressed) => Container(
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.5),
      shape: BoxShape.circle,
    ),
    child: IconButton(
      icon: Icon(icon, color: Colors.black45, size: 18),
      onPressed: onPressed,
    ),
  );

  Widget _buildFooterSponsors() {
    if (_footerSponsors.isEmpty) return const SizedBox();
    return Column(
      children: [
        Text(
          "POWERED BY PARTNERS",
          style: GoogleFonts.poppins(
            fontSize: 8,
            letterSpacing: 3,
            color: Colors.black26,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: _footerSponsors
              .map(
                (s) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GestureDetector(
                    onTap: () => _launchURL(s['link_url']),
                    child: Image.network(
                      s['logo_url'],
                      height: 60,
                      errorBuilder: (c, e, s) => const SizedBox(),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _buildSideText() {
    String activeTitle = "EXPLORE SMANSA";
    if (_currentPage == 0)
      activeTitle = _reels.isNotEmpty
          ? (_reels[0]['judul'] ?? "SMANSA REELS")
          : "SMANSA REELS";
    if (_currentPage == 1) activeTitle = "WARTA TERKINI";
    if (_currentPage == 2) activeTitle = "KARYA & INSPIRASI";
    if (_currentPage == 3) activeTitle = "SAYA, KAMU, KITA DAN ALMAMATER SMANSA ";
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: SizedBox(
        key: ValueKey(activeTitle),
        width: 500,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              activeTitle.toUpperCase(),
              style: GoogleFonts.poppins(
                fontSize: 42,
                fontWeight: FontWeight.w900,
                height: 0.9,
                letterSpacing: -1,
                color: Colors.black.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 5),
            Container(
              width: 40,
              height: 4,
              color: Colors.redAccent.withOpacity(0.6),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWebNavigation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "${_currentPage + 1} / $_totalSlots",
          style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Container(
          width: 150,
          height: 2,
          color: Colors.black12,
          child: Align(
            alignment: Alignment.centerLeft,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 150 * ((_currentPage + 1) / _totalSlots),
              color: Colors.redAccent,
            ),
          ),
        ),
      ],
    );
  }

  void _showRedaksiDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.redAccent),
            const SizedBox(width: 10),
            Text(
              "REDAKSI IKA SMANSA",
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 400,
          child: _appInfo.isEmpty
              ? const Text("Memuat informasi...")
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: _appInfo.map((info) {
                    final String title = info['title'] ?? "";
                    final String content = info['content'] ?? "";
                    bool isClickable =
                        title.toUpperCase().contains('WA') ||
                        title.toUpperCase().contains('EMAIL');
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      onTap: isClickable
                          ? () => _handleInfoTap(title, content)
                          : null,
                      title: Text(
                        title,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.black54,
                        ),
                      ),
                      subtitle: Text(
                        content,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: isClickable
                              ? Colors.blueAccent
                              : Colors.black87,
                        ),
                      ),
                    );
                  }).toList(),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "MENGERTI",
              style: GoogleFonts.poppins(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- AnimatedWebVideoCard (TETAP SAMA) ---
class AnimatedWebVideoCard extends StatefulWidget {
  final Map<String, dynamic> data;
  final bool isActive;
  final VoidCallback? onVideoEnd;
  final bool isMuted;
  final VoidCallback onToggleMute;

  const AnimatedWebVideoCard({
    super.key,
    required this.data,
    required this.isActive,
    this.onVideoEnd,
    required this.isMuted,
    required this.onToggleMute,
  });

  @override
  State<AnimatedWebVideoCard> createState() => _AnimatedWebVideoCardState();
}

class _AnimatedWebVideoCardState extends State<AnimatedWebVideoCard> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    if (widget.isActive) _initVideo();
  }

  @override
  void didUpdateWidget(AnimatedWebVideoCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _initVideo();
    } else if (!widget.isActive && oldWidget.isActive) {
      _controller?.pause();
    }
  }

  void _initVideo() {
    if (_controller != null) {
      _controller!.play();
      return;
    }

    final String? videoUrl = widget.data['video_url'];
    if (videoUrl == null || videoUrl.isEmpty) return;

    _controller = VideoPlayerController.networkUrl(Uri.parse(videoUrl))
      ..initialize()
          .then((_) {
            if (mounted) {
              setState(() => _isInitialized = true);
              _controller?.setVolume(widget.isMuted ? 0 : 1.0);
              _controller?.play();
              _controller?.setLooping(true);
            }
          })
          .catchError((e) => debugPrint("Video Init Error: $e"));
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: widget.isActive ? 1.0 : 0.85,
      duration: const Duration(milliseconds: 600),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _buildContent(),
            if (widget.isActive)
              Positioned(
                right: 20,
                bottom: 20,
                child: IconButton(
                  icon: Icon(
                    widget.isMuted ? Icons.volume_off : Icons.volume_up,
                    color: Colors.white,
                  ),
                  onPressed: widget.onToggleMute,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isInitialized && _controller != null) {
      return FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: _controller!.value.size.width,
          height: _controller!.value.size.height,
          child: VideoPlayer(_controller!),
        ),
      );
    }

    final String? thumbnail = widget.data['thumbnail'];
    if (thumbnail != null && thumbnail.isNotEmpty) {
      return Image.network(
        thumbnail,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(color: Colors.black),
      );
    }

    return Container(color: Colors.black);
  }
}
