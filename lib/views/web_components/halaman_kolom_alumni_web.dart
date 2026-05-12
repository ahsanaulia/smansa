import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:ui_web' as ui;
import 'package:web/web.dart' as web;
import 'dart:html' as html;

import '../halaman_detail_karya.dart';

class HalamanKolomAlumniWeb extends StatefulWidget {
  final User? user;
  final VoidCallback onBack;
  final Function(int) onNavigate;

  const HalamanKolomAlumniWeb({
    super.key,
    this.user,
    required this.onBack,
    required this.onNavigate,
  });

  @override
  State<HalamanKolomAlumniWeb> createState() => _HalamanKolomAlumniWebState();
}

String _formatDate(String? isoDate) {
  if (isoDate == null || isoDate.isEmpty) return 'Tanggal tidak tersedia';

  final date = DateTime.tryParse(isoDate);
  if (date == null) return 'Tanggal tidak valid';

  final now = DateTime.now();
  final difference = now.difference(date);

  if (difference.inDays >= 365) {
    return '${(difference.inDays / 365).floor()} thn lalu';
  } else if (difference.inDays >= 30) {
    return '${(difference.inDays / 30).floor()} bln lalu';
  } else if (difference.inDays > 0) {
    return '${difference.inDays} hari lalu';
  } else if (difference.inHours > 0) {
    return '${difference.inHours} jam lalu';
  } else if (difference.inMinutes > 0) {
    return '${difference.inMinutes} menit lalu';
  } else {
    return 'Baru saja';
  }
}

class _HalamanKolomAlumniWebState extends State<HalamanKolomAlumniWeb> {
  final SupabaseClient supabase = Supabase.instance.client;
  bool _isLoading = true;
  List<Map<String, dynamic>> _allKarya = [];
  List<Map<String, dynamic>> _filteredKarya = [];
  List<Map<String, dynamic>> _leftKarya = [];
  List<Map<String, dynamic>> _rightKarya = [];
  List<Map<String, dynamic>> _sponsors = [];
  Map<String, dynamic>? _headlineKarya;
  List<String> _bottomCategories = [];

  String _leftCategoryLabel = "PILIHAN";
  String _rightCategoryLabel = "EDITORIAL";

