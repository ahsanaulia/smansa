import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:ui_web' as ui;
import 'package:web/web.dart' as web;
import 'halaman_detail_karya.dart';

class HalamanKolomAlumni extends StatefulWidget {
  final User? user;
  final VoidCallback? onBack;
  final bool isActive; 

  const HalamanKolomAlumni({
    super.key, 
    this.user, 
    this.onBack,
    this.isActive = true,
  });

  @override
  State<HalamanKolomAlumni> createState() => _HalamanKolomAlumniState();
}

class _HalamanKolomAlumniState extends State<HalamanKolomAlumni> {
  final SupabaseClient supabase = Supabase.instance.client;
  bool _isLoading = true;
  bool _isPageVisible = true; 
  
  List<Map<String, dynamic>> _allKarya = [];
  String _selectedCategory = "Semua";
  String _searchQuery = "";

  static const Color darkGreenIAPIM = Color.fromARGB(255, 9, 26, 11);
  static const Color brushedGold = Color(0xFFD4AF37);

  final List<String> _categories = ["Semua", "Opini", "Essai", "Jurnal Ilmiah", "Karya Sastra"];

  @override
  void initState() {
    super.initState();
    _fetchKarya();
  }

  Future<void> _fetchKarya() async {
    try {
      if (!mounted) return;
      setState(() => _isLoading = true);
      
      final resSaran = await supabase
          .from('saran_alumni')
          .select()
          .eq('is_active', true)
          .order('created_at', ascending: false);

      final resAlumni = await supabase.from('alumni').select('user_id, nama, gelar, angkatan');

      final List<Map<String, dynamic>> listSaran = List<Map<String, dynamic>>.from(resSaran);
      final List<Map<String, dynamic>> listAlumni = List<Map<String, dynamic>>.from(resAlumni);

      List<Map<String, dynamic>> data = listSaran.map((saran) {
        final matchingAlumni = listAlumni.firstWhere(
          (alumni) => alumni['user_id'].toString() == saran['alumni_id'].toString(),
          orElse: () => {},
        );
        return {...saran, 'data_penulis': matchingAlumni.isNotEmpty ? matchingAlumni : null};
      }).where((item) => item['kategori']?.toString().toLowerCase() != 'saran').toList();

      if (mounted) {
        setState(() {
          _allKarya = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String? _getYoutubeId(String? url) {
    if (url == null || url.isEmpty) return null;
    final regex = RegExp(r'^.*((youtu.be\/)|(v\/)|(\/u\/\w\/)|(embed\/)|(watch\?))\??v?=?([^#&?]*).*');
    final match = regex.firstMatch(url);
    return (match != null && match.group(7)!.length == 11) ? match.group(7) : null;
  }

  void _registerHeroVideo(String id, String videoId, bool canShow) {
    if (kIsWeb) {
      final String viewType = 'yt-karya-$id-${canShow ? "active" : "blank"}';
      // ignore: undefined_prefixed_name
      ui.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
        final element = web.HTMLIFrameElement()
          ..src = canShow 
              ? "https://www.youtube.com/embed/$videoId?autoplay=1&mute=1&loop=1&playlist=$videoId" 
              : "about:blank"
          ..style.border = 'none'
          ..width = '100%'
          ..height = '100%'
          ..allow = "autoplay; encrypted-media"; 
        return element;
      });
    }
  }

  void _stopVideoAndNavigate(Map<String, dynamic> item) {
    setState(() => _isPageVisible = false);
    Future.delayed(const Duration(milliseconds: 100), () {
      if (!mounted) return;
      Navigator.push(
        context, 
        MaterialPageRoute(builder: (_) => HalamanDetailKarya(item: item))
      ).then((_) {
        if (mounted) setState(() => _isPageVisible = true);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    bool canShowVideo = _isPageVisible && widget.isActive;
    Map<String, dynamic>? heroKarya = _allKarya.isNotEmpty ? _allKarya.first : null;

    return Scaffold(
      backgroundColor: darkGreenIAPIM,
      body: CustomScrollView(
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
            _buildFilteredList()
          else
            _buildHomeMode(heroKarya, canShowVideo),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      floating: true, 
      pinned: true, 
      backgroundColor: darkGreenIAPIM, 
      elevation: 0,
      automaticallyImplyLeading: false, // Menghapus back button otomatis
      centerTitle: true,
      title: Text(
        "KOLOM ALUMNI", 
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w800, 
          fontSize: 16, 
          color: brushedGold
        )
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
          hintText: "Cari tulisan alumni...",
          hintStyle: const TextStyle(color: Colors.white24, fontSize: 14),
          prefixIcon: const Icon(Icons.search, color: brushedGold),
          filled: true, 
          fillColor: Colors.white.withOpacity(0.05),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }

  Widget _buildCategoryGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3, mainAxisExtent: 35, crossAxisSpacing: 8, mainAxisSpacing: 8,
        ),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          bool isSel = _selectedCategory == _categories[index];
          return InkWell(
            onTap: () => setState(() => _selectedCategory = _categories[index]),
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSel ? brushedGold : Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _categories[index], 
                style: GoogleFonts.poppins(
                  color: isSel ? darkGreenIAPIM : Colors.white70, 
                  fontSize: 11, 
                  fontWeight: isSel ? FontWeight.bold : FontWeight.normal
                )
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHomeMode(Map<String, dynamic>? hero, bool canShowVideo) {
    return SliverList(
      delegate: SliverChildListDelegate([
        if (hero != null) _buildHeroCard(hero, canShowVideo),
        const Padding(
          padding: EdgeInsets.fromLTRB(15, 20, 15, 10),
          child: Text(
            "KARYA TERBARU", 
            style: TextStyle(
              color: Colors.white38, 
              fontSize: 11, 
              letterSpacing: 1.2, 
              fontWeight: FontWeight.bold
            )
          ),
        ),
        ..._allKarya.skip(1).map((k) => _buildStandardCard(k)).toList(),
        const SizedBox(height: 50),
      ]),
    );
  }

  Widget _buildHeroCard(Map<String, dynamic> item, bool canShowVideo) {
    final vId = _getYoutubeId(item['picture_url']);
    final viewType = 'yt-karya-${item['id']}-${canShowVideo ? "active" : "blank"}';
    
    if (vId != null) _registerHeroVideo(item['id'].toString(), vId, canShowVideo);

    return Container(
      margin: const EdgeInsets.all(15),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: () => _stopVideoAndNavigate(item),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: (vId != null)
                  ? HtmlElementView(
                      key: ValueKey('$viewType-${item['id']}'),
                      viewType: viewType,
                    )
                  : Image.network(
                      _getThumb(item['picture_url']), 
                      fit: BoxFit.cover, 
                      errorBuilder: (_, __, ___) => Container(color: Colors.black26),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item['kategori']?.toUpperCase() ?? "KARYA", style: const TextStyle(color: brushedGold, fontSize: 10, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 5),
                  Text(item['judul_saran'] ?? "Tanpa Judul", style: GoogleFonts.poppins(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.person_outline, color: Colors.white38, size: 14),
                      const SizedBox(width: 5),
                      Text(item['data_penulis']?['nama'] ?? "Alumni", style: const TextStyle(color: Colors.white38, fontSize: 12)),
                    ],
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildStandardCard(Map<String, dynamic> item) {
    return InkWell(
      onTap: () => _stopVideoAndNavigate(item),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.03)))),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                _getThumb(item['picture_url']),
                width: 100, height: 70, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(width: 100, height: 70, color: Colors.white10),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item['kategori'] ?? "", style: const TextStyle(color: brushedGold, fontSize: 9, fontWeight: FontWeight.bold)),
                  Text(item['judul_saran'] ?? "Tanpa Judul", maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(item['data_penulis']?['nama'] ?? "Alumni", style: const TextStyle(color: Colors.white38, fontSize: 11)),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildFilteredList() {
    final filtered = _allKarya.where((k) {
      final matchCat = _selectedCategory == "Semua" || k['kategori'] == _selectedCategory;
      final matchSearch = (k['judul_saran'] ?? "").toLowerCase().contains(_searchQuery.toLowerCase());
      return matchCat && matchSearch;
    }).toList();

    return SliverPadding(
      padding: const EdgeInsets.all(15),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((c, i) => _buildStandardCard(filtered[i]), childCount: filtered.length),
      ),
    );
  }

  String _getThumb(String? url) {
    if (url == null) return "";
    final id = _getYoutubeId(url);
    return id != null ? "https://img.youtube.com/vi/$id/0.jpg" : url;
  }
}