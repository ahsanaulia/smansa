import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:stylish_bottom_bar/stylish_bottom_bar.dart';
import 'package:google_fonts/google_fonts.dart';

// Import Mobile Pages
import 'halaman_reels.dart';
import 'news_page.dart';
import 'halaman_saran.dart';
import 'halaman_iapim.dart';
import 'halaman_kolom_alumni.dart';
import 'halaman_profil_alumni.dart';
import 'login_page.dart';
import 'update_password_page.dart';
import 'complete_profile_page.dart'; 

// Import Web Components
import 'web_components/landing_page_web.dart';
import 'web_components/news_web.dart';
import 'web_components/halaman_kolom_alumni_web.dart';
import 'web_components/halaman_iapim_web.dart';
import 'web_components/halaman_profil_alumni_web.dart';
import 'web_components/halaman_saran_web.dart';
import 'admin/dashboard_admin.dart';
import 'web_components/community_list_page.dart';
import 'web_components/iapim_big_data.dart';
import 'ikasmansa_hub_page.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  bool _isMenuAtTop = true;
  String? _adUrl;
  final _supabase = Supabase.instance.client;

  static const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
  static const Color brushedGold = Color(0xFFD4AF37);
  static const Color ivoryWhite = Color(0xFFF9F9F7);

  @override
  void initState() {
    super.initState();
    _fetchIklan();
    _setupAuthListener();

    _supabase.auth.onAuthStateChange.listen((data) async {
      if (data.event == AuthChangeEvent.signedIn && mounted) {
        final user = data.session?.user;
        if (user == null || user.email == null) return;

        final email = user.email!.trim();

        final res = await _supabase
            .from('alumni')
            .select('id')
            .eq('email', email)
            .maybeSingle();

        if (res == null || res.isEmpty) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => CompleteProfilePage(
                email: email,
                userId: user.id,
              ),
            ),
          );
        } else {
          setState(() {});
        }
      }
    });
  }

  void _setupAuthListener() {
    _supabase.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.passwordRecovery && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const UpdatePasswordPage()),
        );
      }
    });
  }

  Future<void> _fetchIklan() async {
    try {
      final res = await _supabase
          .from('live_video')
          .select('iklan_url')
          .limit(1)
          .single();
      if (mounted) setState(() => _adUrl = res['iklan_url']);
    } catch (_) {}
  }

  Future<void> _checkCommunityAccess(BuildContext context) async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      _showSecuritySnackBar("Silahkan LOGIN terlebih dahulu untuk akses Community Hub.");
      if (!context.mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (c) => const LoginPage()));
      return;
    }

    try {
      final res = await _supabase
          .from('alumni')
          .select('alumni_state, privilege')
          .eq('user_id', user.id)
          .maybeSingle();

      if (res == null) {
        _showSecuritySnackBar("Data Anda tidak ditemukan di database Alumni.");
        return;
      }

      final String state = (res['alumni_state'] ?? "").toString().toLowerCase();
      final bool hasPrivilege = res['privilege'] == true || res['privilege'].toString() == 'true';

      if (state == 'yes' && hasPrivilege) {
        if (mounted) {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const CommunityListPage()));
        }
      } else {
        _showSecuritySnackBar("Akses Ditolak: Khusus Alumni terverifikasi.");
      }
    } catch (e) {
      _showSecuritySnackBar("Terjadi kesalahan sistem saat verifikasi akses.");
    }
  }

  void _showSecuritySnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.poppins(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w500)),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(15),
      ),
    );
  }

  Widget _buildLogoAdmin() {
    return GestureDetector(
      onTap: () async {
        final user = _supabase.auth.currentUser;
        if (user == null) return;
        final res = await _supabase.from('alumni').select('is_admin').eq('user_id', user.id).maybeSingle();
        if (res != null && (res['is_admin'] == true || res['is_admin'].toString() == 'true')) {
          if (mounted) Navigator.push(context, MaterialPageRoute(builder: (c) => const DashboardAdmin()));
        }
      },
      child: Image.asset('assets/image/logoiapim.png', height: 45),
    );
  }

  Widget _buildIklanBox() {
    return Container(
      height: 45,
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300, width: 0.5),
      ),
      child: _adUrl != null
          ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(_adUrl!, fit: BoxFit.cover))
          : const Center(child: Text("SPACE IKLAN", style: TextStyle(fontSize: 9))),
    );
  }

  PopupMenuItem<int> _buildPopupItem(int value, IconData icon, String text, {Color? color}) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 20, color: color ?? midnightEmerald),
          const SizedBox(width: 12),
          Text(text, style: GoogleFonts.poppins(fontSize: 13, color: color ?? Colors.black87)),
        ],
      ),
    );
  }

  Widget _buildStylishBar(User? currentUser) {
    return StylishBottomBar(
      option: DotBarOptions(
        dotStyle: DotStyle.tile,
        gradient: const LinearGradient(colors: [brushedGold, Color(0xFFF7E79B)]),
      ),
      backgroundColor: midnightEmerald,
      currentIndex: _selectedIndex > 4 ? 0 : _selectedIndex,
      onTap: (index) {
        if (index != 5) _handleNavigation(index);
      },
      items: [
        _bottomItem(Icons.home_outlined, 'HOME'),
        _bottomItem(Icons.newspaper, 'BERITA'),
        _bottomItem(Icons.auto_stories_outlined, 'KOLOM'),
        _bottomItem(Icons.diversity_2, 'PROFIL'),
        _bottomItem(Icons.school_outlined, 'ALUMNI'),
        BottomBarItem(
          icon: PopupMenuButton<int>(
            offset: _isMenuAtTop ? const Offset(0, 50) : const Offset(0, -280),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            icon: const Icon(Icons.menu, color: brushedGold, size: 26),
            itemBuilder: (context) => [
              _buildPopupItem(0, Icons.edit_note, 'Kirim Karya'),
              _buildPopupItem(9, Icons.hub_outlined, 'IKASMANSA COMMUNITY HUB'),
              _buildPopupItem(1, Icons.analytics_outlined, 'SMANSA BIG DATA'),
              _buildPopupItem(2, Icons.notifications_none, 'Notifikasi'),
              
              // FILTER OTOMATIS: Hanya render menu Dashboard jika user adalah Admin
              if (currentUser != null)
                PopupMenuItem(
                  enabled: false,
                  padding: EdgeInsets.zero,
                  child: FutureBuilder<PostgrestMap?>(
                    future: _supabase.from('alumni').select('is_admin').eq('user_id', currentUser.id).maybeSingle(),
                    builder: (context, snapshot) {
                      if (snapshot.hasData && snapshot.data != null) {
                        final isAdmin = snapshot.data!['is_admin'] == true || snapshot.data!['is_admin'].toString() == 'true';
                        if (isAdmin) {
                          return _buildPopupItem(8, Icons.admin_panel_settings, 'Dashboard Admin', color: Colors.orange.shade900);
                        }
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),

              const PopupMenuDivider(),
              _buildPopupItem(
                3,
                currentUser != null ? Icons.logout : Icons.login,
                currentUser != null ? 'Logout' : 'Login / Masuk',
                color: currentUser != null ? Colors.redAccent : midnightEmerald,
              ),
            ],
            onSelected: (val) async {
              if (val == 0) _handleNavigation(5);
              if (val == 9) _handleNavigation(8); // Arahkan ke index 8 di IndexedStack
              if (val == 1) _handleNavigation(6);
              if (val == 2) _handleNavigation(7);
              if (val == 8) {
                Navigator.push(context, MaterialPageRoute(builder: (c) => const DashboardAdmin()));
              }
              if (val == 3) {
                if (currentUser != null) {
                  await _handleLogout();
                } else {
                  final bool? loginSuccess = await Navigator.push<bool>(
                    context, MaterialPageRoute(builder: (c) => const LoginPage())
                  );
                  if (loginSuccess == true && mounted) setState(() {});
                }
              }
            },
          ),
          title: Text('INTERAKSI', style: GoogleFonts.poppins(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.white)),
          selectedColor: brushedGold,
          unSelectedColor: Colors.white,
        ),
      ],
    );
  }

  BottomBarItem _bottomItem(IconData icon, String label) {
    return BottomBarItem(
      icon: Icon(icon),
      title: Text(label, style: GoogleFonts.poppins(fontSize: 8, fontWeight: FontWeight.w500)),
      selectedColor: brushedGold,
      unSelectedColor: Colors.white60,
    );
  }

  void _handleNavigation(int index) {
    if (index == 99) {
      _checkCommunityAccess(context);
    } else {
      setState(() => _selectedIndex = index);
    }
  }

Future<void> _handleLogout() async {
  await _supabase.auth.signOut();
  if (mounted) {
    // Reset index ke Home
    setState(() => _selectedIndex = 0);
    
    // Paksa Navigator kembali ke root untuk membersihkan history yang error
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const MainScreen()),
      (route) => false,
    );
  }
}
  Widget _buildMobileLayout(User? currentUser) {
    final List<Widget> pages = [
      HalamanReels(active: _selectedIndex == 0, user: currentUser, onLogoutSuccess: _handleLogout, onNavigate: _handleNavigation),
      NewsPage(user: currentUser, onLogoutSuccess: _handleLogout, onBack: () => _handleNavigation(0), isActive: _selectedIndex == 1),
      HalamanKolomAlumni(user: currentUser, isActive: _selectedIndex == 2),
      HalamanIapim(user: currentUser, onLogoutSuccess: _handleLogout),
      const HalamanProfilAlumni(),
      HalamanSaran(user: currentUser),
      IapimBigData(user: currentUser, onBack: () => _handleNavigation(0)),
      const Center(child: Text("Halaman Notifikasi")),
      IkasmansaHubPage(
    // Pastikan currentUser diambil dari stream auth Supabase yang aktif di MainScreen
    user: Supabase.instance.client.auth.currentUser, 
    onBack: () {
      setState(() {
        _selectedIndex = 0; // Balik ke Home kalau tombol back di Hub ditekan
      });
    },
  ),
    ];

    bool isReelsActive = _selectedIndex == 0;

    return Scaffold(
      backgroundColor: isReelsActive ? const Color.fromARGB(255, 18, 46, 37) : midnightEmerald,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(_isMenuAtTop ? 125 : 75),
        child: AppBar(
          backgroundColor: _isMenuAtTop ? ivoryWhite : (isReelsActive ? const Color.fromARGB(255, 6, 66, 24) : Colors.white),
          elevation: 0,
          automaticallyImplyLeading: false,
          flexibleSpace: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                  child: Row(
                    children: [
                      _buildLogoAdmin(),
                      const SizedBox(width: 12),
                      Expanded(child: _buildIklanBox()),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => setState(() => _isMenuAtTop = !_isMenuAtTop),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _isMenuAtTop ? brushedGold : midnightEmerald.withValues(alpha:0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(_isMenuAtTop ? Icons.arrow_downward : Icons.arrow_upward, size: 18, color: _isMenuAtTop ? const Color.fromARGB(255, 20, 49, 1) : midnightEmerald),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_isMenuAtTop) Container(height: 55, color: midnightEmerald, child: _buildStylishBar(currentUser)),
              ],
            ),
          ),
        ),
      ),
      body: IndexedStack(index: _selectedIndex < pages.length ? _selectedIndex : 0, children: pages),
      bottomNavigationBar: !_isMenuAtTop ? _buildStylishBar(currentUser) : null,
    );
  }

  Widget _buildWebLayout(User? currentUser) {
    switch (_selectedIndex) {
      case 1: return NewsWeb(user: currentUser, onBack: () => _handleNavigation(0));
      case 2: return HalamanKolomAlumniWeb(user: currentUser, onBack: () => _handleNavigation(0), onNavigate: _handleNavigation);
      case 3: return HalamanIapimWeb(user: currentUser, onBack: () => _handleNavigation(0), onLogoutSuccess: _handleLogout);
      case 4: return HalamanProfilAlumniWeb(onBack: () => _handleNavigation(0), user: currentUser);
      case 5: return HalamanSaranWeb(user: currentUser, onBack: () => _handleNavigation(0));
      case 6: return IapimBigData(user: currentUser, onBack: () => _handleNavigation(0));
      case 7: return const Scaffold(body: Center(child: Text("Halaman Notifikasi Web (Coming Soon)")));
      default: return LandingPageWeb(user: currentUser, onNavigate: _handleNavigation);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: _supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final User? currentUser = snapshot.data?.session?.user ?? _supabase.auth.currentUser;
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth > 900) {
              return Scaffold(backgroundColor: ivoryWhite, body: _buildWebLayout(currentUser));
            }
            return _buildMobileLayout(currentUser);
          },
        );
      },
    );
  }
}