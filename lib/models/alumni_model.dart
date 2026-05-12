class Alumni {
  final int id;
  final String nama;
  final String email;
  final String? userId;
  final int? angkatan;
  final int? masukthn;
  final String? kabupatenasal;
  final String? gelar;
  final String? panggilan;
  final String? whatsapp;
  final String? hobi;
  final String? kategoriprofesi;
  final String? profesi;
  final String? lembaga;
  final String? alamat;
  final String? kota;
  final String? negara;
  final String videoUrl;
  final String? status;
  final String? caption;
  final String? alumniState;
  final int? likes;
  final String? nomorAlumni;
  final bool privilege;
  final bool? isAdmin;
  
  // Field Baru sesuai SQL terbaru
  final DateTime? tanggalLahir;
  final String? namaAyah;
  final String? namaIbu;
  final String? jenisKelamin;
  final String? minatInterest;
  final String? visiProfesional;
  final String? bahasaDikuasai;
  final String? politicalInterest;
  final String? afiliasiPolitik;
  final String? organisasiEksternal;
  final String? tempatLahir;  // Tambahkan ini
  final String? agama;         // Tambahkan ini
  final String? profileUrl; // Tambahkan ini
  final String? photoUrl;   // Tambahkan juga sekalian untuk nanti

  Alumni({
    required this.id,
    required this.nama,
    required this.email,
    this.userId,
    this.angkatan,
    this.masukthn,
    this.kabupatenasal,
    this.gelar,
    this.panggilan,
    this.whatsapp,
    this.hobi,
    this.kategoriprofesi,
    this.profesi,
    this.lembaga,
    this.alamat,
    this.kota,
    this.negara,
    required this.videoUrl,
    this.status,
    this.caption,
    this.likes,
    this.alumniState,
    this.nomorAlumni,
    required this.privilege,
    this.isAdmin,
    this.tanggalLahir,
    this.namaAyah,
    this.namaIbu,
    this.jenisKelamin,
    this.minatInterest,
    this.visiProfesional,
    this.bahasaDikuasai,
    this.politicalInterest,
    this.afiliasiPolitik,
    this.organisasiEksternal,
    this.tempatLahir,
    this.agama,
    this.profileUrl,
    this.photoUrl,
  });

  factory Alumni.fromMap(Map<String, dynamic> map) {
    return Alumni(
      id: map['id'] ?? 0,
      nama: map['nama'] ?? 'Tanpa Nama',
      email: map['email'] ?? '',
      userId: map['user_id'],
      angkatan: map['angkatan'],
      masukthn: map['masukthn'],
      kabupatenasal: map['kabupatenasal'],
      gelar: map['gelar'],
      panggilan: map['panggilan'],
      whatsapp: map['whatsapp'],
      hobi: map['hobi'],
      kategoriprofesi: map['kategoriprofesi'],
      profesi: map['profesi'],
      lembaga: map['lembaga'],
      alamat: map['alamat'],
      kota: map['kota'],
      negara: map['negara'],
      videoUrl: map['video_url'] ?? '',
      status: map['status'],
      caption: map['caption'],
      likes: map['likes'] is int ? map['likes'] : (map['likes'] as num?)?.toInt() ?? 0,
      alumniState: map['alumni_state'],
      nomorAlumni: map['nomor_alumni']?.toString(),
      privilege: map['privilege'] ?? false,
      isAdmin: map['is_admin'],
      // Parsing tanggal lahir dari string ISO 8601
      tanggalLahir: map['tanggal_lahir'] != null ? DateTime.parse(map['tanggal_lahir']) : null,
      namaAyah: map['nama_ayah'],
      namaIbu: map['nama_ibu'],
      jenisKelamin: map['jenis_kelamin'],
      minatInterest: map['minat_interest'],
      visiProfesional: map['visi_profesional'],
      bahasaDikuasai: map['bahasa_dikuasai'],
      politicalInterest: map['political_interest'],
      afiliasiPolitik: map['afiliasi_politik'],
      organisasiEksternal: map['organisasi_eksternal'],
      tempatLahir: map['tempat_lahir'],
      agama: map['agama'],
      profileUrl: map['profile_url'],
      photoUrl: map['photo_url'],

    );
  }

  // --- LOGIKA HELPER ---
  String get namaLengkap => (gelar == null || gelar!.isEmpty) ? nama : "$nama, $gelar";
  String get lokasi => "${kota ?? ''}${kota != null && negara != null ? ', ' : ''}${negara ?? ''}";

  // --- METHOD COPYWITH ---
  Alumni copyWith({
    int? id,
    String? nama,
    String? email,
    String? userId,
    int? angkatan,
    int? masukthn,
    String? kabupatenasal,
    String? gelar,
    String? panggilan,
    String? whatsapp,
    String? hobi,
    String? kategoriprofesi,
    String? profesi,
    String? lembaga,
    String? alamat,
    String? kota,
    String? negara,
    String? videoUrl,
    String? status,
    String? caption,
    int? likes,
    String? alumniState,
    String? nomorAlumni,
    bool? privilege,
    bool? isAdmin,
    DateTime? tanggalLahir,
    String? namaAyah,
    String? namaIbu,
    String? jenisKelamin,
    String? minatInterest,
    String? visiProfesional,
    String? bahasaDikuasai,
    String? politicalInterest,
    String? afiliasiPolitik,
    String? organisasiEksternal,
    String? tempatLahir,
    String? agama,
    String? profileUrl,
    String? photoUrl,
  }) {
    return Alumni(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      email: email ?? this.email,
      userId: userId ?? this.userId,
      angkatan: angkatan ?? this.angkatan,
      masukthn: masukthn ?? this.masukthn,
      kabupatenasal: kabupatenasal ?? this.kabupatenasal,
      gelar: gelar ?? this.gelar,
      panggilan: panggilan ?? this.panggilan,
      whatsapp: whatsapp ?? this.whatsapp,
      hobi: hobi ?? this.hobi,
      kategoriprofesi: kategoriprofesi ?? this.kategoriprofesi,
      profesi: profesi ?? this.profesi,
      lembaga: lembaga ?? this.lembaga,
      alamat: alamat ?? this.alamat,
      kota: kota ?? this.kota,
      negara: negara ?? this.negara,
      videoUrl: videoUrl ?? this.videoUrl,
      status: status ?? this.status,
      caption: caption ?? this.caption,
      likes: likes ?? this.likes,
      alumniState: alumniState ?? this.alumniState,
      nomorAlumni: nomorAlumni ?? this.nomorAlumni,
      privilege: privilege ?? this.privilege,
      isAdmin: isAdmin ?? this.isAdmin,
      tanggalLahir: tanggalLahir ?? this.tanggalLahir,
      namaAyah: namaAyah ?? this.namaAyah,
      namaIbu: namaIbu ?? this.namaIbu,
      jenisKelamin: jenisKelamin ?? this.jenisKelamin,
      minatInterest: minatInterest ?? this.minatInterest,
      visiProfesional: visiProfesional ?? this.visiProfesional,
      bahasaDikuasai: bahasaDikuasai ?? this.bahasaDikuasai,
      politicalInterest: politicalInterest ?? this.politicalInterest,
      afiliasiPolitik: afiliasiPolitik ?? this.afiliasiPolitik,
      organisasiEksternal: organisasiEksternal ?? this.organisasiEksternal,
      tempatLahir: tempatLahir ?? this.tempatLahir,
      agama: agama ?? this.agama,
      profileUrl: profileUrl ?? this.profileUrl,
      photoUrl: photoUrl ?? this.photoUrl,
    );
  }
}