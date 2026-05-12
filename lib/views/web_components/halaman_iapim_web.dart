import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import '../dashboard_page.dart';

class HalamanIapimWeb extends StatefulWidget {
  final User? user;
  final VoidCallback onBack;
  final VoidCallback? onLogoutSuccess;

  const HalamanIapimWeb({
    super.key,
    this.user,
    required this.onBack,
    this.onLogoutSuccess,
  });

  @override
  State<HalamanIapimWeb> createState() => _HalamanIapimWebState();
}

class _HalamanIapimWebState extends State<HalamanIapimWeb> {
  final SupabaseClient _supabase = Supabase.instance.client;
  final ScrollController _scrollController = ScrollController();
  final Map<String, GlobalKey> _categoryKeys = <String, GlobalKey>{};
  
  String _activeCategory = "";
  bool _canAccessDashboard = false;
  bool _isLoading = true;
  bool _isScrollingManual = false; 
  List<Map<String, dynamic>> _iapimInfo = [];
  List<String> _categories = [];

  static const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
  static const Color brushedGold = Color(0xFFD4AF37);
  static const Color softIvory = Color(0xFFFDFDFB);

  @override
  void initState() {
    super.initState();
    _initialFetch();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  // OPTIMASI 1: Debouncing scroll detection
  void _onScroll() {
    if (_isScrollingManual || !mounted) return;

    String candidateActive = _activeCategory;
    for (String cat in _categories) {
      final context = _categoryKeys[cat]?.currentContext;
      if (context != null) {
        final box = context.findRenderObject() as RenderBox;
        final position = box.localToGlobal(Offset.zero).dy;
        // Memberikan toleransi offset 300px agar perpindahan menu lebih natural
        if (position < 300) {
          candidateActive = cat;
        }
      }
    }

    if (candidateActive != _activeCategory) {
      setState(() => _activeCategory = candidateActive);
    }
  }

  Future<void> _scrollToCategory(String category) async {
    final context = _categoryKeys[category]?.currentContext;
    if (context != null && !_isScrollingManual) {
      setState(() {
        _isScrollingManual = true;
        _activeCategory = category;
      });

      await Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 600),
        curve: Curves.fastOutSlowIn,
      );

      // Jeda agar UI thread stabil setelah animasi scroll berat
      await Future.delayed(const Duration(milliseconds: 200));
      if (mounted) setState(() => _isScrollingManual = false);
    }
  }

  Future<void> _initialFetch() async {
    try {
      await Future.wait([
        _fetchIapimInfo(),
        _checkFullAccessStatus(),
      ]);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchIapimInfo() async {
    try {
      final res = await _supabase
          .from('iapim_info')
          .select()
          .order('urutan', ascending: true);
      
      final fetchedData = List<Map<String, dynamic>>.from(res);
      
      if (mounted) {
        setState(() {
          _iapimInfo = fetchedData;
          _categories = fetchedData
              .map((item) => (item['kategori'] ?? 'Umum').toString())
              .toSet()
              .toList();

          _categoryKeys.clear();
          for (var cat in _categories) {
            _categoryKeys[cat] = GlobalKey(debugLabel: 'key_$cat');
          }
          if (_categories.isNotEmpty) _activeCategory = _categories.first;
        });
      }
    } catch (e) {
      debugPrint("Fetch Error: $e");
    }
  }

  Future<void> _checkFullAccessStatus() async {
    if (widget.user == null) return;
    try {
      final data = await _supabase.from('alumni').select('alumni_state, privilege').eq('user_id', widget.user!.id).maybeSingle();
      if (data != null && mounted) {
        setState(() => _canAccessDashboard = (data['alumni_state'] == 'yes' && data['privilege'] == true));
      }
    } catch (e) {
      debugPrint("Access Check Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: softIvory,
      body: Row(
        children: [
          _buildLeftSidebar(),
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator(color: midnightEmerald, strokeWidth: 2))
              : _buildMainContent(),
          ),
          _buildRightSidebar(),
        ],
      ),
    );
  }

  Widget _buildLeftSidebar() {
    return Container(
      width: 260,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Colors.grey.withOpacity(0.1))),
      ),
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: widget.onBack,
              icon: const Icon(Icons.arrow_back_ios_new, color: midnightEmerald, size: 18),
            ),
          ),
          const SizedBox(height: 10),
          Image.asset('assets/image/logoiapim.png', height: 140),
          const SizedBox(height: 30),
          Text("NAVIGASI", style: GoogleFonts.poppins(color: Colors.black26, fontWeight: FontWeight.bold, letterSpacing: 2, fontSize: 9)),
          const SizedBox(height: 15),
          Expanded(
            child: ListView.builder(
              itemCount: _categories.length,
              itemBuilder: (context, i) {
                final cat = _categories[i];
                return _sidebarItem(cat.toUpperCase(), _activeCategory == cat, () => _scrollToCategory(cat));
              },
            ),
          ),
          if (widget.user != null)
            ListTile(
              onTap: widget.onLogoutSuccess,
              leading: const Icon(Icons.logout, color: Colors.redAccent, size: 16),
              title: Text("LOGOUT", style: GoogleFonts.poppins(color: Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold)),
            ),
        ],
      ),
    );
  }

  Widget _sidebarItem(String label, bool isActive, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isActive ? midnightEmerald : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(label, style: GoogleFonts.poppins(
            fontSize: 10, 
            color: isActive ? Colors.white : Colors.black45,
            fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
          )),
        ),
      ),
    );
  }

  Widget _buildMainContent() {
    return ListView.builder(
      controller: _scrollController,
      cacheExtent: 1500, // Pre-render konten di luar layar agar tidak patah-patah
      padding: const EdgeInsets.fromLTRB(80, 60, 80, 100),
      itemCount: _iapimInfo.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("IDENTITAS & PROFIL", style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.black12)),
              Text("ORGANISASI IKA SMANSA", style: GoogleFonts.poppins(fontSize: 34, fontWeight: FontWeight.w900, color: Colors.black, height: 1.1)),
              const SizedBox(height: 50),
            ],
          );
        }

        final item = _iapimInfo[index - 1];
        final String currentCat = (item['kategori'] ?? 'Umum').toString();
        final bool isFirstInCat = _iapimInfo.indexWhere((e) => (e['kategori'] ?? 'Umum') == currentCat) == (index - 1);

        return Container(
          key: isFirstInCat ? _categoryKeys[currentCat] : null,
          child: _buildInfoCard(item),
        );
      },
    );
  }

  Widget _buildInfoCard(Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 70),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item['kategori']?.toString().toUpperCase() ?? 'UMUM',
            style: GoogleFonts.poppins(fontSize: 9, fontWeight: FontWeight.bold, color: brushedGold, letterSpacing: 2),
          ),
          const SizedBox(height: 5),
          Text(
            item['judul']?.toString().toUpperCase() ?? '',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w900, fontSize: 22, color: const Color.fromARGB(255, 22, 22, 22)),
          ),
          const Divider(height: 40, thickness: 1, color: Colors.black12),
          
          if (item['image_url'] != null && item['image_url'].toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Align(
                alignment: Alignment.centerRight,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 320, maxHeight: 200),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      item['image_url'], 
                      fit: BoxFit.cover,
                      // PERBAIKAN: Menggunakan cacheHeight (bukan memCacheHeight)
                      cacheHeight: 400, 
                      filterQuality: FilterQuality.medium,
                      errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),
            
          Text(
            item['isi_konten'] ?? '',
            textAlign: TextAlign.justify,
            style: GoogleFonts.poppins(fontSize: 14, color: Colors.black87, height: 1.8),
          ),
        ],
      ),
    );
  }

  Widget _buildRightSidebar() {
    return Container(
      width: 260,
      padding: const EdgeInsets.all(30),
      child: Column(
        children: [
          _canAccessDashboard ? _buildDashboardAccessCard() : _buildLockedAccessCard(),
        ],
      ),
    );
  }

  Widget _buildDashboardAccessCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: midnightEmerald,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          const Icon(Icons.auto_awesome_motion_rounded, color: brushedGold, size: 28),
          const SizedBox(height: 12),
          Text("DATABASE ALUMNI", textAlign: TextAlign.center, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => DashboardPage(user: widget.user, onLogoutSuccess: widget.onLogoutSuccess))),
              style: ElevatedButton.styleFrom(
                backgroundColor: brushedGold, 
                foregroundColor: midnightEmerald, 
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
              ),
              child: const Text("MASUK", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10)),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildLockedAccessCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white, 
        borderRadius: BorderRadius.circular(15), 
        border: Border.all(color: Colors.grey.withOpacity(0.1))
      ),
      child: Column(
        children: [
          Icon(Icons.lock_outline_rounded, color: Colors.grey.withOpacity(0.2), size: 28),
          const SizedBox(height: 10),
          Text("LIMITED", textAlign: TextAlign.center, style: GoogleFonts.poppins(color: Colors.black12, fontWeight: FontWeight.bold, fontSize: 9)),
        ],
      ),
    );
  }
}