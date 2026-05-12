import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import 'dart:math';

class LiveContentGenerator extends StatefulWidget {
  final String contentType;
  final bool isActive;

  const LiveContentGenerator({
    super.key,
    required this.contentType,
    required this.isActive,
  });

  @override
  State<LiveContentGenerator> createState() => _LiveContentGeneratorState();
}

class _LiveContentGeneratorState extends State<LiveContentGenerator> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _dataList = [];

  // Slot Indeks untuk pergerakan data
  List<int> _slotIndices = List.generate(7, (index) => index);
  Timer? _timer;
  bool _isLoading = true;
  final Random _random = Random();

  static const Color hypnoticGold = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  @override
  void didUpdateWidget(LiveContentGenerator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _startTimer();
    } else if (!widget.isActive && oldWidget.isActive) {
      _stopTimer();
    }
  }

  @override
  void dispose() {
    _stopTimer();
    super.dispose();
  }

  // --- LOGIC HELPERS ---

  String? _getYoutubeId(String? url) {
    if (url == null || url.isEmpty) return null;
    final regex = RegExp(
      r'^.*((youtu.be\/)|(v\/)|(\/u\/\w\/)|(embed\/)|(watch\?))\??v?=?([^#&?]*).*',
    );
    final match = regex.firstMatch(url);
    return (match != null && match.group(7)!.length == 11)
        ? match.group(7)
        : null;
  }

  String _getDisplayImage(String? url) {
    if (url == null || url.isEmpty) return '';
    final videoId = _getYoutubeId(url);
    if (videoId != null) {
      // Mengambil thumbnail YouTube kualitas tinggi
      return "https://img.youtube.com/vi/$videoId/hqdefault.jpg";
    }
    return url;
  }

  void _startTimer() {
    _timer?.cancel();
    int durationMs = widget.contentType == 'alumni' ? 700 : 1400;

    _timer = Timer.periodic(Duration(milliseconds: durationMs), (timer) {
      if (mounted && _dataList.isNotEmpty) {
        setState(() {
          if (widget.contentType == 'alumni') {
            for (int i = 0; i < _slotIndices.length; i++) {
              _slotIndices[i] = _random.nextInt(_dataList.length);
            }
          } else {
            _slotIndices[0] = (_slotIndices[0] + 1) % _dataList.length;
          }
        });
      }
    });
  }

  void _stopTimer() => _timer?.cancel();

  Future<void> _fetchData() async {
    try {
      List<Map<String, dynamic>> fetchedData = [];

      if (widget.contentType == 'news') {
        final res = await _supabase
            .from('news')
            .select('title, image_url, category, url_thumbnail')
            .order('created_at', ascending: false)
            .limit(20);
        fetchedData = List<Map<String, dynamic>>.from(res);
      } else if (widget.contentType == 'karya') {
        final res = await _supabase
            .from('saran_alumni')
            .select('judul_saran, picture_url, kategori')
            .eq('is_active', true)
            .order('created_at', ascending: false)
            .limit(20);
        fetchedData = List<Map<String, dynamic>>.from(res);
      } else if (widget.contentType == 'alumni') {
        final res = await _supabase
            .from('alumni')
            .select('nama, angkatan, kota')
            .eq('status', 'Approved')
            // Perbaikan: Menggunakan .or untuk menangani 'yes' atau 'Yes'
            // Pastikan tidak ada spasi di dalam string filter .or(...)
            .or('alumni_state.eq.yes,alumni_state.eq.Yes')
            .limit(500);

        fetchedData = List<Map<String, dynamic>>.from(res);
        fetchedData.shuffle();
      }

      if (mounted) {
        setState(() {
          _dataList = fetchedData;
          _isLoading = false;
          if (widget.isActive) _startTimer();
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: widget.isActive ? 1.0 : 0.85,
      duration: const Duration(milliseconds: 600),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 600),
        opacity: widget.isActive ? 1.0 : 0.4,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              if (widget.isActive)
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 30,
                  offset: const Offset(0, 15),
                ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: hypnoticGold),
                  )
                : _buildContentSelector(),
          ),
        ),
      ),
    );
  }

  Widget _buildContentSelector() {
    if (_dataList.isEmpty) return _buildEmptyState();
    if (widget.contentType == 'news') return _buildNewsLayout();
    if (widget.contentType == 'karya') return _buildKaryaLayout();
    if (widget.contentType == 'alumni') return _buildAlumniLayout();
    return const SizedBox();
  }

  // --- 1. NEWS LAYOUT ---
  Widget _buildNewsLayout() {
    final item = _dataList[_slotIndices[0] % _dataList.length];
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 600),
          child: Image.network(
            item['url_thumbnail'] ?? item['image_url'] ?? '',
            key: ValueKey(item['url_thumbnail'] ?? _slotIndices[0]),
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (c, e, s) => Container(color: Colors.black),
          ),
        ),
        _buildGradientOverlay(),
        _buildBottomText(
          item['title'] ?? '',
          "NEWS • ${item['category']?.toUpperCase() ?? 'UMUM'}",
        ),
      ],
    );
  }

  // --- 2. KARYA LAYOUT (WITH YOUTUBE THUMBNAIL LOGIC) ---
  Widget _buildKaryaLayout() {
    final item = _dataList[_slotIndices[0] % _dataList.length];
    String judul = item['judul_saran']?.toString() ?? 'KARYA ALUMNI';
    String imageUrl = _getDisplayImage(item['picture_url']);

    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 600),
          child: Image.network(
            imageUrl,
            key: ValueKey(imageUrl + _slotIndices[0].toString()),
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (c, e, s) =>
                Container(color: const Color(0xFF091A0B)),
          ),
        ),
        _buildGradientOverlay(),
        Positioned(
          bottom: 50,
          left: 20,
          right: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: hypnoticGold,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  item['kategori']?.toUpperCase() ?? 'KARYA',
                  style: GoogleFonts.poppins(
                    color: Colors.black,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
              Text(
                judul.toUpperCase(),
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  height: 1.1,
                  letterSpacing: 0.5,
                  shadows: [
                    Shadow(
                      color: Colors.black.withValues(alpha: 0.8),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Container(width: 40, height: 3, color: hypnoticGold),
            ],
          ),
        ),
      ],
    );
  }

  // --- 3. ALUMNI LAYOUT ---
  Widget _buildAlumniLayout() {
    return AnimatedContainer(
      duration: const Duration(seconds: 2),
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(
            _random.nextDouble() * 2 - 1,
            _random.nextDouble() * 2 - 1,
          ),
          radius: 1.5,
          colors: const [
            Color.fromARGB(255, 68, 126, 81),
            Color.fromARGB(255, 30, 30, 30),
            Color.fromARGB(255, 10, 20, 10),
          ],
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [for (int i = 0; i < 7; i++) _buildIndependentSlot(i)],
      ),
    );
  }

  Widget _buildIndependentSlot(int slot) {
    if (_dataList.isEmpty) return const SizedBox();
    final item = _dataList[_slotIndices[slot] % _dataList.length];
    String displayName =
        "${item['nama']?.toUpperCase() ?? ''} (${item['angkatan']})";

    double fontSize = 11 + _random.nextDouble() * 20;
    double opacity = 0.2 + _random.nextDouble() * 0.7;
    double top = (slot * 65) + (_random.nextDouble() * 30) + 80;
    double left = 30 + (_random.nextDouble() * 40);

    return AnimatedPositioned(
      duration: Duration(milliseconds: 400 + (slot * 80)),
      top: top,
      left: left,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(scale: animation, child: child),
        ),
        child: Opacity(
          key: ValueKey("slot_${slot}_${_slotIndices[slot]}"),
          opacity: opacity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                displayName,
                style: GoogleFonts.poppins(
                  color: _getGlitchedColor(slot),
                  fontSize: fontSize,
                  fontWeight: FontWeight.w900,
                  height: 0.9,
                  shadows: [Shadow(color: Colors.black, blurRadius: 12)],
                ),
              ),
              if (fontSize < 20)
                Text(
                  "ALUMNI • ${item['kota']?.toUpperCase() ?? ''}",
                  style: GoogleFonts.poppins(
                    color: Colors.white12,
                    fontSize: 7,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getGlitchedColor(int slot) {
    List<Color> colors = [
      Colors.white,
      const Color.fromARGB(255, 162, 255, 216),
      const Color.fromARGB(255, 231, 238, 137),
      const Color.fromARGB(255, 81, 255, 38),
    ];
    return colors[_random.nextInt(colors.length)];
  }

  Widget _buildGradientOverlay() => Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.transparent, Colors.black.withValues(alpha: 0.85)],
      ),
    ),
  );

  Widget _buildBottomText(String title, String sub) => Positioned(
    bottom: 35,
    left: 20,
    right: 20,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w900,
            height: 1.1,
          ),
          maxLines: 2,
        ),
        const SizedBox(height: 5),
        Text(
          sub,
          style: GoogleFonts.poppins(color: Colors.white60, fontSize: 10),
        ),
      ],
    ),
  );

  Widget _buildEmptyState() => const Center(
    child: Text("...", style: TextStyle(color: Colors.white24)),
  );
}
