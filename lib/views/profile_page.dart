import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/alumni_model.dart';
import 'login_page.dart';
import 'pasangan_page.dart';
import 'anak_page.dart';
import 'pendidikan_page.dart';
import 'organisasi_page.dart';
import 'keahlian_page.dart';
import 'karya_page.dart';
import 'aspirasi_page.dart';
import 'medsos_page.dart';

class ProfilePage extends StatefulWidget {
  final User? user;
  final VoidCallback? onLogoutSuccess;

  const ProfilePage({super.key, this.user, this.onLogoutSuccess});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = false;
  Alumni? _alumni;

  static const Color midnightEmerald = Color(0xFF0A2A22);
  static const Color brushedGold = Color(0xFFD4AF37);

  final List<String> _kategoriList = [
    "Politics",
    "Public Sector",
    "Corporate & Industry",
    "Commerce",
    "Agro-Marine",
    "Tech & Digital",
    "Infrastructure",
    "Education",
    "Professional Services",
  ];
  String? _selectedKategori;

  final List<String> _agamaList = [
    "Islam",
    "Kristen",
    "Katolik",
    "Hindu",
    "Buddha",
    "Khonghucu",
    "",
  ];
  String? _selectedAgama;

  final List<String> _genderList = ["Laki-laki", "Perempuan"];
  String? _selectedGender;

