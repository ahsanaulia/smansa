import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart'; // Untuk kIsWeb
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;

class MediaUploadPage extends StatefulWidget {
  const MediaUploadPage({super.key});

  @override
  State<MediaUploadPage> createState() => _MediaUploadPageState();
}

class _MediaUploadPageState extends State<MediaUploadPage> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = false;
  
  final TextEditingController _profileCtrl = TextEditingController();
  final TextEditingController _photoCtrl = TextEditingController();
  final TextEditingController _videoCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadCurrentMedia();
  }

  Future<void> _loadCurrentMedia() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;
    
    try {
      final data = await _supabase.from('alumni')
          .select('profile_url, photo_url, video_url')
          .eq('user_id', user.id)
          .maybeSingle();

      if (data != null) {
        setState(() {
          _profileCtrl.text = data['profile_url'] ?? "";
          _photoCtrl.text = data['photo_url'] ?? "";
          _videoCtrl.text = data['video_url'] ?? "";
        });
      }
    } catch (e) {
      debugPrint("Error loading media: $e");
    }
  }

  Future<void> _saveManual(String column, String value) async {
    if (value.isEmpty) return;
    setState(() => _isLoading = true);
    try {
      final user = _supabase.auth.currentUser;
      await _supabase.from('alumni').update({column: value}).eq('user_id', user!.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Link berhasil diperbarui secara manual")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Gagal menyimpan link")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _uploadToVPS(String column, bool isVideo) async {
    final picker = ImagePicker();
    
    final XFile? file = isVideo 
      ? await picker.pickVideo(source: ImageSource.gallery)
      : await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);

    if (file == null) return;

    setState(() => _isLoading = true);

    try {
      final user = _supabase.auth.currentUser;
      var request = http.MultipartRequest('POST', Uri.parse('https://ikasmansa.online/upload.php'));
      
      // Kirim data pendukung untuk logic penamaan file di PHP
      request.fields['user_id'] = user!.id;
      request.fields['type'] = isVideo ? 'videos' : 'photos';
      
      // Menentukan category agar server menimpa file yang benar
      if (column == 'profile_url') {
        request.fields['category'] = 'profile';
      } else if (column == 'photo_url') {
        request.fields['category'] = 'photo';
      } else if (column == 'video_url') {
        request.fields['category'] = 'video';
      }

      if (kIsWeb) {
        final bytes = await file.readAsBytes();
        request.files.add(http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: file.name,
        ));
      } else {
        request.files.add(await http.MultipartFile.fromPath('file', file.path));
      }

      var response = await request.send();
      var responseBody = await http.Response.fromStream(response);

      if (response.statusCode == 200) {
        final resData = jsonDecode(responseBody.body);
        if (resData['status'] == 'success') {
          // Tambahkan timestamp di ujung URL agar Flutter dipaksa reload gambar baru (anti-cache)
          final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
          final String newUrl = "${resData['url']}?v=$timestamp";

          // Update ke Database Supabase
          await _supabase.from('alumni').update({column: newUrl}).eq('user_id', user.id);
          
          setState(() {
            if (column == 'profile_url') _profileCtrl.text = newUrl;
            if (column == 'photo_url') _photoCtrl.text = newUrl;
            if (column == 'video_url') _videoCtrl.text = newUrl;
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Upload Berhasil! File lama telah diganti.")),
            );
          }
        } else {
          throw resData['message'] ?? "Terjadi kesalahan server";
        }
      } else {
        throw "Server Error: ${response.statusCode}";
      }
    } catch (e) {
      debugPrint("Error Upload: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color midnightEmerald = Color.fromARGB(255, 10, 99, 71);
    const Color brushedGold = Color(0xFFD4AF37);

    return Scaffold(
      backgroundColor: midnightEmerald,
      appBar: AppBar(
        title: Text(
          "MANAGE MEDIA ALUMNI", 
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: brushedGold, fontSize: 16)
        ),
        backgroundColor: Colors.transparent, 
        elevation: 0, 
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _buildMediaSection(
                  "PROFILE AVATAR", 
                  "Nama file otomatis: profile_${_supabase.auth.currentUser?.id.substring(0,8)}...", 
                  _profileCtrl, 
                  'profile_url', 
                  Icons.account_circle_outlined, 
                  false
                ),
                const SizedBox(height: 25),
                _buildMediaSection(
                  "PHOTO FULL BODY", 
                  "Nama file otomatis: photo_${_supabase.auth.currentUser?.id.substring(0,8)}...", 
                  _photoCtrl, 
                  'photo_url', 
                  Icons.accessibility_new_rounded, 
                  false
                ),
                const SizedBox(height: 25),
                _buildMediaSection(
                  "VIDEO PROFIL / YOUTUBE", 
                  "Nama file otomatis: video_${_supabase.auth.currentUser?.id.substring(0,8)}...", 
                  _videoCtrl, 
                  'video_url', 
                  Icons.play_circle_outline, 
                  true
                ),
                const SizedBox(height: 50),
              ],
            ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black45,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: brushedGold),
                    SizedBox(height: 15),
                    Text("Memproses Media...", style: TextStyle(color: Colors.white, fontSize: 12)),
                  ],
                )
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMediaSection(String title, String subtitle, TextEditingController ctrl, String column, IconData icon, bool isVideo) {
    const Color brushedGold = Color(0xFFD4AF37);
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05), 
        borderRadius: BorderRadius.circular(20), 
        border: Border.all(color: Colors.white10)
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: brushedGold.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: brushedGold, size: 24),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    Text(subtitle, style: GoogleFonts.poppins(color: Colors.white60, fontSize: 9)),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _uploadToVPS(column, isVideo),
                icon: const Icon(Icons.drive_folder_upload, color: Colors.white70),
                tooltip: "Pilih & Timpa File",
              )
            ],
          ),
          const SizedBox(height: 15),
          TextField(
            controller: ctrl,
            style: const TextStyle(color: Colors.white, fontSize: 11),
            decoration: InputDecoration(
              hintText: "Atau paste URL (YouTube/Raw)...",
              hintStyle: const TextStyle(color: Colors.white24),
              filled: true,
              fillColor: Colors.black26,
              suffixIcon: IconButton(
                icon: const Icon(Icons.check_circle_outline, color: brushedGold),
                onPressed: () => _saveManual(column, ctrl.text),
              ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
            ),
          ),
        ],
      ),
    );
  }
}