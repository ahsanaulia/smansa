import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:ui_web' as ui; 
import 'dart:ui' as ui_core; 
import 'package:web/web.dart' as web;
import 'package:url_launcher/url_launcher.dart'; 
import '../models/news_model.dart';
import 'news_detail_page.dart';

class NewsPage extends StatefulWidget {
  final User? user;
  final VoidCallback onLogoutSuccess;
  final VoidCallback? onBack;
  final bool isActive;

  const NewsPage({
    super.key, 
    this.user, 
    required this.onLogoutSuccess, 
    this.onBack,
    this.isActive = true, 
  });

  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage> {
  final _supabase = Supabase.instance.client;
  
  bool _isLoading = true;
  bool _isPageVisible = true; 
  
  List<News> _allNews = [];
  List<Map<String, dynamic>> _headerSponsors = [];
  List<Map<String, dynamic>> _footerSponsors = [];
  List<String> _dynamicCategories = ["Semua"]; 

  // Data Discovery (Sengaja dikosongkan karena non-aktif)
  Map<String, dynamic>? _mysqlData;
  String? _mysqlError;
  bool _isLoadingMysql = false; // Set ke false agar tidak muncul loading indicator terus-menerus

  String _searchQuery = "";
  String _selectedCategory = "Semua";

  static const Color darkGreenIAPIM = Color.fromARGB(255, 9, 26, 11);
  static const Color brushedGold = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    _isPageVisible = true;
    _loadData();
  }

  Future<void> _loadData() async {
    // _fetchMysqlDiscovery dinonaktifkan dari daftar tunggu
    await Future.wait([
      _fetchNewsAndCategories(),
      _fetchSponsors(),
    ]);
  }

