import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:ui_web' as ui;
import 'package:web/web.dart' as web;
import 'package:visibility_detector/visibility_detector.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert'; // Tambahkan untuk JSON Decode
import '../../models/news_model.dart';
import '../news_detail_page.dart';

// --- 1. VIDEO MANAGER (SINGLETON) ---
class VideoControllerManager {
  static final VideoControllerManager _instance =
      VideoControllerManager._internal();
  factory VideoControllerManager() => _instance;
  VideoControllerManager._internal();

  String? activeVideoId;
  final Map<String, VoidCallback> _listeners = {};

  void playVideo(String id) {
    activeVideoId = id;
    _listeners.forEach((key, notify) => notify());
  }

  void registerListener(String id, VoidCallback onUpdate) {
    _listeners[id] = onUpdate;
  }

  void unregisterListener(String id) {
    _listeners.remove(id);
  }
}

// --- 2. MEDIA HELPER ---
class MediaHelper {
  static String? getYoutubeId(String? url) {
    if (url == null || url.isEmpty) return null;
    if (!url.contains("youtube.com") && !url.contains("youtu.be")) return null;
    final regex = RegExp(
      r'^.*((youtu.be\/)|(v\/)|(\/u\/\w\/)|(embed\/)|(watch\?))\??v?=?([^#&?]*).*',
    );
    final match = regex.firstMatch(url);
    return (match != null && match.group(7)!.length == 11)
        ? match.group(7)
        : null;
  }

  static String getThumbnail(String url) {
    final videoId = getYoutubeId(url);
    return videoId != null
        ? "https://img.youtube.com/vi/$videoId/hqdefault.jpg" 
        : url;
  }

  static String getEmbedAutoplayUrl(String url) {
    final videoId = getYoutubeId(url);
    return "https://www.youtube.com/embed/$videoId?autoplay=1&mute=1&controls=1&rel=0&modestbranding=1&enablejsapi=1";
  }
}

class NewsWeb extends StatefulWidget {
  final User? user;
  final VoidCallback? onBack;

  const NewsWeb({super.key, this.user, this.onBack});

  @override
  State<NewsWeb> createState() => _NewsWebState();
}

class _NewsWebState extends State<NewsWeb> {
  final _supabase = Supabase.instance.client;
  late TextEditingController _searchController;

  RealtimeChannel? _newsSubscription;
  final Set<String> _registeredVideoViews = {};

  bool _isLoading = true;
  List<News> _allNews = [];
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _headerSponsors = [];
  List<Map<String, dynamic>> _footerSponsors = [];

  Map<String, dynamic>? _mysqlData;
  String? _mysqlError;
  bool _isLoadingMysql = true;

  bool _isSearching = false;
  bool _isPageVisible = true;