  static const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);

  String? _selectedCategory;
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchData();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text.trim().toLowerCase();

      if (_searchQuery.isNotEmpty) {
        _isSearching = true;
        _selectedCategory =
            null; // keluar dari mode kategori jika ada pencarian
      } else {
        _isSearching = false;
      }

      _applyFilters();
    });
  }

  void _applyFilters() {
    if (_searchQuery.isEmpty) {
      _filteredKarya = _allKarya;
    } else {
      _filteredKarya = _allKarya.where((karya) {
        final judul = (karya['judul_saran'] ?? '').toString().toLowerCase();
        final deskripsi = (karya['deskripsi'] ?? '').toString().toLowerCase();
        final isi = (karya['isi_saran'] ?? '').toString().toLowerCase();

        // Tambahan: cari berdasarkan nama penulis
        final penulisNama = (karya['data_penulis']?['nama'] ?? '')
            .toString()
            .toLowerCase();

        return judul.contains(_searchQuery) ||
            deskripsi.contains(_searchQuery) ||
            isi.contains(_searchQuery) ||
            penulisNama.contains(_searchQuery);
      }).toList();
    }
  }

  Future<void> _fetchData() async {
    try {
      final resCat = await supabase
          .from('saran_categories')
          .select()
          .eq('is_active', true);
      final listCat = List<Map<String, dynamic>>.from(resCat);

      final p100Names = listCat
          .where((c) => c['priority'] == 100)
          .map((e) => e['name'].toString())
          .toList();
      final p0Names = listCat
          .where((c) => c['priority'] == 0)
          .map((e) => e['name'].toString())
          .toList();

      if (p100Names.isNotEmpty) _leftCategoryLabel = p100Names.first;
      if (p0Names.isNotEmpty) _rightCategoryLabel = p0Names.first;

      final resSaran = await supabase
          .from('saran_alumni')
          .select()
          .eq('is_active', true)
          .order('created_at', ascending: false);

      final resAlumni = await supabase.from('alumni').select('user_id, nama');
      final listSaran = List<Map<String, dynamic>>.from(resSaran);
      final listAlumni = List<Map<String, dynamic>>.from(resAlumni);

      final resSponsors = await supabase
          .from('app_sponsors')
          .select()
          .eq('is_active', true)
          .order('priority', ascending: true);

      final sponsorsData = List<Map<String, dynamic>>.from(resSponsors);

      List<Map<String, dynamic>> data = listSaran
          .where((item) {
            final kat = item['kategori']?.toString().toLowerCase() ?? "";
            return kat != 'saran' &&
                (item['is_approved'] == true || item['is_approved'] == null);
          })
          .map((saran) {
            final pen = listAlumni.firstWhere(
              (a) => a['user_id'].toString() == saran['alumni_id'].toString(),
              orElse: () => {},
            );
            return {...saran, 'data_penulis': pen.isNotEmpty ? pen : null};
          })
          .toList();

      if (mounted) {
        setState(() {
          _allKarya = data;
          _filteredKarya = data;

          _sponsors = sponsorsData;
          _isLoading = false;

          final List<Map<String, dynamic>> headlineCandidates = data
              .where((k) => k['is_headline'] == true)
              .toList();
          _headlineKarya = headlineCandidates.isNotEmpty
              ? headlineCandidates.first
              : (data.isNotEmpty ? data.first : null);

          _leftKarya = data
              .where((k) => p100Names.contains(k['kategori']))
              .toList();
          _rightKarya = data
              .where((k) => p0Names.contains(k['kategori']))
              .toList();

          final otherCats = data
              .map((e) => e['kategori'].toString())
              .toSet()
              .where((c) => !p100Names.contains(c) && !p0Names.contains(c))
              .toList();

          _bottomCategories = [...otherCats, ...p100Names, ...p0Names];
          _isLoading = false;
          _sponsors = sponsorsData;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _viewAllCategory(String category) {
    setState(() {
      _selectedCategory = category;
      _searchController.clear(); // Reset search saat masuk view all
      _isSearching = false;
    });
  }

  void _resetView() {
    setState(() {
      _selectedCategory = null;
      _isSearching = false;
      _searchController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_allKarya.isEmpty) {
      return const Scaffold(body: Center(child: Text("Data tidak ditemukan.")));
    }

    final double screenHeight = MediaQuery.of(context).size.height;
    final double heroSectionHeight = screenHeight - 80;

    return Scaffold(
      backgroundColor: const Color(0xFFFDFDFB),
      body: Column(
        children: [
          _buildWebHeader(),
          Expanded(
            child: CustomScrollView(
              slivers: [
                if (_isSearching) ...[
                  // MODE HASIL PENCARIAN
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 80,
                        vertical: 40,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _searchQuery.isEmpty
                                    ? "Hasil Pencarian"
                                    : "Hasil Pencarian: \"${_searchController.text}\"",
                                style: GoogleFonts.poppins(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: midnightEmerald,
                                ),
                              ),
                              TextButton(
                                onPressed: _resetView,
                                child: Text(
                                  "Kembali ke Semua",
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    color: midnightEmerald,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 32),
                          if (_filteredKarya.isEmpty)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 60),
                                child: Text(
                                  "Tidak ditemukan hasil yang sesuai.",
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                            )
                          else
                            ..._filteredKarya.map(
                              (item) => Padding(
                                padding: const EdgeInsets.only(bottom: 30),
                                child: _buildSmallHorizontalCard(item),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ] else if (_selectedCategory != null) ...[
                  // MODE VIEW ALL KATEGORI
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 80,
                        vertical: 40,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _selectedCategory!.toUpperCase(),
                                style: GoogleFonts.poppins(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: midnightEmerald,
                                ),
                              ),
                              TextButton(
                                onPressed: _resetView,
                                child: Text(
                                  "Kembali ke Semua",
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    color: midnightEmerald,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 25),
                          ..._getCategoryItems(_selectedCategory!)
                              .map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 30),
                                  child: _buildSmallHorizontalCard(item),
                                ),
                              )
                              .toList(),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  // MODE NORMAL (default)
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: heroSectionHeight,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildSideColumn(
                            _leftCategoryLabel,
                            _leftKarya,
                            400,
                            true,
                          ),
                          Expanded(child: _buildMainHeroArea()),
                          _buildSideColumn(
                            _rightCategoryLabel,
                            _rightKarya,
                            420,
                            false,
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) =>
                          _buildCategorySection(_bottomCategories[index]),
                      childCount: _bottomCategories.length,
                    ),
                  ),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 50)),
              ],
            ),
          ),
          _buildFooterSponsors(),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _getCategoryItems(String category) {
    return _filteredKarya.where((k) => k['kategori'] == category).toList();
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
                const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: midnightEmerald,
                  size: 20,
                ),
                const SizedBox(width: 25),
                Image.asset(
                  'assets/image/logoiapim.png',
                  height: 90,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.broken_image,
                    size: 70,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(width: 15),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "KOLOM KARYA ALUMNI",
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                    Text(
                      "IKA SMANSA",
                      style: GoogleFonts.poppins(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color:
                            midnightEmerald, // atau gunakan Colors.black jika ingin deepBlack
                        height: 1.0,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Spacer(),
          SizedBox(
            width: 300,
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Cari judul, deskripsi, atau nama penulis...",
                hintStyle: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.black12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.black12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: midnightEmerald, width: 2),
                ),
                prefixIcon: Icon(Icons.search, color: midnightEmerald),
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSideColumn(
    String title,
    List<Map<String, dynamic>> items,
    double w,
    bool isLeft,
  ) {
    if (items.isEmpty) return SizedBox(width: w);
    final item = items.first;

    return Container(
      width: w,
      decoration: BoxDecoration(
        border: Border(
          right: isLeft
              ? const BorderSide(color: Colors.black12)
              : BorderSide.none,
          left: !isLeft
              ? const BorderSide(color: Colors.black12)
              : BorderSide.none,
        ),
      ),
      padding: const EdgeInsets.all(25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w900,
              color: midnightEmerald,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => HalamanDetailKarya(item: item),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        MediaHelper.getThumbnail(item['picture_url'] ?? ""),
                        fit: BoxFit.cover,
                        height: 200,
                        width: double.infinity,
                      ),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      item['judul_saran'] ?? "",
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          item['data_penulis']?['nama'] ?? 'Alumni',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '·',
                          style: TextStyle(color: Colors.black38, fontSize: 13),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _formatDate(item['created_at']),
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item['deskripsi'] ?? item['isi_saran'] ?? "",
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: Colors.black87,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainHeroArea() {
    if (_headlineKarya == null) return const SizedBox();
    final item = _headlineKarya!;

    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => HalamanDetailKarya(item: item)),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 1200,
                  maxHeight: 400,
                ),
                child: _buildResponsiveMedia(
                  item['picture_url'] ?? "",
                  isMainHero: true,
                ),
              ),
            ),
            const SizedBox(height: 30),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  color: midnightEmerald,
                  child: Text(
                    "HEADLINE",
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  item['kategori']?.toUpperCase() ?? "",
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black45,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Text(
              item['judul_saran'] ?? "",
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                height: 1.1,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  item['data_penulis']?['nama'] ?? 'Alumni',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '·',
                  style: TextStyle(color: Colors.black38, fontSize: 14),
                ),
                const SizedBox(width: 8),
                Text(
                  _formatDate(item['created_at']),
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Text(
              item['deskripsi'] ?? item['isi_saran'] ?? "",
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 15,
                color: Colors.black54,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Text(
                  "BACA SELENGKAPNYA",
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: midnightEmerald,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: midnightEmerald,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategorySection(String category) {
    final list = _getCategoryItems(category);
    if (list.isEmpty) return const SizedBox();

    // Ambil 8 item untuk list (skip 1 untuk hero)
    final smallCardItems = list.skip(1).take(8).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 80, vertical: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                category.toUpperCase(),
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: midnightEmerald,
                ),
              ),
              TextButton(
                onPressed: () => _viewAllCategory(category),
                child: Text(
                  "View All",
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: midnightEmerald,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero kategori (1/3 lebar, centered)
              Expanded(
                flex: 1,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: list.isNotEmpty
                        ? _buildCategoryHero(list.first)
                        : const SizedBox(),
                  ),
                ),
              ),

              const SizedBox(width: 40),

              // List small card (2/3 lebar, 2 kolom x 4 baris)
              Expanded(
                flex: 2,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Kolom kiri (4 item)
                    Expanded(
                      child: Column(
                        children: smallCardItems
                            .asMap()
                            .entries
                            .where((entry) => entry.key < 4) // Item 0, 1, 2, 3
                            .map(
                              (entry) => _buildSmallHorizontalCard(entry.value),
                            )
                            .toList(),
                      ),
                    ),

                    const SizedBox(width: 20), // Jarak antar kolom
                    // Kolom kanan (4 item)
                    Expanded(
                      child: Column(
                        children: smallCardItems
                            .asMap()
                            .entries
                            .where(
                              (entry) => entry.key >= 4 && entry.key < 8,
                            ) // Item 4, 5, 6, 7
                            .map(
                              (entry) => _buildSmallHorizontalCard(entry.value),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const Divider(height: 100, color: Colors.black12),
        ],
      ),
    );
  }

  Widget _buildCategoryHero(Map<String, dynamic> item) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => HalamanDetailKarya(item: item)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ← Bagian gambar yang diperkecil
          ConstrainedBox(
            constraints: const BoxConstraints(
              maxHeight:
                  350, // ← sesuaikan nilai ini (200-260 px biasanya pas ~60%)
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: _buildResponsiveMedia(
                item['picture_url'] ?? "",
                isMainHero: false,
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text(
            item['judul_saran'] ?? "",
            style: GoogleFonts.poppins(
              fontSize:
                  20, // sedikit dikurangi agar seimbang dengan gambar lebih kecil
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),

          Row(
            children: [
              Text(
                item['data_penulis']?['nama'] ?? 'Alumni',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: Colors.black54,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 8),
              Text('·', style: TextStyle(color: Colors.black38, fontSize: 13)),
              const SizedBox(width: 8),
              Text(
                _formatDate(item['created_at']),
                style: GoogleFonts.poppins(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
          const SizedBox(height: 8),

          Text(
            item['deskripsi'] ?? "",
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: Colors.black54,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallHorizontalCard(Map<String, dynamic> item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 30),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => HalamanDetailKarya(item: item),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                MediaHelper.getThumbnail(item['picture_url'] ?? ""),
                height: 100,
                width: 150,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['judul_saran'] ?? "",
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        item['data_penulis']?['nama'] ?? 'Anonim',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '·',
                        style: TextStyle(color: Colors.black38, fontSize: 12),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _formatDate(item['created_at']),
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResponsiveMedia(String url, {required bool isMainHero}) {
    final videoId = MediaHelper.getYoutubeId(url);
    double aspect = 16 / 9;

    if (videoId != null) {
      final String viewId = 'yt-player-$videoId-${url.hashCode}';
      // ignore: undefined_prefixed_name
      ui.platformViewRegistry.registerViewFactory(viewId, (int id) {
        return web.HTMLIFrameElement()
          ..src = 'https://www.youtube.com/embed/$videoId?rel=0&enablejsapi=1'
          ..style.border = 'none'
          ..allowFullscreen = true;
      });
      return AspectRatio(
        aspectRatio: aspect,
        child: ClipRRect(
          key: ValueKey(viewId),
          borderRadius: BorderRadius.circular(12),
          child: HtmlElementView(viewType: viewId),
        ),
      );
    }

    return AspectRatio(
      aspectRatio: aspect,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            color: Colors.grey[200],
            child: const Icon(Icons.broken_image),
          ),
        ),
      ),
    );
  }

  Widget _buildFooterSponsors() {
    if (_sponsors.isEmpty) return const SizedBox.shrink();

    return Container(
      color: const Color(0xFFFFFFF5), // ivoryWhite
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 40),
      child: Column(
        children: [
          Text(
            "TRUSTED PARTNERS",
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: Colors.grey[600],
              letterSpacing: 4,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 30,
            runSpacing: 20,
            alignment: WrapAlignment.center,
            children: _sponsors.map((sponsor) {
              final logoUrl = sponsor['logo_url'] as String?;
              final linkUrl = sponsor['link_url'] as String?;

              Widget logoWidget = Opacity(
                opacity: 0.7,
                child: logoUrl != null && logoUrl.isNotEmpty
                    ? Image.network(
                        logoUrl,
                        height: 45,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.broken_image,
                          size: 45,
                          color: Colors.grey,
                        ),
                      )
                    : const SizedBox(height: 45, width: 120),
              );

              // Jika ada link_url yang valid, jadikan clickable (hanya di web)
              if (linkUrl != null && linkUrl.isNotEmpty) {
                final uri = Uri.tryParse(linkUrl);
                if (uri != null && uri.hasScheme) {
                  logoWidget = InkWell(
                    onTap: () {
                      html.window.open(linkUrl, '_blank');
                    },
                    child: logoWidget,
                  );
                }
              }

              return logoWidget;
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class MediaHelper {
  static String? getYoutubeId(String url) {
    final regex = RegExp(
      r'^.*((youtu.be\/)|(v\/)|(\/u\/\w\/)|(embed\/)|(watch\?))\??v?=?([^#&?]*).*',
    );
    final match = regex.firstMatch(url);
    return (match != null && match.group(7)!.length == 11)
        ? match.group(7)
        : null;
  }

  static String getThumbnail(String url) {
    final id = getYoutubeId(url);
    return id != null ? "https://img.youtube.com/vi/$id/0.jpg" : url;
  }
}
