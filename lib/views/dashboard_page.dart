import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
// import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

import '../models/alumni_model.dart';
import 'alumni_detail_page.dart';
import 'login_page.dart';

class DashboardPage extends StatefulWidget {
  final User? user;
  final VoidCallback? onLogoutSuccess;
  final VoidCallback? onBack;

  const DashboardPage({
    super.key,
    this.user,
    this.onLogoutSuccess,
    this.onBack,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = true;
  List<Alumni> _allAlumni = [];
  List<Alumni> _filteredAlumni = [];

  final _searchController = TextEditingController();
  String _selectedProfesi = "Semua";

  // Warna premium IAPIM
  static const Color deepEmerald = Color(0xFF064439);
  static const Color emeraldAccent = Color(0xFF0A6B5A);
  static const Color royalGold = Color(0xFFC5A059);
  static const Color warmCream = Color(0xFFF9F8F4);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color shadowColor = Color(0x1A000000);

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_runFilter);
    _fetchAlumniData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchAlumniData() async {
    try {
      final data = await _supabase
          .from('alumni')
          .select()
          // Tambahkan filter di bawah ini
          .eq('status', 'Approved') 
          .or('alumni_state.eq.yes,alumni_state.eq.Yes') 
          // Akhir filter
          .order('angkatan', ascending: true)
          .order('nomor_alumni', ascending: true);

      final list = (data as List).map((e) => Alumni.fromMap(e)).toList();

      if (mounted) {
        setState(() {
          _allAlumni = list;
          _filteredAlumni = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _runFilter() {
  final query = _searchController.text.toLowerCase().trim();

  setState(() {
    _filteredAlumni = _allAlumni.where((alumni) {
      // 1. Logika Pencarian Luas (Omnisearch)
      final matchesSearch = query.isEmpty || 
          (alumni.nama?.toLowerCase().contains(query) ?? false) ||
          (alumni.panggilan?.toLowerCase().contains(query) ?? false) ||
          (alumni.nomorAlumni?.toLowerCase().contains(query) ?? false) || // Sesuai kolom di tabel
          (alumni.angkatan?.toString().contains(query) ?? false) ||
          (alumni.profesi?.toLowerCase().contains(query) ?? false) ||
          (alumni.hobi?.toLowerCase().contains(query) ?? false) ||
          (alumni.alamat?.toLowerCase().contains(query) ?? false) ||
          (alumni.kota?.toLowerCase().contains(query) ?? false) ||
          (alumni.negara?.toLowerCase().contains(query) ?? false) ||
          (alumni.minatInterest?.toLowerCase().contains(query) ?? false) ||
          (alumni.lembaga?.toLowerCase().contains(query) ?? false);

      // 2. Logika Filter Profesi (Drop Down)
      final matchesProfesi = _selectedProfesi == "Semua" ||
          alumni.kategoriprofesi == _selectedProfesi;

      return matchesSearch && matchesProfesi;
    }).toList();
  });
}

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isWide = size.width > 1100;
    final isTablet = size.width > 600 && size.width <= 1100;

    return Scaffold(
      backgroundColor: warmCream,
      appBar: _buildModernAppBar(isWide),
      body: _isLoading
          ? _buildShimmerLoading()
          : RefreshIndicator(
              onRefresh: _fetchAlumniData,
              color: deepEmerald,
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _buildHeroSection(size)),
                  SliverToBoxAdapter(child: _buildFilterSection(size)),
                  SliverPadding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isWide
                          ? 32
                          : isTablet
                          ? 20
                          : 12, // dikurangi agar tidak terlalu dempet & memanfaatkan lebar layar
                      vertical: 24,
                    ),
                    sliver: isWide
                        ? _buildDesktopDataTable()
                        : _buildMobileCardList(),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 80)),
                ],
              ),
            ),
    );
  }

  PreferredSizeWidget _buildModernAppBar(bool isWide) {
    return PreferredSize(
      preferredSize: const Size.fromHeight(80),
      child: AppBar(
        backgroundColor: surfaceWhite,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [surfaceWhite, warmCream.withValues(alpha: 0.7)],
            ),
          ),
        ),
        leadingWidth: isWide ? 180 : 100,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Row(
            children: [
              IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: deepEmerald,
                ),
                onPressed: widget.onBack ?? () => Navigator.pop(context),
              ),
              if (isWide) ...[
                const SizedBox(width: 12),
                Image.asset('assets/image/logoiapim.png', height: 42),
              ],
            ],
          ),
        ),
        title: isWide
            ? null
            : Image.asset('assets/image/logoiapim.png', height: 38),
        centerTitle: !isWide,
        actions: [
          if (widget.user != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: IconButton(
                icon: Icon(Icons.logout_rounded, color: deepEmerald),
                tooltip: "Logout",
                onPressed: widget.onLogoutSuccess,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeroSection(Size size) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, 32, 24, 32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            deepEmerald.withValues(alpha: 0.06),
            emeraldAccent.withValues(alpha: 0.04),
          ],
        ),
      ),
      child: Column(
        children: [
          Text(
            "Database Alumni SMANSA",
            style: GoogleFonts.poppins(
              fontSize: size.width > 900 ? 32 : 26,
              fontWeight: FontWeight.w800,
              color: deepEmerald,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Jelajahi jejaring alumni SMANSA dengan mudah dan profesional",
            style: GoogleFonts.poppins(
              fontSize: size.width > 900 ? 15 : 13,
              color: Colors.black87.withValues(alpha: 0.75),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          _buildStatsCards(size),
        ],
      ),
    );
  }

  Widget _buildStatsCards(Size size) {
    final alumniCount = _allAlumni.length;
    final profesiCount = _allAlumni
        .map((e) => e.kategoriprofesi)
        .toSet()
        .length;

    return Wrap(
      spacing: 20,
      runSpacing: 20,
      alignment: WrapAlignment.center,
      children: [
        _buildStatCard(
          "Total Alumni",
          alumniCount.toString(),
          Icons.people_alt_rounded,
        ),
        _buildStatCard(
          "Kategori Profesi",
          profesiCount.toString(),
          Icons.category_rounded,
        ),
        _buildStatCard(
          "Rentang Angkatan",
          "${_allAlumni.isNotEmpty ? _allAlumni.first.angkatan : '-'} – ${_allAlumni.isNotEmpty ? _allAlumni.last.angkatan : '-'}",
          Icons.school_rounded,
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon) {
    return Card(
      elevation: 3,
      shadowColor: shadowColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 200,
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(icon, size: 36, color: royalGold),
            const SizedBox(height: 12),
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: deepEmerald,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: Colors.black54,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterSection(Size size) {
    final isWide = size.width > 1100;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isWide ? 60 : 24, vertical: 16),
      child: Card(
        elevation: 4,
        shadowColor: shadowColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Filter Pencarian",
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: deepEmerald,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: "Cari nama, ID alumni, atau angkatan...",
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: royalGold,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: warmCream,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 16,
                          horizontal: 20,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(flex: 2, child: _buildProfesiDropdown()),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfesiDropdown() {
    final categories = [
      "Semua",
      ..._allAlumni.map((e) => e.kategoriprofesi ?? "Lainnya").toSet().toList(),
    ];

    return DropdownButtonFormField<String>(
      initialValue: _selectedProfesi,
      decoration: InputDecoration(
        labelText: "Kategori Profesi",
        labelStyle: GoogleFonts.poppins(color: deepEmerald.withValues(alpha: 0.7)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: warmCream,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),
      ),
      items: categories.map((cat) {
        return DropdownMenuItem(value: cat, child: Text(cat));
      }).toList(),
      onChanged: (val) {
        setState(() {
          _selectedProfesi = val!;
          _runFilter();
        });
      },
      icon: Icon(Icons.arrow_drop_down_rounded, color: royalGold),
      style: GoogleFonts.poppins(color: deepEmerald, fontSize: 14),
    );
  }

  Widget _buildShimmerLoading() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: ListView.builder(
        padding: const EdgeInsets.all(24),
        itemCount: 8,
        itemBuilder: (_, __) => Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: ListTile(
            leading: CircleAvatar(backgroundColor: Colors.white, radius: 30),
            title: Container(width: 180, height: 16, color: Colors.white),
            subtitle: Container(width: 120, height: 12, color: Colors.white),
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopDataTable() {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.stretch, // agar mengisi lebar penuh
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12, left: 16, right: 16),
            child: Text(
              "Menampilkan ${_filteredAlumni.length} dari ${_allAlumni.length} alumni",
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.black54),
              textAlign: TextAlign.right,
            ),
          ),
          Card(
            elevation: 3,
            shadowColor: shadowColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            clipBehavior: Clip.antiAlias,
            margin: const EdgeInsets.symmetric(
              horizontal: 0,
            ), // margin 0 agar full width
            child: SingleChildScrollView(
              // agar bisa scroll horizontal jika kolom banyak
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth:
                      MediaQuery.of(context).size.width -
                      64, // memaksa minimal lebar layar - padding
                ),
                child: DataTable(
                  headingRowColor: MaterialStateProperty.all(warmCream),
                  headingRowHeight: 56,
                  dataRowHeight: 64,
                  horizontalMargin: 24,
                  columnSpacing: 32,
                  columns: [
                    DataColumn(label: _tableHeader("No.")),
                    DataColumn(label: _tableHeader("ID Alumni")),
                    DataColumn(label: _tableHeader("Angkatan")),
                    DataColumn(label: _tableHeader("Nama Lengkap")),
                    DataColumn(label: _tableHeader("Profesi")),
                    DataColumn(label: _tableHeader("Aksi")),
                  ],
                  rows: _filteredAlumni.asMap().entries.map((entry) {
                    final index = entry.key + 1;
                    final a = entry.value;
                    return _buildDataRow(a, index);
                  }).toList(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tableHeader(String text) {
    return Text(
      text,
      style: GoogleFonts.poppins(
        fontWeight: FontWeight.w700,
        fontSize: 13,
        color: deepEmerald,
      ),
    );
  }

  DataRow _buildDataRow(Alumni a, int index) {
    return DataRow(
      cells: [
        DataCell(
          Text(
            index.toString(),
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
        DataCell(
          Text(
            a.nomorAlumni ?? '-',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
        ),
        DataCell(Text(a.angkatan.toString())),
        DataCell(
          Text(
            a.namaLengkap,
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
        ),
        DataCell(
          Text(
            a.kategoriprofesi ?? '-',
            style: TextStyle(color: Colors.black87),
          ),
        ),
        DataCell(
          TextButton.icon(
            icon: Icon(Icons.visibility_rounded, size: 18, color: royalGold),
            label: Text("Detail", style: TextStyle(color: royalGold)),
            onPressed: () => _handleDetailAccess(a),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileCardList() {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12, right: 16),
            child: Text(
              "Menampilkan ${_filteredAlumni.length} dari ${_allAlumni.length} alumni",
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.black54),
            ),
          ),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _filteredAlumni.length,
            itemBuilder: (context, index) {
              final alumni = _filteredAlumni[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                elevation: 2,
                shadowColor: shadowColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: CircleAvatar(
                    radius: 26,
                    backgroundColor: royalGold.withOpacity(0.1),
                    child: Text(
                      alumni.angkatan.toString().substring(
                        alumni.angkatan.toString().length - 2,
                      ),
                      style: GoogleFonts.poppins(
                        color: royalGold,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  title: Text(
                    alumni.namaLengkap,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(
                        "ID: ${alumni.nomorAlumni ?? '-'} • ${alumni.kategoriprofesi ?? 'Lainnya'}",
                      ),
                    ],
                  ),
                  trailing: IconButton(
                    icon: Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: royalGold,
                      size: 20,
                    ),
                    onPressed: () => _handleDetailAccess(alumni),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _handleDetailAccess(Alumni targetAlumni) async {
    final user = widget.user;
    if (user == null) {
      _showLoginDialog();
      return;
    }

    try {
      final res = await _supabase
          .from('alumni')
          .select('alumni_state, privilege')
          .eq('user_id', user.id)
          .maybeSingle();

      if (res != null) {
        String state =
            res['alumni_state']?.toString().toLowerCase().trim() ?? '';
        String priv = res['privilege']?.toString().toLowerCase().trim() ?? '';

        if (state != 'yes') {
          _showWarning("Akun Anda belum diverifikasi oleh Admin.");
          return;
        }

        if (priv != 'true') {
          _showWarning(
            "Anda belum memiliki izin untuk melihat biodata alumni lain. Hubungi Admin atau Pengurus.",
          );
          return;
        }

        if (!mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AlumniDetailPage(alumni: targetAlumni),
          ),
        );
      } else {
        _showWarning("Data profil Anda tidak ditemukan.");
      }
    } catch (e) {
      _showWarning("Terjadi kesalahan koneksi database.");
    }
  }

  void _showLoginDialog() {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          "Pintu Terkunci",
          style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.bold),
        ),
        content: const Text(
          "Silakan masuk menggunakan akun Anda untuk melihat detail lengkap alumni.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text("Batal", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: deepEmerald,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.pop(c);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const LoginPage()),
              );
            },
            child: const Text("Masuk", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showWarning(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: deepEmerald,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
