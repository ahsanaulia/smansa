import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dashboard_page.dart';

class HalamanIapim extends StatefulWidget {
  final User? user;
  final VoidCallback? onLogoutSuccess;

  const HalamanIapim({super.key, this.user, this.onLogoutSuccess});

  @override
  State<HalamanIapim> createState() => _HalamanIapimState();
}

class _HalamanIapimState extends State<HalamanIapim> {
  final _supabase = Supabase.instance.client;
  
  // Variabel untuk menentukan akses dashboard
  bool _canAccessDashboard = false;

  @override
  void initState() {
    super.initState();
    _checkFullAccessStatus();
  }

  // LOGIKA BARU: Cek state 'yes' DAN privilege true
  Future<void> _checkFullAccessStatus() async {
    if (widget.user == null) return;
    try {
      final data = await _supabase
          .from('alumni')
          .select('alumni_state, privilege')
          .eq('user_id', widget.user!.id)
          .maybeSingle();

      if (data != null) {
        setState(() {
          // Tombol hanya muncul jika kedua syarat database terpenuhi
          _canAccessDashboard = (data['alumni_state'] == 'yes' && data['privilege'] == true);
        });
      }
    } catch (e) {
      debugPrint("Error checking access status: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = Theme.of(context).primaryColor;
    final Color tertiaryColor = Theme.of(context).colorScheme.tertiary;

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 9, 26, 11),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 9, 26, 11),
        elevation: 0,
        title: Row(
          children: [
            Image.asset(
              'assets/image/logoiapim.png',
              height: 70,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.account_balance,
                color: Colors.white24,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              "PROFIL IKA SMANSA",
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold,
                fontSize: 22,
                color: Colors.white70,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
        actions: [
          if (widget.user != null)
            IconButton(
              icon: const Icon(Icons.logout, color: Colors.white70),
              onPressed: widget.onLogoutSuccess,
            ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _supabase
            .from('iapim_info')
            .select()
            .order('urutan', ascending: true),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: primaryColor));
          }

          if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Text(
                "Belum ada informasi tersedia.",
                style: GoogleFonts.poppins(color: Colors.white38),
              ),
            );
          }

          final data = snapshot.data!;
          
          // Penentu tampilan tombol berdasarkan variabel _canAccessDashboard
          bool showButton = (widget.user != null && _canAccessDashboard);

          return ListView.builder(
            itemCount: showButton ? data.length + 1 : data.length,
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 16),
            itemBuilder: (context, index) {
              
              // Tampilkan Tombol DATA ALUMNI hanya jika memenuhi syarat
              if (index == data.length) {
                return Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 20),
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => DashboardPage(
                            user: widget.user,
                            onLogoutSuccess: widget.onLogoutSuccess,
                          ),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(15),
                    child: Container(
                      height: 60,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: primaryColor.withOpacity(0.5)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.people_alt_rounded, color: primaryColor),
                              const SizedBox(width: 15),
                              Text(
                                "DATA ALUMNI",
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Colors.white,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ],
                          ),
                          Icon(Icons.arrow_forward_ios_rounded, color: primaryColor, size: 18),
                        ],
                      ),
                    ),
                  ),
                );
              }

              // Item list profil IAPIM biasa
              final item = data[index];
              bool isFirst = index == 0;
              final String? imageUrl = item['image_url'];

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                ),
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    initiallyExpanded: isFirst,
                    leading: Icon(Icons.account_balance_rounded, color: primaryColor),
                    iconColor: tertiaryColor,
                    collapsedIconColor: primaryColor,
                    textColor: primaryColor,
                    collapsedTextColor: Colors.white70,
                    title: Text(
                      item['judul']?.toUpperCase() ?? 'TANPA JUDUL',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (imageUrl != null && imageUrl.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      maxHeight: 200,
                                      maxWidth: double.infinity,
                                    ),
                                    child: Image.network(
                                      imageUrl,
                                      fit: BoxFit.contain,
                                      alignment: Alignment.centerLeft,
                                      errorBuilder: (context, error, stackTrace) =>
                                          const SizedBox.shrink(),
                                    ),
                                  ),
                                ),
                              ),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                item['isi_konten'] ?? '',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: Colors.white.withOpacity(0.7),
                                  height: 1.8,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}