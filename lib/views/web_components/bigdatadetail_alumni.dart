import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;

class BigDataDetailAlumni extends StatefulWidget {
  final String title;
  final String hunterTag;

  const BigDataDetailAlumni({super.key, required this.title, required this.hunterTag});

  @override
  State<BigDataDetailAlumni> createState() => _BigDataDetailAlumniState();
}

class _BigDataDetailAlumniState extends State<BigDataDetailAlumni> {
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
  static const Color textSharp = Color(0xFF333333);

  @override
  void initState() {
    super.initState();
    _fetchAlumniData();
    _fetchSponsors();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 600) {
        _fetchAlumniData();
      }
    });
  }

  void _updateGroupedData() {
    Map<String, List<dynamic>> tempGroups = {};
    List<dynamic> othersGroup = [];

    for (var item in _items) {
      Map<String, dynamic> meta = {};
      try {
        if (item['metadata'] != null) {
          meta = item['metadata'] is String ? jsonDecode(item['metadata']) : item['metadata'];
        }
      } catch (_) {}

      var subjek = meta['subjek_utama'] ?? {};
      String klasifikasi = (subjek['klasifikasi'] ?? "PROFIL PROFESIONAL").toString().toUpperCase();

      if (klasifikasi == "TIDAK ADA" || klasifikasi.isEmpty) {
        othersGroup.add(item);
      } else {
        if (!tempGroups.containsKey(klasifikasi)) tempGroups[klasifikasi] = [];
        tempGroups[klasifikasi]!.add(item);
      }
    }

    var sortedKeys = tempGroups.keys.toList()..sort();
    Map<String, List<dynamic>> finalMap = {for (var k in sortedKeys) k: tempGroups[k]!};
    if (othersGroup.isNotEmpty) finalMap['PROFIL LAINNYA'] = othersGroup;

    setState(() => _groupedItems = finalMap);
  }

  void _showDeepInsight(BuildContext context, Map<String, dynamic> metadata) {
    var subjek = metadata['subjek_utama'] ?? {};
    var jaringan = (metadata['jaringan_entitas_lain'] as List? ?? []);
    var pendidikan = (metadata['riwayat_pendidikan_detil'] ?? metadata['pendidikan']) as List? ?? [];

    showDialog(
      context: context,
      builder: (context) => Theme(
        data: Theme.of(context).copyWith(
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
        ),
        child: Center(
          child: Container(
            width: 450,
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.7,
            ),
            margin: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15), 
                  blurRadius: 15, 
                  offset: const Offset(0, 5)
                )
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: const BoxDecoration(
                    color: midnightEmerald,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.hub_outlined, color: Colors.white, size: 16),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          subjek['nama_lengkap']?.toString().toUpperCase() ?? "DATA INSIGHT",
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w700, 
                            fontSize: 11, 
                            color: Colors.white,
                            decoration: TextDecoration.none,
                          )
                        ),
                      ),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () => Navigator.pop(context), 
                        icon: const Icon(Icons.close, size: 18, color: Colors.white),
                      )
                    ],
                  ),
                ),
                Flexible(
                  child: Material(
                    color: Colors.transparent,
                    child: ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(16),
                      children: [
                        _sectionLabel("Jejaring Relasi Terdeteksi"),
                        const SizedBox(height: 8),
                        if (jaringan.isNotEmpty)
                          ...jaringan.take(10).map((node) => _compactRow(
                            node['nama_tokoh_lain'] ?? "-", 
                            "${node['peran_sosial'] ?? ''} • ${node['hubungan_dengan_subjek'] ?? ''}"
                          ))
                        else
                          _noData(),
                        const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider(height: 1)),
                        _sectionLabel("Informasi Pendidikan"),
                        const SizedBox(height: 8),
                        if (pendidikan.isNotEmpty)
                          ...pendidikan.map((edu) => _compactRow(
                            edu['institusi'] ?? "-", 
                            "${edu['jenjang'] ?? ''} (${edu['tahun'] ?? ''})"
                          ))
                        else
                          _noData(),
                      ],
                    ),
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: ivoryWhite, 
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(12))
                  ),
                  child: Text(
                    "BIG DATA ENGINE V1.0", 
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 8, 
                      color: Colors.grey[600], 
                      fontWeight: FontWeight.bold,
                      backgroundColor: Colors.transparent,
                    )
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String t) => Text(t.toUpperCase(), style: GoogleFonts.poppins(fontSize: 9, fontWeight: FontWeight.w900, color: midnightEmerald, letterSpacing: 0.5));
  
  Widget _compactRow(String title, String sub) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: deepBlack)),
        Text(sub, style: TextStyle(fontSize: 9, color: Colors.grey[700])),
      ],
    ),
  );

  Widget _noData() => const Text("Data metadata tidak ditemukan", style: TextStyle(fontSize: 10, color: Colors.grey, fontStyle: FontStyle.italic));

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

  Future<void> _fetchAlumniData() async {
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
                SliverToBoxAdapter(child: _buildInfoBanner(sidePadding)),
                ..._groupedItems.entries.map((entry) {
                  return SliverMainAxisGroup(
                    slivers: [
                      _buildSectionHeader(entry.key, sidePadding),
                      SliverPadding(
                        padding: EdgeInsets.symmetric(horizontal: sidePadding),
                        sliver: SliverGrid(
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                            mainAxisExtent: 100,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => _buildAlumniColossalCard(entry.value[index]),
                            childCount: entry.value.length,
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 30)),
                    ],
                  );
                }).toList(),
                if (_isLoading) const SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: midnightEmerald)))),
                SliverToBoxAdapter(child: _buildFooterSponsors(sidePadding)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBanner(double padding) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: padding, vertical: 10),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: midnightEmerald.withOpacity(0.03), border: const Border(left: BorderSide(color: midnightEmerald, width: 6))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.psychology_outlined, color: midnightEmerald, size: 28),
          const SizedBox(width: 15),
          Expanded(child: Text("DATABASE TOKOH & ALUMNI yang dikumpulkan melalui Deep Mining AI. Sistem melakukan validasi silang keterkaitan subjek dengan IKA SMANSA.", style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: deepBlack, height: 1.5))),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String key, double padding) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.only(left: padding, right: padding, top: 10, bottom: 5),
        child: Row(
          children: [
            Text(key, style: GoogleFonts.poppins(fontWeight: FontWeight.w900, fontSize: 16, color: midnightEmerald)),
            const SizedBox(width: 15),
            const Expanded(child: Divider(thickness: 1, color: Colors.black12)),
          ],
        ),
      ),
    );
  }

  Widget _buildAlumniColossalCard(dynamic item) {
    Map<String, dynamic> metadata = {};
    try {
      if (item['metadata'] != null) {
        metadata = (item['metadata'] is String) ? jsonDecode(item['metadata']) : item['metadata'];
      }
    } catch (_) {}

    var subjekUtama = metadata['subjek_utama'] ?? {};
    String nama = (subjekUtama['nama_lengkap'] ?? metadata['nama_lengkap'] ?? item['title'] ?? 'ALUMNI').toString().toUpperCase();
    String deskripsi = (subjekUtama['deskripsi_pendek'] ?? "").toString();
    bool isVerified = (subjekUtama['ring_hierarki'] ?? "").toString().toLowerCase().contains("alumni");
    
    String contentUrl = item['content_url'] ?? '';
    String domainOnly = "";
    if (contentUrl.isNotEmpty) {
      try { domainOnly = Uri.parse(contentUrl).host; } catch (_) {}
    }
    String proxyLogoUrl = "https://images.weserv.nl/?url=https://icons.duckduckgo.com/ip3/$domainOnly.ico";

    return Stack(
      children: [
        InkWell(
          onTap: () => _launchURL(item['content_url']),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: isVerified ? midnightEmerald.withOpacity(0.3) : Colors.black.withOpacity(0.1)),
            ),
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.black12, width: 0.5),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Image.network(
                      proxyLogoUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => CircleAvatar(
                        radius: 18, 
                        backgroundColor: isVerified ? midnightEmerald : const Color(0xFF455A64), 
                        child: Icon(isVerified ? Icons.school : Icons.person, size: 16, color: Colors.white)
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 12, color: const Color.fromARGB(255, 12, 12, 12))),
                      Text(isVerified ? "ALUMNI IMMIM" : "AFILIASI", style: GoogleFonts.poppins(fontSize: 11, color: isVerified ? midnightEmerald : Colors.grey, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(deskripsi.isNotEmpty ? deskripsi : "Data tervalidasi AI...", maxLines: 2, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontSize: 10, color: const Color.fromARGB(255, 29, 29, 29), height: 1.1)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          bottom: 5, right: 5,
          child: InkWell(
            onTap: () => _showDeepInsight(context, metadata),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: midnightEmerald.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
              child: const Icon(Icons.hub, size: 14, color: midnightEmerald),
            ),
          ),
        )
      ],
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
      padding: EdgeInsets.symmetric(horizontal: padding, vertical: 20),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.pop(context),
            child: Row(
              children: [
                const Icon(Icons.arrow_back_ios_new, color: midnightEmerald, size: 18),
                const SizedBox(width: 20),
                Image.asset('assets/image/logoiapim.png', height: 100, errorBuilder: (c, e, s) => const Icon(Icons.broken_image)),
                const SizedBox(width: 15),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("IKA SMANSA BIG DATA", style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
                    Text(widget.title.toUpperCase(), style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.w900, color: deepBlack, height: 1.0)),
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
      width: 300, height: 40,
      decoration: BoxDecoration(color: ivoryWhite, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.black12)),
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: TextField(
        controller: _searchController,
        onChanged: (v) {
          if (_debounce?.isActive ?? false) _debounce!.cancel();
          _debounce = Timer(const Duration(milliseconds: 600), () {
            setState(() { _items.clear(); _page = 1; _hasMore = true; _searchQuery = v; });
            _fetchAlumniData();
          });
        },
        decoration: const InputDecoration(hintText: "Cari tokoh/person...", border: InputBorder.none, icon: Icon(Icons.search, size: 18, color: midnightEmerald)),
      ),
    );
  }

  Widget _buildFooterSponsors(double padding) {
    if (_footerSponsors.isEmpty) return const SizedBox(height: 60);
    return Container(
      color: ivoryWhite,
      padding: EdgeInsets.symmetric(vertical: 50, horizontal: padding),
      child: Wrap(
        spacing: 40, runSpacing: 20, alignment: WrapAlignment.center,
        children: _footerSponsors.map((s) => Opacity(opacity: 0.5, child: Image.network(s['logo_url'], height: 40, fit: BoxFit.contain, errorBuilder: (c, e, s) => const SizedBox()))).toList(),
      ),
    );
  }
}