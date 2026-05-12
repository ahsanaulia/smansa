import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _namaController = TextEditingController();
  final _angkatanController = TextEditingController();
  
  String _alumniState = 'No'; 
  String? _selectedGender; // Variabel baru untuk Jenis Kelamin
  bool _isLoading = false;
  
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  static const Color darkGreenIAPIM = Color.fromARGB(255, 9, 26, 11);

  bool _isInputValid() {
    final nama = _namaController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirmPass = _confirmPasswordController.text.trim();
    final angkatanStr = _angkatanController.text.trim();

    if (nama.isEmpty || email.isEmpty || password.isEmpty || angkatanStr.isEmpty || _selectedGender == null) {
      _showSnackBar("Mohon isi semua bidang termasuk Jenis Kelamin", Colors.orange);
      return false;
    }

    if (nama.contains('@')) {
      _showSnackBar("Nama Lengkap tidak boleh mengandung karakter '@'", Colors.orange);
      return false;
    }

    final int? angkatan = int.tryParse(angkatanStr);
    if (angkatan == null || angkatanStr.length != 4 || angkatan < 1950) {
      _showSnackBar("Angkatan harus 4 digit angka (Minimal 1950)", Colors.orange);
      return false;
    }

    if (!email.contains('@') || !email.contains('.')) {
      _showSnackBar("Format email tidak valid", Colors.orange);
      return false;
    }

    if (password.length < 8) {
      _showSnackBar("Password minimal harus 8 karakter", Colors.orange);
      return false;
    }

    if (password != confirmPass) {
      _showSnackBar("Konfirmasi password tidak cocok", Colors.redAccent);
      return false;
    }

    return true;
  }

  Future<void> _handleRegister() async {
    if (!_isInputValid()) return;

    setState(() => _isLoading = true);
    try {
      final AuthResponse res = await Supabase.instance.client.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final String? uid = res.user?.id;

      if (uid != null) {
        await Supabase.instance.client.from('alumni').insert({
          'user_id': uid, 
          'email': _emailController.text.trim(),
          'nama': _namaController.text.trim(),
          'angkatan': int.parse(_angkatanController.text.trim()),
          'alumni_state': _alumniState,
          'jenis_kelamin': _selectedGender, // Data dikirim ke database
          'status': 'Pending', 
        });

        if (mounted) _showSuccessDialog(Theme.of(context).primaryColor);
      }
    } on AuthException catch (e) {
      _showSnackBar(e.message, Colors.red);
    } catch (e) {
      _showSnackBar("Terjadi kesalahan sistem. Silakan coba lagi.", Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.poppins()), 
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeColor = Theme.of(context).primaryColor;

    return Scaffold(
      backgroundColor: darkGreenIAPIM,
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, iconTheme: const IconThemeData(color: Colors.white)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Image.asset('assets/image/logoiapim.png', width: 120, height: 120, fit: BoxFit.contain)),
            Center(child: Text("Daftar Akun Baru", style: GoogleFonts.poppins(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold))),
            const SizedBox(height: 30),
            
            _buildTextField(_namaController, "Nama Lengkap", Icons.person, themeColor),
            const SizedBox(height: 15),
            _buildTextField(_emailController, "Email", Icons.email, themeColor),
            const SizedBox(height: 15),
            _buildTextField(_angkatanController, "Angkatan (Contoh: 2020)", Icons.school, themeColor, isNumber: true, maxLength: 4),
            
            const SizedBox(height: 20),
            Text("Jenis Kelamin", style: GoogleFonts.poppins(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _buildRadioOptionGeneral("Laki-laki", "Laki-laki", _selectedGender, (val) => setState(() => _selectedGender = val), themeColor)),
                const SizedBox(width: 10),
                Expanded(child: _buildRadioOptionGeneral("Perempuan", "Perempuan", _selectedGender, (val) => setState(() => _selectedGender = val), themeColor)),
              ],
            ),

            const SizedBox(height: 20),
            Text("Status Keanggotaan", style: GoogleFonts.poppins(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _buildRadioOptionGeneral("Alumni", "Yes", _alumniState, (val) => setState(() => _alumniState = val!), themeColor)),
                const SizedBox(width: 10),
                Expanded(child: _buildRadioOptionGeneral("Umum", "No", _alumniState, (val) => setState(() => _alumniState = val!), themeColor)),
              ],
            ),
            
            const SizedBox(height: 20),
            _buildTextField(
              _passwordController, 
              "Password (Min. 8 Karakter)", 
              Icons.lock, 
              themeColor, 
              isObscure: _obscurePassword,
              showToggle: true,
              onToggle: () => setState(() => _obscurePassword = !_obscurePassword),
            ),
            const SizedBox(height: 15),
            _buildTextField(
              _confirmPasswordController, 
              "Konfirmasi Password", 
              Icons.lock_reset, 
              themeColor, 
              isObscure: _obscureConfirmPassword,
              showToggle: true,
              onToggle: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
            ),
            
            const SizedBox(height: 35),
            ElevatedButton(
              onPressed: _isLoading ? null : _handleRegister,
              style: ElevatedButton.styleFrom(
                backgroundColor: themeColor, 
                minimumSize: const Size(double.infinity, 55),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _isLoading 
                ? const CircularProgressIndicator(color: Colors.black) 
                : Text("DAFTAR SEKARANG", style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // Widget Radio yang lebih fleksibel (Reusable)
  Widget _buildRadioOptionGeneral(String label, String value, String? groupValue, Function(String) onTap, Color themeColor) {
    bool isSelected = groupValue == value;
    return GestureDetector(
      onTap: () => onTap(value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? themeColor.withOpacity(0.15) : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? themeColor : Colors.white24, width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(isSelected ? Icons.check_circle : Icons.radio_button_unchecked, color: isSelected ? themeColor : Colors.white70, size: 18),
            const SizedBox(width: 8),
            Text(label, style: GoogleFonts.poppins(color: isSelected ? Colors.white : Colors.white70, fontSize: 13, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, Color themeColor, {bool isNumber = false, bool isObscure = false, bool showToggle = false, VoidCallback? onToggle, int? maxLength}) {
    return TextField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      obscureText: isObscure,
      maxLength: maxLength,
      style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        counterText: "",
        labelText: label,
        labelStyle: GoogleFonts.poppins(color: Colors.white70, fontSize: 13),
        prefixIcon: Icon(icon, color: themeColor, size: 20),
        suffixIcon: showToggle ? IconButton(
          icon: Icon(isObscure ? Icons.visibility_off : Icons.visibility, color: Colors.white70, size: 20),
          onPressed: onToggle,
        ) : null,
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 15),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.white24)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: themeColor)),
      ),
    );
  }

  void _showSuccessDialog(Color themeColor) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: darkGreenIAPIM,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text("Pendaftaran Terkirim", style: GoogleFonts.poppins(color: themeColor, fontWeight: FontWeight.bold)),
        content: Text("Akun Anda berhasil dibuat dengan status 'Pending'.\n\nAdmin akan memverifikasi data Anda.", style: GoogleFonts.poppins(color: Colors.white70)),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: themeColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () { Navigator.pop(context); Navigator.pop(context); },
            child: Text("Mengerti", style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }
}