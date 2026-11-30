
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize Supabase using Firebase Authentication
  await Supabase.initialize(
    url: 'https://qjjitopymxspjnmcqjxp.supabase.co',
    publishableKey: 'sb_publishable_AfACEo76uo8okbvqNSevyQ_ng1nNULc',
    accessToken: () async {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        return null;
      }

      // Ambil token Firebase terbaru.
      final token = await user.getIdToken();

      debugPrint(
        'DayFlow Supabase Auth: Firebase token tersedia = ${token != null}',
      );

      return token;
    },
  );

  runApp(const DayFlowApp());
}
