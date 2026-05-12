import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart'; 
import 'package:google_fonts/google_fonts.dart';

class HalamanLive extends StatefulWidget {
  const HalamanLive({super.key});

  @override
  State<HalamanLive> createState() => _HalamanLiveState();
}

class _HalamanLiveState extends State<HalamanLive> {
  final _supabase = Supabase.instance.client;
  
  // 1. MENGHILANGKAN 'late'. Kita gunakan nullable (?) 
  // agar aplikasi tidak crash saat pertama kali dibuka.
  YoutubePlayerController? _controller;
  
  Map<String, dynamic>? _liveData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLiveContent();
  }

  Future<void> _loadLiveContent() async {
    try {
      final data = await _supabase
          .from('live_video')
          .select()
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (data != null && mounted) {
        String videoUrl = data['live_url'] ?? '';
        String? videoId = YoutubePlayerController.convertUrlToId(videoUrl);
        videoId ??= videoUrl;

        if (videoId.isNotEmpty) {
          // 2. Inisialisasi controller secara lokal
          final newController = YoutubePlayerController.fromVideoId(
            videoId: videoId,
            autoPlay: false,
            params: const YoutubePlayerParams(
              showControls: true,
              showFullscreenButton: true,
              strictRelatedVideos: true,
              mute: false,
            ),
          );

          // 3. Update state secara bersamaan
          if (mounted) {
            setState(() {
              _controller = newController;
              _liveData = data;
              _isLoading = false;
            });
          }
        } else {
          if (mounted) setState(() => _isLoading = false);
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint("Error loading live: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    // 4. Tutup controller hanya jika dia tidak null
    _controller?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 5. PROTEKSI UTAMA: Cek apakah data dan controller sudah siap.
    // Jika belum, tampilkan loading. Ini mencegah layar putih.
    final bool isReady = !_isLoading && _controller != null && _liveData != null;

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 9, 26, 11),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "IKA SMANSA LIVE",
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: !isReady
          ? const Center(
              child: CircularProgressIndicator(color: Colors.greenAccent),
            )
          : SingleChildScrollView(
              child: Column(
                children: [
                  // PLAYER SECTION
                  Container(
                    color: Colors.black,
                    width: double.infinity,
                    child: YoutubePlayer(
                      controller: _controller!, // Aman menggunakan ! karena sudah dicek di 'isReady'
                      aspectRatio: 16 / 9,
                    ),
                  ),

                  // INFO SECTION
                  Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _liveData!['title'] ?? 'Live Streaming',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        
                        // Badge Status
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: _liveData!['is_live'] == true ? Colors.red : Colors.grey[700],
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _liveData!['is_live'] == true ? Icons.circle : Icons.stop_circle, 
                                    color: Colors.white, size: 10
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _liveData!['is_live'] == true ? "LIVE" : "OFFLINE",
                                    style: GoogleFonts.poppins(
                                      color: Colors.white, 
                                      fontSize: 12, 
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        
                        const SizedBox(height: 24),
                        Divider(color: Colors.white.withOpacity(0.2)),
                        const SizedBox(height: 16),
                        
                        Text(
                          "Deskripsi",
                          style: GoogleFonts.poppins(
                            color: Colors.greenAccent, 
                            fontSize: 14,
                            fontWeight: FontWeight.w600
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _liveData!['description'] ?? 'Tidak ada deskripsi tambahan.',
                          style: GoogleFonts.poppins(
                            color: Colors.white70, 
                            fontSize: 14,
                            height: 1.5
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}