  static const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
  static const Color ivoryWhite = Color(0xFFF9F9F7);
  static const Color brushedGold = Color(0xFFD4AF37);
  static const Color deepBlack = Color(0xFF1A1A1A);

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _fetchData();
    _setupRealtimeListener();
  }

  void _setupRealtimeListener() {
    _newsSubscription = _supabase
        .channel('public:news')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'news',
          callback: (payload) {
            if (mounted) _fetchData();
          },
        );
    _newsSubscription!.subscribe();
  }

  @override
  void dispose() {
    _newsSubscription?.unsubscribe();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    try {
      final catData = await _supabase
          .from('news_categories')
          .select()
          .eq('is_active', true)
          .order('priority', ascending: true);
      
      final newsData = await _supabase
          .from('news')
          .select()
          .order('created_at', ascending: false);
      
      final newsList = (newsData as List)
          .map((e) => News.fromMap(e))
          .where((n) => n.title.isNotEmpty && n.imageUrl != null && n.imageUrl!.isNotEmpty)
          .toList();

      final sponsorData = await _supabase
          .from('app_sponsors')
          .select()
          .eq('is_active', true)
          .order('priority', ascending: true);

      _fetchMysqlDiscovery();

      for (var news in newsList) {
        final vId = MediaHelper.getYoutubeId(news.imageUrl);
        if (vId != null && !_registeredVideoViews.contains(vId)) {
          // ignore: undefined_prefixed_name
          ui.platformViewRegistry.registerViewFactory(
            'youtube-view-$vId',
            (int viewId) => web.HTMLIFrameElement()
              ..src = MediaHelper.getEmbedAutoplayUrl(news.imageUrl!)
              ..style.border = 'none'
              ..width = '100%'
              ..height = '100%'
              ..allow = "autoplay; encrypted-media; picture-in-picture",
          );
          _registeredVideoViews.add(vId);
        }
      }

      if (!mounted) return;
      setState(() {
        _categories = List<Map<String, dynamic>>.from(catData);
        _allNews = newsList;
        _headerSponsors = (sponsorData as List).cast<Map<String, dynamic>>().where((s) => s['position'] == 'header').toList();
        _footerSponsors = (sponsorData).cast<Map<String, dynamic>>().where((s) => s['position'] == 'footer').toList();

        if (VideoControllerManager().activeVideoId == null && _allNews.isNotEmpty) {
          final mainNews = _allNews.firstWhere(
            (n) => n.category.toLowerCase().trim() == "berita utama",
            orElse: () => _allNews.first,
          );
          VideoControllerManager().activeVideoId = MediaHelper.getYoutubeId(mainNews.imageUrl);
        }
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchMysqlDiscovery() async {
    setState(() {
      _isLoadingMysql = true;
      _mysqlError = null;
    });
    try {
      final response = await _supabase.functions.invoke(
        'get-discovery-summary', 
        method: HttpMethod.get,
      );

      if (response.status == 200) {
        setState(() {
          _mysqlData = response.data;
          _isLoadingMysql = false;
        });
      } else {
        setState(() {
          _mysqlError = "Error VPS: ${response.status}";
          _isLoadingMysql = false;
        });
      }
    } catch (e) {
      setState(() {
        _mysqlError = "Koneksi Gagal: $e";
        _isLoadingMysql = false;
      });
    }
  }

  void _viewAllFromCategory(String categoryName) {
    setState(() {
      _searchController.text = categoryName;
      _isSearching = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
      key: const Key('news-web-visibility-key'),
      onVisibilityChanged: (info) {
        if (mounted) setState(() => _isPageVisible = info.visibleFraction > 0.5);
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: midnightEmerald))
            : CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _buildWebHeader()),
                  if (_isSearching)
                    _buildSearchResultsGrid()
                  else ...[
                    SliverToBoxAdapter(child: _buildHeroSection()),
                    SliverToBoxAdapter(child: _buildDiscoverySection()),
                    ..._categories.asMap().entries.map((entry) {
                      int idx = entry.key;
                      var cat = entry.value;
                      String catSlug = cat['slug'].toString().toLowerCase();
                      String catName = cat['name'].toString().toLowerCase();

                      if (catSlug == 'berita-utama' || catName == 'tajuk rencana') {
                        return const SliverToBoxAdapter(child: SizedBox());
                      }

                      bool isRightHero = idx % 2 == 0;
                      return SliverToBoxAdapter(
                        child: _buildColossalCategory(cat['name'], isRightHero),
                      );
                    }).toList(),
                    SliverToBoxAdapter(child: _buildFooterSponsors()),
                  ],
                  const SliverToBoxAdapter(child: SizedBox(height: 100)),
                ],
              ),
      ),
    );
  }

  Widget _buildDiscoverySection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 100, vertical: 60),
      color: ivoryWhite.withOpacity(0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 60, height: 4, color: brushedGold),
              const SizedBox(width: 20),
              Text(
                "BERITA DARI PORTAL LUAR",
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w900,
                  fontSize: 24,
                  letterSpacing: 2,
                  color: deepBlack,
                ),
              ),
              const SizedBox(width: 15),
              if (_isLoadingMysql)
                const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: brushedGold))
              else if (_mysqlError != null)
                const Tooltip(message: "Koneksi Bermasalah", child: Icon(Icons.error_outline, color: Colors.red))
              else
                const Icon(Icons.check_circle_outline, color: Colors.green, size: 20),
            ],
          ),
          const SizedBox(height: 40),

          if (_mysqlError != null)
            Container(
              padding: const EdgeInsets.all(20),
              width: double.infinity,
              decoration: BoxDecoration(color: Colors.red.withOpacity(0.05), borderRadius: BorderRadius.circular(10)),
              child: Text("Status MySQL VPS: $_mysqlError", style: GoogleFonts.poppins(color: Colors.redAccent)),
            )
          else if (_mysqlData != null)
            _buildDiscoveryGrid((_mysqlData!['news_list'] as List).take(10).toList())
          else
            const Center(child: Text("No discovery news available")),
        ],
      ),
    );
  }

  // --- BAGIAN YANG DIUBAH: DISCOVERY GRID DENGAN LOGIKA BIG DATA ---
  Widget _buildDiscoveryGrid(List<dynamic> items) {
    if (items.isEmpty) return const SizedBox();

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        mainAxisSpacing: 20,
        crossAxisSpacing: 20,
        mainAxisExtent: 120, 
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        final contentUrl = item['content_url'] ?? '';
        
        // --- AMBIL TANGGAL BERITA ---
        final rawDate = item['published_date'] ?? '';
        String displayDate = "";
        if (rawDate.isNotEmpty) {
          // Mengambil YYYY-MM-DD saja dari format ISO
          displayDate = rawDate.toString().split('T')[0];
        }

        Map<String, dynamic> metadata = {};
        try {
          if (item['metadata'] != null) {
            metadata = (item['metadata'] is String) ? jsonDecode(item['metadata']) : item['metadata'];
          }
        } catch (_) {}

        String summary = 'Klik untuk membaca detail berita...';
        if (metadata.containsKey('narasi_logic_model')) {
          summary = metadata['narasi_logic_model'].toString();
        } else if (metadata.containsKey('kesimpulan_intelijen') &&
            metadata['kesimpulan_intelijen'] is Map &&
            metadata['kesimpulan_intelijen'].containsKey('summary_eksekutif')) {
          summary = metadata['kesimpulan_intelijen']['summary_eksekutif'].toString();
        } else if (metadata.containsKey('description')) {
          summary = metadata['description'].toString();
        }

        String domain = "";
        if (contentUrl.isNotEmpty) {
          try { domain = Uri.parse(contentUrl).host; } catch (_) {}
        }
        String articlePreviewUrl = "https://api.microlink.io?url=${Uri.encodeComponent(contentUrl)}&embed=image.url";

        return InkWell(
          onTap: () async {
            if (contentUrl.isNotEmpty) {
              final uri = Uri.parse(contentUrl);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            }
          },
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 5))
              ],
              border: Border.all(color: Colors.black.withOpacity(0.05)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- KIRI: GAMBAR ---
                Expanded(
                  flex: 1,
                  child: Container(
                    height: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(4),
                        bottomLeft: Radius.circular(4),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(4),
                        bottomLeft: Radius.circular(4),
                      ),
                      child: Image.network(
                        articlePreviewUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          padding: const EdgeInsets.all(15),
                          child: Image.network(
                            "https://images.weserv.nl/?url=https://icons.duckduckgo.com/ip3/$domain.ico",
                            fit: BoxFit.contain,
                            errorBuilder: (c, e, s) => const Icon(Icons.newspaper, color: Colors.grey, size: 20),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // --- KANAN: TEKS ---
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          domain.toUpperCase(),
                          style: GoogleFonts.poppins(
                            fontSize: 8, 
                            fontWeight: FontWeight.bold, 
                            color: const Color.fromARGB(255, 14, 13, 13),
                            letterSpacing: 0.5
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          (item['title'] ?? 'No Title').toString(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w800, 
                            fontSize: 12, 
                            height: 1.2, 
                            color: deepBlack
                          ),
                        ),
                        const SizedBox(height: 6),
                        // Summary menggunakan Expanded agar mendorong tanggal ke bawah
                        Expanded(
                          child: Text(
                            summary,
                            maxLines: 2, // Kita set 2 baris agar sisa ruang untuk tanggal
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 9, 
                              color: const Color.fromARGB(240, 0, 0, 0), 
                              height: 1.3
                            ),
                          ),
                        ),
                        
                        // --- PENAMBAHAN TANGGAL DI PALING BAWAH ---
                        if (displayDate.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.calendar_today_outlined, size: 9, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(
                                displayDate,
                                style: GoogleFonts.poppins(
                                  fontSize: 8,
                                  color: const Color.fromARGB(255, 73, 1, 1),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildWebHeader() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.black12)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 100, vertical: 25),
      child: Row(
        children: [
          InkWell(
            onTap: widget.onBack,
            child: Row(
              children: [
                const Icon(Icons.arrow_back_ios_new, color: midnightEmerald, size: 20),
                const SizedBox(width: 25),
                Image.asset(
                  'assets/image/logoiapim.png',
                  height: 70,
                  errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
                ),
                const SizedBox(width: 15),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("NEWS PORTAL", style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                    Text("IKA SMANSA", style: GoogleFonts.poppins(fontSize: 32, fontWeight: FontWeight.w900, color: deepBlack, height: 1.0)),
                  ],
                ),
              ],
            ),
          ),
          const Spacer(),
          _buildSearchField(),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return Container(
      width: 300,
      height: 45,
      decoration: BoxDecoration(
        color: ivoryWhite,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.black12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          const Icon(Icons.search, color: Colors.grey, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _isSearching = v.isNotEmpty),
              decoration: const InputDecoration(hintText: "Search news...", border: InputBorder.none),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSection() {
    final mainNewsList = _allNews.where((n) => n.category.toLowerCase().trim() == "berita utama").toList();
    final displayMain = mainNewsList.isNotEmpty ? mainNewsList.first : _allNews.first;
    final tajukNewsList = _allNews.where((n) => n.category.toLowerCase().trim() == "tajuk rencana").toList();
    final displayTajuk = tajukNewsList.isNotEmpty ? tajukNewsList.first : null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 100, vertical: 30),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text("HEADLINE NEWS", style: GoogleFonts.poppins(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 2)),
                  const SizedBox(width: 10),
                  const Icon(Icons.flash_on, color: brushedGold),
                ],
              ),
              TextButton(
                onPressed: () => _viewAllFromCategory("Berita Utama"),
                child: Text("VIEW ALL STORIES »", style: GoogleFonts.poppins(color: brushedGold, fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ],
          ),
          const Divider(thickness: 3, color: deepBlack),
          const SizedBox(height: 25),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 1, child: _buildTajukColumn(displayTajuk)),
                const VerticalDivider(width: 60, thickness: 1, color: Colors.black12),
                Expanded(flex: 2, child: _buildMainHeadline(displayMain)),
                const VerticalDivider(width: 60, thickness: 1, color: Colors.black12),
                Expanded(flex: 1, child: _buildLatestColumnExtended()),
              ],
            ),
          ),
        ],
      ),
    );
  }

    Widget _buildTajukColumn(News? news) {
  if (news == null) return const SizedBox();

  return SingleChildScrollView(
    // BouncingScrollPhysics memberikan efek pantul yang halus di iOS/Android
    physics: const BouncingScrollPhysics(), 
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "TAJUK RENCANA",
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w900,
            fontSize: 14,
            color: midnightEmerald,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 15),
        AspectRatio(
          aspectRatio: 16 / 9,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: _buildSmartMediaStack(news),
          ),
        ),
        const SizedBox(height: 20),
        InkWell(
          onTap: () => _openDetail(news),
          child: Text(
            news.title,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w800,
              fontSize: 20,
              height: 1.2,
              color: deepBlack,
            ),
          ),
        ),
        const SizedBox(height: 20),
        // BAGIAN PERUBAHAN: Menghapus maxLines agar teks tampil semua
        Text(
          news.content,
          style: GoogleFonts.poppins(
            fontSize: 14,
            color: Colors.black87,
            height: 1.8,
          ),
        ),
        const SizedBox(height: 15),
        TextButton(
          onPressed: () => _openDetail(news),
          child: Text(
            "BACA ANALISIS »",
            style: GoogleFonts.poppins(
              color: brushedGold,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
        ),
      ],
    ),
  );
}

  Widget _buildMainHeadline(News news) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: ClipRRect(borderRadius: BorderRadius.circular(12), child: _buildSmartMediaStack(news)),
        ),
        const SizedBox(height: 25),
        InkWell(
          onTap: () => _openDetail(news),
          child: Column(
            children: [
              Text(news.category.toUpperCase(), style: GoogleFonts.poppins(color: brushedGold, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 2)),
              const SizedBox(height: 10),
              Text(news.title, textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 32, fontWeight: FontWeight.w800, height: 1.1, color: deepBlack)),
              const SizedBox(height: 15),
              Text(news.content, textAlign: TextAlign.center, maxLines: 4, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontSize: 15, color: Colors.black54, height: 1.6)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLatestColumnExtended() {
    final latestNews = _allNews.take(6).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("LATEST UPDATES", style: GoogleFonts.poppins(fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 1.2)),
        const SizedBox(height: 20),
        ...latestNews.map((n) => _buildModernListTile(n)).toList(),
      ],
    );
  }

  Widget _buildColossalCategory(String categoryName, bool isRightHero) {
    final newsInCategory = _allNews.where((n) => n.category.toLowerCase().trim() == categoryName.toLowerCase().trim()).toList();
    if (newsInCategory.isEmpty) return const SizedBox();
    final heroNews = newsInCategory.first;
    final sideNews = newsInCategory.skip(1).take(10).toList();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 100, vertical: 60),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 60, height: 4, color: midnightEmerald),
              const SizedBox(width: 20),
              Text(categoryName.toUpperCase(), style: GoogleFonts.poppins(fontWeight: FontWeight.w900, fontSize: 24, letterSpacing: 3, color: deepBlack)),
              const Spacer(),
              TextButton(
                onPressed: () => _viewAllFromCategory(categoryName),
                child: Text("VIEW ALL STORIES »", style: GoogleFonts.poppins(color: brushedGold, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 40),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isRightHero) Expanded(flex: 3, child: _buildCategoryHero(heroNews)),
              if (!isRightHero) const SizedBox(width: 50),
              Expanded(flex: 4, child: _buildSideDoubleColumns(sideNews)),
              if (isRightHero) const SizedBox(width: 50),
              if (isRightHero) Expanded(flex: 3, child: _buildCategoryHero(heroNews)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSideDoubleColumns(List<News> newsList) {
    int half = (newsList.length / 2).ceil();
    final leftColNews = newsList.take(half).toList();
    final rightColNews = newsList.skip(half).toList();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Column(children: leftColNews.map((n) => _buildModernListTile(n)).toList())),
        const SizedBox(width: 30),
        Expanded(child: Column(children: rightColNews.map((n) => _buildModernListTile(n)).toList())),
      ],
    );
  }

  Widget _buildCategoryHero(News news) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 16 / 10,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 30, offset: const Offset(0, 15))],
            ),
            child: ClipRRect(borderRadius: BorderRadius.circular(15), child: _buildSmartMediaStack(news)),
          ),
        ),
        const SizedBox(height: 25),
        InkWell(
          onTap: () => _openDetail(news),
          child: Text(news.title, style: GoogleFonts.poppins(fontSize: 26, fontWeight: FontWeight.w800, height: 1.2, color: deepBlack)),
        ),
        const SizedBox(height: 15),
        Text(news.content, maxLines: 3, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(color: Colors.black54, fontSize: 14, height: 1.6)),
      ],
    );
  }

  Widget _buildSmartMediaStack(News news) {
    final vId = MediaHelper.getYoutubeId(news.imageUrl);
    if (vId == null) {
      return InkWell(onTap: () => _openDetail(news), child: Image.network(news.imageUrl!, fit: BoxFit.cover));
    }
    return StatefulBuilder(
      builder: (context, setInternalState) {
        VideoControllerManager().registerListener(vId, () { if (mounted) setInternalState(() {}); });
        bool isActive = VideoControllerManager().activeVideoId == vId && _isPageVisible;
        return Stack(
          fit: StackFit.expand,
          children: [
            Image.network(MediaHelper.getThumbnail(news.imageUrl!), fit: BoxFit.cover),
            if (isActive) HtmlElementView(viewType: 'youtube-view-$vId'),
            if (!isActive)
              Container(
                color: Colors.black26,
                child: Center(
                  child: IconButton(
                    icon: const Icon(Icons.play_circle_fill, color: Colors.white, size: 64),
                    onPressed: () => VideoControllerManager().playVideo(vId),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildModernListTile(News news) {
    return InkWell(
      onTap: () => _openDetail(news),
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ivoryWhite.withOpacity(0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black.withOpacity(0.05)),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(MediaHelper.getThumbnail(news.imageUrl ?? ""), width: 80, height: 60, fit: BoxFit.cover),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(news.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13, height: 1.3)),
                  const SizedBox(height: 5),
                  Text("Read More", style: GoogleFonts.poppins(fontSize: 10, color: brushedGold, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooterSponsors() {
    return Container(
      color: ivoryWhite,
      padding: const EdgeInsets.symmetric(vertical: 80),
      child: Column(
        children: [
          Text("TRUSTED PARTNERS", style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey, letterSpacing: 4, fontWeight: FontWeight.bold)),
          const SizedBox(height: 50),
          Wrap(
            spacing: 60,
            runSpacing: 30,
            alignment: WrapAlignment.center,
            children: _footerSponsors.map((s) => Opacity(opacity: 0.6, child: Image.network(s['logo_url'], height: 65, fit: BoxFit.contain))).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResultsGrid() {
    final filteredNews = _allNews.where((n) {
      final query = _searchController.text.toLowerCase();
      return n.title.toLowerCase().contains(query) || n.category.toLowerCase().contains(query);
    }).toList();
    return SliverPadding(
      padding: const EdgeInsets.all(100),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 30, crossAxisSpacing: 30, mainAxisExtent: 400),
        delegate: SliverChildBuilderDelegate((c, i) => _buildCategoryHero(filteredNews[i]), childCount: filteredNews.length),
      ),
    );
  }

  Future<void> _openDetail(News news) async {
    setState(() => _isPageVisible = false);
    await Navigator.push(context, MaterialPageRoute(builder: (context) => NewsDetailPage(news: news)));
    if (mounted) setState(() => _isPageVisible = true);
  }
}