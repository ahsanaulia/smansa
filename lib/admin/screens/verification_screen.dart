import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final supabase = Supabase.instance.client;

  // Fungsi untuk mengambil data alumni yang statusnya 'pending'
  Stream<List<Map<String, dynamic>>> _getPendingAlumni() {
    return supabase
        .from('alumni')
        .stream(primaryKey: ['id'])
        .eq('status', 'pending');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verifikasi Alumni Baru')),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _getPendingAlumni(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final pendingList = snapshot.data!;
          if (pendingList.isEmpty) {
            return const Center(child: Text('Tidak ada pendaftar baru.'));
          }

          return ListView.builder(
            itemCount: pendingList.length,
            itemBuilder: (context, index) {
              final alumni = pendingList[index];
              return Card(
                margin: const EdgeInsets.all(8),
                child: ListTile(
                  title: Text(alumni['Nama Lengkap'] ?? 'Tanpa Nama'),
                  subtitle: Text('Tahun Masuk: ${alumni['Tahun Masuk']}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.check_circle, color: Colors.green),
                        onPressed: () => _updateStatus(alumni['id'], 'verified'),
                      ),
                      IconButton(
                        icon: const Icon(Icons.cancel, color: Colors.red),
                        onPressed: () => _updateStatus(alumni['id'], 'rejected'),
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

  Future<void> _updateStatus(int id, String status) async {
    await supabase.from('alumni').update({'status': status}).eq('id', id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Alumni berhasil di-$status')),
    );
  }
}