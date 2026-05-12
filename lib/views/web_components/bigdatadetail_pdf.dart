import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;

class BigDataDetailPdf extends StatefulWidget {
  final String title;
  final String hunterTag;

  const BigDataDetailPdf({super.key, required this.title, required this.hunterTag});

  @override
  State<BigDataDetailPdf> createState() => _BigDataDetailPdfState();
}

class _BigDataDetailPdfState extends State<BigDataDetailPdf> {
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
    _fetchPdfData();
    _fetchSponsors();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 600) {
        _fetchPdfData();
      }
    });
  }

  void _updateGroupedData() {
    Map<String, List<dynamic>> tempGroups = {};
    List<dynamic> noYearGroup = [];

    for (var item in _items) {
      Map<String, dynamic> meta = {};
      try {
        if (item['metadata'] != null) {
          meta = item['metadata'] is String ? jsonDecode(item['metadata']) : item['metadata'];
        }
      } catch (_) {}
      
      String? year = meta['tahun']?.toString();
      if (year == null || year.isEmpty || year == "null" || year == "0" || year == "-") {
        noYearGroup.add(item);
      } else {
        if (!tempGroups.containsKey(year)) tempGroups[year] = [];
        tempGroups[year]!.add(item);
      }
    }
    
    var sortedKeys = tempGroups.keys.toList()..sort((a, b) => b.compareTo(a));
    Map<String, List<dynamic>> finalMap = {for (var k in sortedKeys) k: tempGroups[k]!};
    if (noYearGroup.isNotEmpty) finalMap['ARSIP / TANPA TAHUN'] = noYearGroup;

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

  Future<void> _fetchPdfData() async {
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
    int crossAxisCount = screenWidth > 1400 ? 4 : (screenWidth > 1000 ? 3 : 2);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // HEADER TETAP (STICKY)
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
                      color: midnightEmerald.withOpacity(0.03),
                      border: const Border(left: BorderSide(color: midnightEmerald, width: 6)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.hub_rounded, color: midnightEmerald, size: 28),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Text(
                            "PERPUSTAKAAN DIGITAL PDF (Jurnal Ilmiah, Skripsi, Thesis, Disertasi dan tulisan ilmiah lainnya) yang berkaitan dengan IKA SMANSA yang berhasil dikumpulkan melalui Google Indexing, Deep Crawling dan Validasi AI (ARTIFICIAL INTELLIGENCE) - Hingga saat ini AI DEEP CRAWLING masih melakukan penelusuran untuk menemukan dan mencocokkan data pdf dengan pendekatan 75% kemungkinan memiliki keterkaitan dengan IKA SMANSA.",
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

                // GROUPED PDF ITEMS
                ..._groupedItems.entries.map((entry) {
                  return SliverMainAxisGroup(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.only(
                            left: sidePadding, 
                            right: sidePadding, 
                            top: 2, 
                            bottom: 8 
                          ),
                          child: Row(
                            children: [
                              Text(
                                entry.key.contains('ARSIP') ? entry.key : "RELEASE YEAR: ${entry.key}", 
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
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            mainAxisExtent: 80, 
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => _buildCompactColossalCard(entry.value[index]),
                            childCount: entry.value.length,
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 30)),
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

  Widget _buildCompactColossalCard(dynamic item) {
    Map<String, dynamic> meta = {};
    try {
      if (item['metadata'] != null) {
        meta = item['metadata'] is String ? jsonDecode(item['metadata']) : item['metadata'];
      }
    } catch (_) {}

    String judul = meta['judul'] ?? item['title'] ?? 'UNTITLED';
    String kampus = meta['kampus'] ?? 'IKA SMANSA REPOSITORY';
    String nama = meta['nama_lengkap'] ?? 'ANONIM';

    return InkWell(
      onTap: () => _launchURL(item['content_url']),
      child: Container(
        decoration: BoxDecoration(
          color: ivoryWhite,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.black.withOpacity(0.1)), 
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), 
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center, 
          children: [
            Text(
              judul.toUpperCase(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700, 
                fontSize: 10.5, 
                color: deepBlack, 
                height: 1.1 
              ),
            ),
            const SizedBox(height: 2), 
            Text(
              nama.toUpperCase(),
              style: GoogleFonts.poppins(
                fontSize: 10, 
                color: const Color.fromARGB(255, 41, 141, 2), 
                fontWeight: FontWeight.w700
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    kampus.toUpperCase(),
                    style: GoogleFonts.poppins(
                      fontSize: 9, 
                      color: const Color.fromARGB(255, 0, 80, 47), 
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2 
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(Icons.picture_as_pdf, size: 12, color: Colors.redAccent),
              ],
            )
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
                   _fetchPdfData();
                 });
              },
              decoration: const InputDecoration(
                hintText: "Cari ribuan dokumen AI...",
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