  // --- FETCH INTERNAL SUPABASE ---
  Future<void> _fetchNewsAndCategories() async {
    try {
      final catData = await _supabase
          .from('news_categories')
          .select('name')
          .eq('is_active', true)
          .order('priority', ascending: true);
      
      final newsData = await _supabase
          .from('news')
          .select()
          .order('created_at', ascending: false)
          .limit(100); 

      if (!mounted) return;
      setState(() {
        final List<String> fetchedCats = (catData as List).map((e) => e['name'].toString()).toList();
        _dynamicCategories = ["Semua", ...fetchedCats];
        _allNews = (newsData as List).map((e) => News.fromMap(e)).toList();
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- FETCH EXTERNAL VPS (NON-AKTIF) ---
  Future<void> _fetchMysqlDiscovery() async {
    /* // Bagian ini dinonaktifkan sementara
    try {
      final response = await _supabase.functions.invoke(
        'get-discovery-summary', 
        method: HttpMethod.get,
      );

      if (!mounted) return;
      setState(() {
        if (response.status == 200) {
          _mysqlData = response.data;
        } else {
          _mysqlError = "Error VPS: ${response.status}";
        }
        _isLoadingMysql = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _mysqlError = "Koneksi Gagal: $e";
          _isLoadingMysql = false;
        });
      }
    }
    */
    setState(() => _isLoadingMysql = false);
  }

  Future<void> _fetchSponsors() async {
    try {
      final data = await _supabase
          .from('app_sponsors')
          .select()
          .eq('is_active', true)
          .order('priority', ascending: true);

      if (!mounted) return;
      final List<Map<String, dynamic>> sponsors = List<Map<String, dynamic>>.from(data);
      
      setState(() {
        _headerSponsors = sponsors.where((s) => s['position'] == 'header').toList();
        _footerSponsors = sponsors.where((s) => s['position'] == 'footer').toList();
      });
    } catch (_) {}
  }

  // --- HELPERS ---
  String _getDisplayImage(String? url) {
    if (url == null || url.isEmpty) return "";
    final videoId = _getYoutubeId(url);
    if (videoId != null) {
      return "https://img.youtube.com/vi/$videoId/hqdefault.jpg";
    }
    return url;
  }

  String? _getYoutubeId(String? url) {
    if (url == null || url.isEmpty) return null;
    final regex = RegExp(r'^.*((youtu.be\/)|(v\/)|(\/u\/\w\/)|(embed\/)|(watch\?))\??v?=?([^#&?]*).*');
    final match = regex.firstMatch(url);
    return (match != null && match.group(7)!.length == 11) ? match.group(7) : null;
  }

  void _launchURL(String? url) async {
    if (url == null || url.isEmpty) return;
    final uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint("Could not launch $url: $e");
    }
  }

  void _registerHeroVideo(String newsId, String videoId, bool canShow) {
    if (kIsWeb) {
      final String viewType = 'youtube-hero-$newsId';
      // ignore: undefined_prefixed_name
      ui.platformViewRegistry.registerViewFactory(
        viewType,
        (int viewId) {
          final element = web.HTMLIFrameElement()
            ..src = canShow 
                ? "https://www.youtube.com/embed/$videoId?autoplay=1&mute=1&enablejsapi=1" 
                : "about:blank"
            ..style.border = 'none'
            ..width = '100%'
            ..height = '100%';
          return element;
        },
      );
    }
  }

  void _stopVideoAndNavigate(Widget destination) {
    setState(() => _isPageVisible = false);
    Future.delayed(const Duration(milliseconds: 100), () {
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (_) => destination)).then((_) {
        if (mounted) setState(() => _isPageVisible = true);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    bool canShowVideo = _isPageVisible && widget.isActive;
    
    News? heroNews = _allNews.isNotEmpty 
        ? _allNews.firstWhere((n) => n.category.toLowerCase().trim() == "berita utama", orElse: () => _allNews.first) 
        : null;

    return Scaffold(
      backgroundColor: darkGreenIAPIM,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(
            child: Column(
              children: [
                _buildSearchBar(),
                _buildCategoryGrid(), 
                const SizedBox(height: 10),
              ],
            ),
          ),
          if (_isLoading)
            const SliverFillRemaining(child: Center(child: CircularProgressIndicator(color: brushedGold)))
          else if (_selectedCategory != "Semua" || _searchQuery.isNotEmpty)
            _buildFocusModeList()
          else
            _buildHomeMode(heroNews, canShowVideo),

          SliverToBoxAdapter(child: _buildSupportSponsors()),
          const SliverToBoxAdapter(child: SizedBox(height: 50)),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      floating: true, pinned: true, backgroundColor: darkGreenIAPIM, elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
        onPressed: () {
          setState(() => _isPageVisible = false);
          if (widget.onBack != null) widget.onBack!(); else Navigator.pop(context);
        },
      ),
      title: Text("PORTAL IKA SMANSA", style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 16, color: brushedGold)),
    );
  }

  Widget _buildCategoryGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      child: Column(
        children: [
          _buildCategoryItem(_dynamicCategories[0], isFullWidth: true),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, mainAxisExtent: 40, crossAxisSpacing: 10, mainAxisSpacing: 8,
            ),
            itemCount: _dynamicCategories.length - 1,
            itemBuilder: (context, index) => _buildCategoryItem(_dynamicCategories[index + 1]),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryItem(String title, {bool isFullWidth = false}) {
    bool isSelected = _selectedCategory == title;
    return InkWell(
      onTap: () => setState(() => _selectedCategory = title),
      child: Container(
        width: isFullWidth ? double.infinity : null,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? brushedGold : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isSelected ? brushedGold : Colors.white10),
        ),
        child: Text(title, style: GoogleFonts.poppins(color: isSelected ? darkGreenIAPIM : Colors.white70, fontSize: 12, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      child: TextField(
        onChanged: (val) => setState(() => _searchQuery = val),
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: "Cari berita...",
          prefixIcon: const Icon(Icons.search, color: brushedGold),
          filled: true, fillColor: Colors.white.withOpacity(0.05),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }

  Widget _buildHomeMode(News? heroNews, bool canShowVideo) {
    final sectionCategories = _dynamicCategories.where((c) => c != "Semua" && c.toLowerCase() != "berita utama").toList();

    return SliverList(
      delegate: SliverChildListDelegate([
        if (heroNews != null) _buildHeroCard(heroNews, canShowVideo),
        _buildMainSponsor(), 
        _buildDiscoveryBlock(), 
        ...sectionCategories.map((cat) => _buildCategorySection(cat)).toList(),
      ]),
    );
  }


  Widget _buildDiscoveryBlock() {
    // Karena dinonaktifkan, blok ini akan selalu mengembalikan SizedBox kosong
    if (_isLoadingMysql) {
       return const SizedBox.shrink();
    }

    if (_mysqlError != null || _mysqlData == null) return const SizedBox.shrink();

    final List discoveryList = (_mysqlData!['news_list'] ?? []) as List;
    if (discoveryList.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(15, 10, 15, 15),
          child: Row(
            children: [
              Container(width: 4, height: 18, decoration: BoxDecoration(color: brushedGold, borderRadius: BorderRadius.circular(2))),
              const SizedBox(width: 10),
              Text(
                "DISCOVERY (BERITA DARI PORTAL LUAR)",
                style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 1.2),
              ),
              const Spacer(),
              const Icon(Icons.open_in_new, color: brushedGold, size: 16),
            ],
          ),
        ),
        SizedBox(
          height: 130, 
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              dragDevices: {ui_core.PointerDeviceKind.touch, ui_core.PointerDeviceKind.mouse},
            ),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 15),
              itemCount: discoveryList.length,
              itemBuilder: (context, index) => _buildDiscoveryCard(discoveryList[index]),
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Divider(color: Colors.white10, thickness: 1, indent: 15, endIndent: 15),
      ],
    );
  }

  // --- Widget Card Discovery tetap dipertahankan namun tidak akan terpanggil selama data null ---
  Widget _buildDiscoveryCard(Map<String, dynamic> item) {
    final String title = item['title'] ?? "No Title";
    final String contentUrl = item['content_url'] ?? item['url'] ?? "";
    final rawDate = item['published_date'] ?? '';
    String displayDate = "";
    if (rawDate.isNotEmpty) {
      displayDate = rawDate.toString().split('T')[0];
    }
    String domainSource = "External Source";
    try {
      if (contentUrl.isNotEmpty) {
        domainSource = Uri.parse(contentUrl).host.replaceFirst('www.', '');
      }
    } catch (_) {}
    
    String imageUrl = item['image_url'] ?? "https://api.microlink.io?url=${Uri.encodeComponent(contentUrl)}&embed=image.url";

    return InkWell(
      onTap: () => _launchURL(contentUrl),
      child: Container(
        width: 320, 
        margin: const EdgeInsets.only(right: 15, bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 1,
              child: ClipRRect(
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(12)),
                child: Image.network(
                  imageUrl,
                  height: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: Colors.white10,
                    child: const Icon(Icons.newspaper, color: Colors.white24, size: 24),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: brushedGold.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        domainSource.toUpperCase(),
                        style: GoogleFonts.poppins(color: brushedGold, fontSize: 9, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12, height: 1.3),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      displayDate,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(color: const Color.fromARGB(255, 1, 189, 73), fontWeight: FontWeight.w600, fontSize: 10, height: 1.3),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroCard(News news, bool canShowVideo) {
    final vId = _getYoutubeId(news.imageUrl);
    if (vId != null && canShowVideo) _registerHeroVideo(news.id, vId, canShowVideo);

    return Container(
      margin: const EdgeInsets.all(15),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: () => _stopVideoAndNavigate(NewsDetailPage(news: news)),
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: (canShowVideo && vId != null)
                ? HtmlElementView(key: ValueKey('hero-${news.id}-$canShowVideo'), viewType: 'youtube-hero-${news.id}')
                : Image.network(_getDisplayImage(news.imageUrl), fit: BoxFit.cover, errorBuilder: (_,__,___)=>Container(color: Colors.black)),
            ),
            Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("HEADLINE", style: GoogleFonts.poppins(color: brushedGold, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 2)),
                  const SizedBox(height: 5),
                  Text(news.title, style: GoogleFonts.poppins(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, height: 1.3)),
                  const SizedBox(height: 8),
                  Text(news.content, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildNewsCard(News news) {
    return InkWell(
      onTap: () => _stopVideoAndNavigate(NewsDetailPage(news: news)),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.05)))),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8), 
              child: Image.network(
                _getDisplayImage(news.imageUrl),
                width: 95, height: 65, fit: BoxFit.cover, 
                errorBuilder: (_,__,___)=>Container(color: Colors.white10, child: const Icon(Icons.broken_image, color: Colors.white10))
              )
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(news.category.toUpperCase(), style: const TextStyle(color: brushedGold, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
              const SizedBox(height: 4),
              Text(news.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600, height: 1.3)),
            ])),
          ],
        ),
      ),
    );
  }

