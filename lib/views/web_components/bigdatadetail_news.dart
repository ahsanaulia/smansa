import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;

class BigDataDetailNews extends StatefulWidget {
  final String title;
  final String hunterTag;

  const BigDataDetailNews({super.key, required this.title, required this.hunterTag});

  @override
  State<BigDataDetailNews> createState() => _BigDataDetailNewsState();
}

class _BigDataDetailNewsState extends State<BigDataDetailNews> {
  final _supabase = Supabase.instance.client;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  
  List<dynamic> _items = [];
  Map<String, List<dynamic>> _groupedItems = {}; 
  List<Map<String, dynamic>> _footerSponsors = [];
  int _page = 1;
  bool _isLoading = false;
  bool _hasMore = true;
  String _searchQuery = "";
  Timer? _debounce;

  static const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
  static const Color ivoryWhite = Color(0xFFF9F9F7);
  static const Color deepBlack = Color(0xFF1A1A1A);

  @override
  void initState() {
    super.initState();
    _fetchNewsData();
    _fetchSponsors();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 600) {
        _fetchNewsData();
      }
    });
  }

  void _updateGroupedData() {
    Map<String, List<dynamic>> tempGroups = {};

    for (var item in _items) {
      String platform = item['platform_name']?.toString().trim() ?? "";
      if (platform.isEmpty) {
        platform = "SUMBER LAINNYA";
      } else {
        platform = platform.toUpperCase();
      }

      if (!tempGroups.containsKey(platform)) {
        tempGroups[platform] = [];
      }
      tempGroups[platform]!.add(item);
    }
    
    var sortedKeys = tempGroups.keys.toList()..sort((a, b) => a.compareTo(b));
    Map<String, List<dynamic>> finalMap = {for (var k in sortedKeys) k: tempGroups[k]!};

    setState(() => _groupedItems = finalMap);
  }

  void _launchURL(dynamic urlString) {
    if (urlString == null) return;
    html.window.open(urlString.toString(), '_blank');
  }

  Future<void> _fetchSponsors() async {
    try {
      final sponsorData = await _supabase.from('app_sponsors').select().eq('is_active', true).order('priority', ascending: true);
      setState(() => _footerSponsors = (sponsorData as List).cast<Map<String, dynamic>>());
    } catch (_) {}
  }

  Future<void> _fetchNewsData() async {
    if (_isLoading || !_hasMore) return;
    setState(() => _isLoading = true);

    try {
      final response = await _supabase.functions.invoke(
        'get-discovery-summary',
        method: HttpMethod.get,
        queryParameters: {
          'category': widget.hunterTag,
          'page': _page.toString(),
          'search': _searchQuery,
          'limit': '100',
        },
      );

      if (response.status == 200) {
        final List newData = response.data['items'] ?? [];
        setState(() {
          if (_page == 1) _items.clear();
          _items.addAll(newData);
          _page++;
          if (newData.length < 100) _hasMore = false;
          _isLoading = false;
        });
        _updateGroupedData();
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double sidePadding = screenWidth > 1400 ? 80 : 20;
    int crossAxisCount = screenWidth > 1400 ? 3 : (screenWidth > 1000 ? 2 : 1);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // HEADER TETAP (STICKY) - Tidak ikut terscroll
          _buildWebHeader(sidePadding),
          
          // AREA SCROLLABLE
          Expanded(
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                // AI ANALYTICS STRIP
                SliverToBoxAdapter(
                  child: Container(
                    margin: EdgeInsets.symmetric(horizontal: sidePadding, vertical: 20),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color.fromARGB(255, 240, 247, 244),
                      border: const Border(left: BorderSide(color: midnightEmerald, width: 6)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.travel_explore_rounded, color: midnightEmerald, size: 28),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Text(
                            "ARSIP DIGITAL & BERITA PUBLIK (Kliping Berita, Dokumen Terbuka, dan Jejak Digital) yang dikumpulkan secara otomatis melalui pemindaian mesin pencari (Deep Search) terkait entitas IKA SMANSA. AI bertugas melakukan ekstraksi ringkasan eksekutif untuk memudahkan pemantauan informasi publik secara real-time.",
                            style: GoogleFonts.poppins(
                              fontSize: 13, 
                              fontWeight: FontWeight.w600, 
                              color: Colors.black87,
                              height: 1.5
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // LOOPING GROUP BERDASARKAN PLATFORM
                ..._groupedItems.entries.map((entry) {
                  return SliverMainAxisGroup(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.only(left: sidePadding, right: sidePadding, top: 10, bottom: 12),
                          child: Row(
                            children: [
                              const Icon(Icons.source_outlined, size: 18, color: midnightEmerald),
                              const SizedBox(width: 10),
                              Text(
                                entry.key, 
                                style: GoogleFonts.poppins(fontWeight: FontWeight.w900, fontSize: 16, color: midnightEmerald)
                              ),
                              const SizedBox(width: 15),
                              const Expanded(child: Divider(thickness: 1, color: Colors.black12)),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.symmetric(horizontal: sidePadding),
                        sliver: SliverGrid(
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            crossAxisSpacing: 15,
                            mainAxisSpacing: 10,
                            mainAxisExtent: 135,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => _buildNewsCard(entry.value[index]),
                            childCount: entry.value.length,
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 40)),
                    ],
                  );
                }).toList(),

                if (_isLoading) 
                  const SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: midnightEmerald)))),

                SliverToBoxAdapter(child: _buildFooterSponsors(sidePadding)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNewsCard(dynamic item) {
    Map<String, dynamic> metadata = {};
    try {
      if (item['metadata'] != null) {
        metadata = (item['metadata'] is String) ? jsonDecode(item['metadata']) : item['metadata'];
      }
    } catch (_) {}

    String displayTitle = item['title'] ?? 'Tanpa Judul';
    String datePublished = item['published_date'] ?? 'Tanggal tidak tersedia';
    String contentUrl = item['content_url'] ?? '';
    
    String summary = 'Klik untuk membaca detail berita selengkapnya...';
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
      onTap: () => _launchURL(contentUrl),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.black.withOpacity(0.08)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 5, offset: const Offset(0, 2))]
        ),
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.newspaper, size: 12, color: midnightEmerald),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          displayTitle.toUpperCase(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 12, color: const Color.fromARGB(255, 2, 64, 146), height: 1.2),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(datePublished, style: GoogleFonts.poppins(fontSize: 8, color: Colors.blueGrey, fontWeight: FontWeight.bold)),
                  const Padding(padding: EdgeInsets.symmetric(vertical: 4), child: Divider(height: 1, thickness: 0.5)),
                  Expanded(
                    child: Text(
                      summary,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontSize: 9.5, color: const Color.fromARGB(218, 0, 0, 0), height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Container(
                width: 65, height: 65,
                decoration: BoxDecoration(color: Colors.grey[50], border: Border.all(color: Colors.black12, width: 0.5)),
                child: Image.network(
                  articlePreviewUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    padding: const EdgeInsets.all(10),
                    child: Image.network(
                      "https://images.weserv.nl/?url=https://icons.duckduckgo.com/ip3/$domain.ico",
                      fit: BoxFit.contain,
                      errorBuilder: (c, e, s) => const Icon(Icons.broken_image_outlined, size: 16, color: Colors.grey),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWebHeader(double padding) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white, 
        border: Border(bottom: BorderSide(color: Colors.black12)),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))
        ]
      ),
      padding: EdgeInsets.symmetric(horizontal: padding, vertical: 25),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.pop(context),
            child: Row(
              children: [
                const Icon(Icons.arrow_back_ios_new, color: midnightEmerald, size: 20),
                const SizedBox(width: 25),
                Image.asset('assets/image/logoiapim.png', height: 70),
                const SizedBox(width: 15),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("IKA SMANSA BIG DATA", style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                    Text(widget.title.toUpperCase(), style: GoogleFonts.poppins(fontSize: 32, fontWeight: FontWeight.w900, color: deepBlack, height: 1.0)),
                  ],
                ),
              ],
            ),
          ),
          const Spacer(),
          Container(
            width: 350,
            height: 48,
            decoration: BoxDecoration(color: ivoryWhite, borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.black12)),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _searchController,
              onChanged: (v) {
                 if (_debounce?.isActive ?? false) _debounce!.cancel();
                 _debounce = Timer(const Duration(milliseconds: 600), () {
                   setState(() { _items.clear(); _page = 1; _hasMore = true; _searchQuery = v; });
                   _fetchNewsData();
                 });
              },
              decoration: const InputDecoration(
                hintText: "Cari arsip berita...",
                border: InputBorder.none,
                icon: Icon(Icons.search, size: 20, color: midnightEmerald)
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooterSponsors(double padding) {
    if (_footerSponsors.isEmpty) return const SizedBox(height: 100);
    return Container(
      color: ivoryWhite,
      padding: EdgeInsets.symmetric(vertical: 80, horizontal: padding),
      child: Column(
        children: [
          Text("TRUSTED PARTNERS", style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey, letterSpacing: 4, fontWeight: FontWeight.bold)),
          const SizedBox(height: 50),
          Wrap(
            spacing: 60, runSpacing: 30, alignment: WrapAlignment.center,
            children: _footerSponsors.map((s) => Opacity(opacity: 0.6, child: Image.network(s['logo_url'], height: 55, fit: BoxFit.contain))).toList(),
          ),
        ],
      ),
    );
  }
}