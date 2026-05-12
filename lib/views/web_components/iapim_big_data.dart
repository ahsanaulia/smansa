import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:html' as html;
import 'dart:convert';
import 'bigdatadetail_pdf.dart';
import 'bigdatadetail_alumni.dart';
import 'bigdatadetail_news.dart';

class IapimBigData extends StatefulWidget {
  final dynamic user;
  final VoidCallback? onBack;

  const IapimBigData({super.key, this.user, this.onBack});

  @override
  State<IapimBigData> createState() => _IapimBigDataState();
}

class _IapimBigDataState extends State<IapimBigData> {
  final _supabase = Supabase.instance.client;
  final ScrollController _mainScrollController = ScrollController();

  List<dynamic> _pdfData = [];
  List<dynamic> _alumniData = [];
  List<dynamic> _newsData = [];

  int _totalPdfCount = 0;
  int _totalAlumniCount = 0;
  int _totalNewsCount = 0;

  List<Map<String, dynamic>> _footerSponsors = [];
  
  // 1. Set isLoading ke false secara default
  bool _isLoading = false; 

  static const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
  static const Color ivoryWhite = Color(0xFFF9F9F7);
  static const Color deepBlack = Color(0xFF1A1A1A);

  @override
  void initState() {
    super.initState();
    // 2. Mematikan fungsi fetch agar tidak muncul snackbar error
    // _fetchHybridBigData(); 
    _fetchSponsors();
  }