  Widget _buildCategorySection(String category) {
    final list = _allNews.where((n) => 
      n.category.trim().toLowerCase() == category.trim().toLowerCase()
    ).take(6).toList();

    if (list.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(15, 25, 15, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(category.toUpperCase(), 
                  style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 1.5)),
              InkWell(
                onTap: () => setState(() => _selectedCategory = category), 
                child: const Text("LIHAT SEMUA »", style: TextStyle(color: brushedGold, fontSize: 10, fontWeight: FontWeight.bold))
              ),
            ],
          ),
        ),
        ...list.map((n) => Padding(padding: const EdgeInsets.symmetric(horizontal: 15), child: _buildNewsCard(n))).toList(),
        const Padding(
          padding: EdgeInsets.only(top: 10),
          child: Divider(color: Colors.white10, height: 1, indent: 15, endIndent: 15),
        ),
      ],
    );
  }

  Widget _buildFocusModeList() {
    final filtered = _allNews.where((n) {
      final matchesCat = _selectedCategory == "Semua" || 
          n.category.trim().toLowerCase() == _selectedCategory.trim().toLowerCase();
      final matchesSearch = n.title.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCat && matchesSearch;
    }).toList();

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) => _buildNewsCard(filtered[index]),
          childCount: filtered.length,
        ),
      ),
    );
  }

  Widget _buildMainSponsor() {
    if (_headerSponsors.isEmpty) return const SizedBox.shrink();
    return Column(
      children: _headerSponsors.map((s) {
        final logo = s['logo_url'];
        return InkWell(
          onTap: () => _launchURL(s['link_url']),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
            height: 80, width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: brushedGold.withOpacity(0.1)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: (logo != null && logo.isNotEmpty)
                  ? Image.network(logo, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.business, color: Colors.white10)))
                  : const Center(child: Text("SPONSOR AND PARTNER", style: TextStyle(color: Colors.white10))),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSupportSponsors() {
    if (_footerSponsors.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Column(
        children: [
          const Text("DIPERSEMBAHKAN OLEH", style: TextStyle(color: Colors.white24, fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          SizedBox(
            height: 60,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 15),
              itemCount: _footerSponsors.length,
              itemBuilder: (context, index) {
                final s = _footerSponsors[index];
                final logo = s['logo_url'];
                return InkWell(
                  onTap: () => _launchURL(s['link_url']),
                  child: Container(
                    width: 100, margin: const EdgeInsets.only(right: 15),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(10)),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: (logo != null && logo.isNotEmpty)
                          ? Image.network(logo, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.business, color: Colors.white10))
                          : const Icon(Icons.business, color: Colors.white10),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}