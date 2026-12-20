import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/services/wellness_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(WellnessService.instance.initialize());

  const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://yiqmlpzmkujjytomxkme.supabase.co',
  );
  const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InlpcW1scHpta3Vqanl0b214a21lIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTM2ODQ2MTAsImV4cCI6MjEwOTI2MDYxMH0.WknjnnqvJAx99_tudQCXXYFRVZymyxXLSP-I_79r_2I',
  );

  if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        // ignore: deprecated_member_use
        anonKey: supabaseAnonKey,
      );
    } catch (_) {
      // In case already initialized in test environments
    }
  }

  runApp(const ProviderScope(child: BharatYatraApp()));
}