  // --- CONTROLLERS ---
  final _namaController = TextEditingController();
  final _gelarController = TextEditingController();
  final _panggilanController = TextEditingController();
  final _waController = TextEditingController();
  final _angkatanController = TextEditingController();
  final _masukThnController = TextEditingController();
  final _kabAsalController = TextEditingController();
  final _profesiController = TextEditingController();
  final _lembagaController = TextEditingController();
  final _hobiController = TextEditingController();
  final _alamatController = TextEditingController();
  final _kotaController = TextEditingController();
  final _negaraController = TextEditingController();
  final _captionController = TextEditingController();
  final _ayahController = TextEditingController();
  final _ibuController = TextEditingController();
  final _tglLahirController = TextEditingController();
  final _minatController = TextEditingController();
  final _visiController = TextEditingController();
  final _bahasaController = TextEditingController();
  final _politikInterestController = TextEditingController();
  final _afiliasiPolitikController = TextEditingController();
  final _orgEksternalController = TextEditingController();
  final _tempatLahirController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.user != null) {
      _fetchInitialData();
    }
  }

  // --- FUNGSI NAVIGASI MENU (HALAMAN KOSONG) ---
  void _navigateToMenu(String menuName) {
    // Pastikan data alumni sudah ter-load sebelum pindah halaman
    if (_alumni == null) {
      _showError("Data profil belum tersedia.");
      return;
    }

    Widget targetPage;

    switch (menuName) {
      case "Pasangan":
        targetPage = PasanganPage(alumniId: _alumni!.id);
        break;
      case "Anak": // TAMBAHKAN INI
        targetPage = AnakPage(alumniId: _alumni!.id);
        break;
      case "Riwayat Pendidikan": // Sesuaikan dengan label di _buildMenuItem
        targetPage = PendidikanPage(alumniId: _alumni!.id);
        break;
      case "Riwayat Organisasi": // TAMBAHKAN INI
        targetPage = OrganisasiPage(alumniId: _alumni!.id);
        break;
      case "Daftar Keahlian":
        targetPage = KeahlianPage(alumniId: _alumni!.id);
        break;
      case "Daftar Karya":
        targetPage = KaryaPage(alumniId: _alumni!.id);
        break;
      case "Aspirasi":
        targetPage = AspirasiPage(alumniId: _alumni!.id);
        break;
      case "Media Sosial":
        targetPage = MedsosPage(alumniId: _alumni!.id);
        break;

      // Anda bisa menambahkan case baru di sini nanti (misal: "Anak")
      default:
        targetPage = Scaffold(
          backgroundColor: midnightEmerald,
          appBar: AppBar(
            backgroundColor: midnightEmerald,
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new,
                color: brushedGold,
                size: 20,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              menuName,
              style: const TextStyle(
                color: brushedGold,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            centerTitle: true,
          ),
          body: Center(
            child: Text(
              "Halaman $menuName sedang dikembangkan",
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        );
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => targetPage),
    ).then(
      (_) => _fetchInitialData(),
    ); // Refresh data saat kembali jika diperlukan
  }

  // --- FUNGSI DATE PICKER ---
  Future<void> _selectDate(BuildContext context) async {
    DateTime initialDate =
        DateTime.tryParse(_tglLahirController.text) ?? DateTime(1990, 1, 1);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1945),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: brushedGold,
              onPrimary: midnightEmerald,
              surface: midnightEmerald,
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _tglLahirController.text =
            "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  Future<void> _fetchInitialData() async {
    final currentUser = widget.user;
    if (currentUser == null) return;
    if (mounted) setState(() => _isLoading = true);
    try {
      final data = await _supabase
          .from('alumni')
          .select()
          .eq('user_id', currentUser.id)
          .maybeSingle();
      if (data != null && mounted) {
        setState(() {
          _alumni = Alumni.fromMap(data);
          _fillFormWithExistingData();
        });
      }
    } catch (e) {
      debugPrint("Error Fetch Profile: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _fillFormWithExistingData() {
    if (_alumni == null) return;
    _namaController.text = _alumni!.nama;
    _gelarController.text = _alumni!.gelar ?? '';
    _panggilanController.text = _alumni!.panggilan ?? '';
    _waController.text = _alumni!.whatsapp ?? '';
    _angkatanController.text = _alumni!.angkatan?.toString() ?? '';
    _masukThnController.text = _alumni!.masukthn?.toString() ?? '';
    _kabAsalController.text = _alumni!.kabupatenasal ?? '';
    _profesiController.text = _alumni!.profesi ?? '';
    _lembagaController.text = _alumni!.lembaga ?? '';
    _hobiController.text = _alumni!.hobi ?? '';
    _alamatController.text = _alumni!.alamat ?? '';
    _kotaController.text = _alumni!.kota ?? '';
    _negaraController.text = _alumni!.negara ?? '';
    _captionController.text = _alumni!.caption ?? '';
    _tglLahirController.text = _alumni!.tanggalLahir != null
        ? _alumni!.tanggalLahir!.toIso8601String().split('T')[0]
        : '';
    _ayahController.text = _alumni!.namaAyah ?? '';
    _ibuController.text = _alumni!.namaIbu ?? '';
    _minatController.text = _alumni!.minatInterest ?? '';
    _visiController.text = _alumni!.visiProfesional ?? '';
    _bahasaController.text = _alumni!.bahasaDikuasai ?? '';
    _politikInterestController.text = _alumni!.politicalInterest ?? '';
    _afiliasiPolitikController.text = _alumni!.afiliasiPolitik ?? '';
    _orgEksternalController.text = _alumni!.organisasiEksternal ?? '';
    _tempatLahirController.text = _alumni!.tempatLahir ?? '';
    if (_kategoriList.contains(_alumni!.kategoriprofesi)) {
      _selectedKategori = _alumni!.kategoriprofesi;
    }
    if (_agamaList.contains(_alumni!.agama)) {
      _selectedAgama = _alumni!.agama;
    }
    if (_genderList.contains(_alumni!.jenisKelamin)) {
      _selectedGender = _alumni!.jenisKelamin;
    }
  }

  Future<void> _updateProfile() async {
    if (_alumni == null) return;
    setState(() => _isLoading = true);
    try {
      final updateData = {
        'nama': _namaController.text.trim(),
        'gelar': _gelarController.text.trim(),
        'panggilan': _panggilanController.text.trim(),
        'whatsapp': _waController.text.trim(),
        'angkatan': int.tryParse(_angkatanController.text),
        'masukthn': int.tryParse(_masukThnController.text),
        'kabupatenasal': _kabAsalController.text.trim(),
        'kategoriprofesi': _selectedKategori,
        'profesi': _profesiController.text.trim(),
        'lembaga': _lembagaController.text.trim(),
        'hobi': _hobiController.text.trim(),
        'alamat': _alamatController.text.trim(),
        'kota': _kotaController.text.trim(),
        'negara': _negaraController.text.trim(),
        'caption': _captionController.text.trim(),
        'nama_ayah': _ayahController.text.trim(),
        'nama_ibu': _ibuController.text.trim(),
        'tanggal_lahir': _tglLahirController.text.isEmpty
            ? null
            : _tglLahirController.text,
        'minat_interest': _minatController.text.trim(),
        'visi_profesional': _visiController.text.trim(),
        'bahasa_dikuasai': _bahasaController.text.trim(),
        'political_interest': _politikInterestController.text.trim(),
        'afiliasi_politik': _afiliasiPolitikController.text.trim(),
        'organisasi_eksternal': _orgEksternalController.text.trim(),
        'agama': _selectedAgama,
        'jenis_kelamin': _selectedGender,
        'tempat_lahir': _tempatLahirController.text.trim(),
      };
      await _supabase.from('alumni').update(updateData).eq('id', _alumni!.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Profil Berhasil Diperbarui"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      _showError("Gagal update profil.");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.user == null) return _buildGuestView();
    if (_isLoading)
      return const Scaffold(
        backgroundColor: midnightEmerald,
        body: Center(child: CircularProgressIndicator(color: brushedGold)),
      );

    bool isEditable = _alumni?.alumniState?.toLowerCase() == 'yes';

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: midnightEmerald,
        appBar: AppBar(
          title: const Text(
            "BIODATA ALUMNI",
            style: TextStyle(
              color: brushedGold,
              fontWeight: FontWeight.bold,
              fontSize: 13,
              letterSpacing: 1.1,
            ),
          ),
          backgroundColor: midnightEmerald,
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.logout, color: brushedGold, size: 20),
              onPressed: widget.onLogoutSuccess,
            ),
          ],
        ),
        body: Column(
          children: [
            // --- HEADER MENU LAYAR KOSONG ---
            _buildQuickMenu(context),

            // --- TAB BAR UTAMA ---
            const TabBar(
              isScrollable: true,
              indicatorColor: brushedGold,
              labelColor: brushedGold,
              unselectedLabelColor: Colors.white24,
              labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              tabs: [
                Tab(text: "Identitas", icon: Icon(Icons.person, size: 18)),
                Tab(
                  text: "Orang Tua & Alamat",
                  icon: Icon(Icons.family_restroom, size: 18),
                ),
                Tab(text: "Karir & Visi", icon: Icon(Icons.work, size: 18)),
                Tab(
                  text: "Sosial & Politik",
                  icon: Icon(Icons.more_horiz, size: 18),
                ),
              ],
            ),

            Expanded(
              child: TabBarView(
                children: [
                  _buildTabContent([
                    _buildSectionTitle("IDENTITAS DASAR"),
                    _buildTextField(
                      _namaController,
                      "Nama Lengkap",
                      Icons.person,
                      isEditable,
                    ),
                    _buildTextField(
                      _gelarController,
                      "Gelar Akademik",
                      Icons.school,
                      isEditable,
                    ),
                    _buildTextField(
                      _panggilanController,
                      "Panggilan",
                      Icons.badge,
                      isEditable,
                    ),
                    _buildDropdownGeneral(
                      "Jenis Kelamin",
                      _selectedGender,
                      _genderList,
                      isEditable,
                      (val) {
                        setState(() => _selectedGender = val);
                      },
                    ),
                    _buildDropdownGeneral(
                      "Agama",
                      _selectedAgama,
                      _agamaList,
                      isEditable,
                      (val) {
                        setState(() => _selectedAgama = val);
                      },
                    ),
                    _buildTextField(
                      _tempatLahirController,
                      "Tempat Lahir",
                      Icons.location_on,
                      isEditable,
                    ),
                    _buildTextField(
                      _tglLahirController,
                      "Tgl Lahir",
                      Icons.calendar_month,
                      isEditable,
                      isDate: true,
                    ),
                    _buildTextField(
                      _waController,
                      "No. WhatsApp",
                      Icons.phone,
                      isEditable,
                    ),
                    _buildSectionTitle("RIWAYAT PENDIDIKAN"),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            _angkatanController,
                            "Angkatan",
                            Icons.group,
                            isEditable,
                            isNumber: true,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildTextField(
                            _masukThnController,
                            "Thn Masuk",
                            Icons.login,
                            isEditable,
                            isNumber: true,
                          ),
                        ),
                      ],
                    ),
                    _buildTextField(
                      _kabAsalController,
                      "Asal Kota saat masuk SMANSA",
                      Icons.location_city,
                      isEditable,
                    ),
                  ]),
                  _buildTabContent([
                    _buildSectionTitle("DATA ORANG TUA"),
                    _buildTextField(
                      _ayahController,
                      "Nama Ayah",
                      Icons.male,
                      isEditable,
                    ),
                    _buildTextField(
                      _ibuController,
                      "Nama Ibu",
                      Icons.female,
                      isEditable,
                    ),
                    _buildSectionTitle("DOMISILI"),
                    _buildTextField(
                      _alamatController,
                      "Alamat Lengkap",
                      Icons.home,
                      isEditable,
                    ),
                    _buildTextField(
                      _kotaController,
                      "Kota",
                      Icons.map,
                      isEditable,
                    ),
                    _buildTextField(
                      _negaraController,
                      "Negara",
                      Icons.public,
                      isEditable,
                    ),
                  ]),
                  _buildTabContent([
                    _buildSectionTitle("PROFESI"),

                    // GANTI _buildDropdownKategori(isEditable) DENGAN INI:
                    _buildDropdownGeneral(
                      "Kategori Profesi",
                      _selectedKategori,
                      _kategoriList,
                      isEditable,
                      (val) {
                        setState(() => _selectedKategori = val);
                      },
                    ),

                    const SizedBox(height: 12),
                    _buildTextField(
                      _profesiController,
                      "Profesi Spesifik",
                      Icons.work,
                      isEditable,
                    ),
                    _buildTextField(
                      _lembagaController,
                      "Lembaga / Instansi",
                      Icons.business,
                      isEditable,
                    ),
                    _buildSectionTitle("VISI & MINAT"),
                    _buildTextField(
                      _visiController,
                      "Visi Profesional",
                      Icons.visibility,
                      isEditable,
                    ),
                    _buildTextField(
                      _minatController,
                      "Minat / Interest",
                      Icons.star,
                      isEditable,
                    ),
                    _buildTextField(
                      _bahasaController,
                      "Bahasa Dikuasai",
                      Icons.translate,
                      isEditable,
                    ),
                  ]),
                  _buildTabContent([
                    _buildSectionTitle("SOSIAL & POLITIK"),
                    _buildTextField(
                      _orgEksternalController,
                      "Organisasi Eksternal",
                      Icons.groups,
                      isEditable,
                    ),
                    _buildTextField(
                      _politikInterestController,
                      "Political Interest",
                      Icons.gavel,
                      isEditable,
                    ),
                    _buildTextField(
                      _afiliasiPolitikController,
                      "Afiliasi Politik",
                      Icons.account_balance,
                      isEditable,
                    ),
                    _buildSectionTitle("PERSONAL"),
                    _buildTextField(
                      _hobiController,
                      "Hobi",
                      Icons.interests,
                      isEditable,
                    ),
                    _buildTextField(
                      _captionController,
                      "Bio / Caption Singkat",
                      Icons.format_quote,
                      isEditable,
                    ),
                  ]),
                ],
              ),
            ),
            _buildStickySaveButton(isEditable),
          ],
        ),
      ),
    );
  }

  // --- WIDGET HELPER QUICK MENU ---
  Widget _buildQuickMenu(BuildContext context) {
    return Container(
      // Memberikan padding yang cukup agar tidak rapat ke tepi layar
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.02),
        border: Border(
          bottom: BorderSide(color: Colors.white.withOpacity(0.05)),
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.center, // Menyusun ke tengah
        spacing: 15, // Jarak horizontal antar item
        runSpacing: 20, // Jarak vertikal jika menu turun ke bawah
        children: [
          _buildMenuItem(
            Icons.favorite,
            "Pasangan",
            () => _navigateToMenu("Pasangan"),
          ),
          _buildMenuItem(
            Icons.child_care,
            "Anak",
            () => _navigateToMenu("Anak"),
          ),
          _buildMenuItem(
            Icons.school,
            "Pendidikan",
            () => _navigateToMenu("Riwayat Pendidikan"),
          ),
          _buildMenuItem(
            Icons.account_tree,
            "Organisasi",
            () => _navigateToMenu("Riwayat Organisasi"),
          ),
          _buildMenuItem(
            Icons.psychology,
            "Keahlian",
            () => _navigateToMenu("Daftar Keahlian"),
          ),
          _buildMenuItem(
            Icons.auto_stories,
            "Karya",
            () => _navigateToMenu("Daftar Karya"),
          ),
          _buildMenuItem(
            Icons.lightbulb,
            "Aspirasi",
            () => _navigateToMenu("Aspirasi"),
          ),
          _buildMenuItem(
            Icons.hub,
            "Medsos",
            () => _navigateToMenu("Media Sosial"),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem(IconData icon, String label, VoidCallback onTap) {
    // Menggunakan LayoutBuilder atau lebar tetap yang pas untuk 3-4 kolom di HP
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 70, // Lebar kotak menu
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                shape: BoxShape.circle,
                border: Border.all(color: brushedGold.withOpacity(0.2)),
              ),
              child: Icon(icon, color: brushedGold, size: 22),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2, // Izinkan 2 baris agar teks tidak terpotong
              overflow: TextOverflow.visible,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 10,
                fontWeight: FontWeight.w500,
                height: 1.2, // Mengatur jarak antar baris teks
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabContent(List<Widget> children) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(children: children),
    );
  }

  Widget _buildStickySaveButton(bool isEditable) {
    return Container(
      padding: const EdgeInsets.all(20),
      color: midnightEmerald,
      child: ElevatedButton(
        onPressed: isEditable ? _updateProfile : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: brushedGold,
          disabledBackgroundColor: Colors.white10,
          minimumSize: const Size(double.infinity, 55),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          isEditable ? "SIMPAN SEMUA PERUBAHAN" : "MENUNGGU VERIFIKASI",
          style: TextStyle(
            color: isEditable ? midnightEmerald : Colors.white24,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // Pakai satu fungsi ini untuk SEMUA dropdown (Agama, Gender, Kategori)
  Widget _buildDropdownGeneral(
    String label,
    String? value,
    List<String> items,
    bool enabled,
    Function(String?) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white38, fontSize: 11),
        ),
        const SizedBox(height: 5),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: enabled ? Colors.white10 : Colors.transparent,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: (value != null && items.contains(value)) ? value : null,
              isExpanded: true,
              dropdownColor: midnightEmerald,
              hint: Text(
                "Pilih $label",
                style: const TextStyle(color: Colors.white24, fontSize: 13),
              ),
              style: TextStyle(
                color: enabled ? Colors.white : Colors.white38,
                fontSize: 13,
              ),
              items: items
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: enabled ? onChanged : null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon,
    bool enabled, {
    bool isNumber = false,
    bool isDate = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        readOnly: isDate,
        onTap: isDate && enabled ? () => _selectDate(context) : null,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        style: TextStyle(
          color: enabled ? Colors.white : Colors.white38,
          fontSize: 13,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white38, fontSize: 12),
          prefixIcon: Icon(
            icon,
            color: enabled ? brushedGold : Colors.white10,
            size: 18,
          ),
          filled: true,
          fillColor: Colors.white.withOpacity(0.05),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(top: 25, bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          color: brushedGold,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.redAccent),
    );
  }

  Widget _buildGuestView() {
    return Scaffold(
      backgroundColor: midnightEmerald,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline, color: brushedGold, size: 60),
            const SizedBox(height: 20),
            const Text(
              "Silakan login untuk melihat profil",
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: brushedGold,
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 15,
                ),
              ),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const LoginPage()),
              ),
              child: const Text(
                "LOGIN",
                style: TextStyle(
                  color: midnightEmerald,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    final ctrls = [
      _namaController,
      _gelarController,
      _panggilanController,
      _waController,
      _angkatanController,
      _masukThnController,
      _kabAsalController,
      _profesiController,
      _lembagaController,
      _hobiController,
      _alamatController,
      _kotaController,
      _negaraController,
      _captionController,
      _ayahController,
      _ibuController,
      _tglLahirController,
      _minatController,
      _visiController,
      _bahasaController,
      _politikInterestController,
      _afiliasiPolitikController,
      _orgEksternalController,
    ];
    for (var c in ctrls) {
      c.dispose();
    }
    super.dispose();
  }
}