  void _launchURL(dynamic urlString) {
    if (urlString == null || urlString.toString().isEmpty) {
      _showSnackBar("Tautan tidak tersedia untuk item ini.", isError: true);
      return;
    }
    try {
      String cleanUrl = urlString.toString().trim();
      if (!cleanUrl.startsWith('http')) cleanUrl = 'https://$cleanUrl';
      html.window.open(Uri.encodeFull(cleanUrl), '_blank');
    } catch (e) {
      _showSnackBar("Gagal membuka tautan.", isError: true);
    }
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.poppins()),
        backgroundColor: isError ? Colors.redAccent : midnightEmerald,
        behavior: SnackBarBehavior.floating,
        width: 400,
      ),
    );
  }

  // 3. Me-nonaktifkan fungsi fetch data
  Future<void> _fetchHybridBigData() async {
    // Return langsung agar tidak mengeksekusi kode di bawahnya
    return; 
    /* try {
      setState(() => _isLoading = true);
      final response = await _supabase.functions.invoke(
        'get-discovery-summary',
        method: HttpMethod.get,
      );
      // ... sisanya dikomentari atau dibiarkan karena ada return di atas
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnackBar("Gagal memuat Big Data.", isError: true);
    }
    */
  }

  Future<void> _fetchSponsors() async {
    try {
      final sponsorData = await _supabase
          .from('app_sponsors')
          .select()
          .eq('is_active', true)
          .order('priority', ascending: true);
      setState(
        () => _footerSponsors = (sponsorData as List)
            .cast<Map<String, dynamic>>(),
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double screenHeight = MediaQuery.of(context).size.height;
    double sidePadding = screenWidth > 1200 ? 100 : 20;
    double columnFixedHeight = screenHeight * 0.55;

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        controller: _mainScrollController,
        slivers: [
          SliverToBoxAdapter(child: _buildWebHeader(sidePadding)),
          SliverPadding(
            padding: EdgeInsets.symmetric(
              horizontal: sidePadding,
              vertical: 40,
            ),
            sliver: _isLoading
                ? const SliverFillRemaining(
                    child: Center(
                      child: CircularProgressIndicator(color: midnightEmerald),
                    ),
                  )
                : SliverToBoxAdapter(
                    child: screenWidth < 1100
                        ? _buildMobileLayout(columnFixedHeight)
                        : _buildDesktopLayout(columnFixedHeight),
                  ),
          ),
          SliverToBoxAdapter(child: _buildFooterSponsors(sidePadding)),
        ],
      ),
    );
  }

  // Fungsi UI lainnya tetap dipertahankan agar tidak banyak error merah (missing methods)
  // Namun karena datanya kosong ([]), UI otomatis akan menampilkan "Data tidak tersedia"
  
  Widget _buildDesktopLayout(double height) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _buildColumn(
            "DIGITAL LIBRARY",
            "hunter_pdf",
            _pdfData,
            true,
            "Perpustakaan Digital (Jurnal, Skripsi, Thesis) - Mode Pemeliharaan.",
            _totalPdfCount,
            height,
          ),
        ),
        const SizedBox(width: 30),
        Expanded(
          child: _buildColumn(
            "PERSON IN TOUCH",
            "hunter_alumni",
            _alumniData,
            false,
            "Database Profil & Jaringan Alumni - Mode Pemeliharaan.",
            _totalAlumniCount,
            height,
          ),
        ),
        const SizedBox(width: 30),
        Expanded(
          child: _buildColumn(
            "ARCHIVE",
            "hunter_news",
            _newsData,
            false,
            "Arsip Berita & Kliping Digital - Mode Pemeliharaan.",
            _totalNewsCount,
            height,
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout(double height) {
    return Column(
      children: [
        _buildColumn("DIGITAL LIBRARY", "hunter_pdf", _pdfData, true, "Arsip PDF.", _totalPdfCount, height),
        const SizedBox(height: 40),
        _buildColumn("PERSON IN TOUCH", "hunter_alumni", _alumniData, false, "Profil alumni.", _totalAlumniCount, height),
        const SizedBox(height: 40),
        _buildColumn("ARCHIVE", "hunter_news", _newsData, false, "Arsip berita.", _totalNewsCount, height),
      ],
    );
  }

  Widget _buildColumn(String title, String label, List<dynamic> data, bool isPdf, String description, int totalCount, double height) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(title, label),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: const Color.fromARGB(255, 214, 223, 92).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: midnightEmerald.withOpacity(0.15)),
          ),
          child: Text(
            description,
            style: GoogleFonts.poppins(fontSize: 11, color: deepBlack.withOpacity(0.8), fontWeight: FontWeight.w500),
          ),
        ),
        Container(
          height: height,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.black.withOpacity(0.05)),
          ),
          child: const Center(
            child: Text(
              "Fitur sedang dinonaktifkan",
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, String label) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.w900, fontSize: 16, color: deepBlack)),
            // Tombol View All tetap ada tapi tidak akan ada data di dalamnya
            Text(
              "INACTIVE",
              style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey),
            ),
          ],
        ),
        const Divider(thickness: 2, color: deepBlack),
      ],
    );
  }

  Widget _buildWebHeader(double padding) {
    return Container(
      decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: Colors.black12))),
      padding: EdgeInsets.symmetric(horizontal: padding, vertical: 10),
      child: Row(
        children: [
          InkWell(
            onTap: widget.onBack,
            child: Row(
              children: [
                const Icon(Icons.arrow_back_ios_new, color: midnightEmerald, size: 20),
                const SizedBox(width: 25),
                // Pastikan asset ini ada atau ganti ke Placeholder jika error
                const Icon(Icons.data_array, size: 40, color: midnightEmerald), 
                const SizedBox(width: 15),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("BIG DATA", style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                    Text("GATEWAY DISCOVERY", style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.w900, color: deepBlack, height: 1.0)),
                  ],
                ),
              ],
            ),
          ),
          const Spacer(),
          // Tombol refresh dimatikan fungsinya
          IconButton(icon: const Icon(Icons.refresh, color: Colors.grey), onPressed: null),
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
            spacing: 60,
            runSpacing: 30,
            alignment: WrapAlignment.center,
            children: _footerSponsors.map((s) => Opacity(opacity: 0.6, child: Image.network(s['logo_url'], height: 45, fit: BoxFit.contain))).toList(),
          ),
        ],
      ),
    );
  }
}