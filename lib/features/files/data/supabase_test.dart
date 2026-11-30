
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseTest {
  static Future<void> checkConnection() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        debugPrint('Firebase: Belum login');
        return;
      }

      final token = await user.getIdToken();

      if (token == null) {
        debugPrint('Firebase: Token tidak tersedia');
        return;
      }

      debugPrint('Firebase UID: ${user.uid}');
      debugPrint('Firebase Token: Tersedia');

      final supabase = Supabase.instance.client;

      final result = await supabase.storage
          .from('dayflow-files')
          .list(path: user.uid);

      debugPrint('Supabase: Berhasil mengakses bucket');
      debugPrint('Jumlah file: ${result.length}');
    } catch (e) {
      debugPrint('Supabase Test Error: $e');
    }
  }
}
