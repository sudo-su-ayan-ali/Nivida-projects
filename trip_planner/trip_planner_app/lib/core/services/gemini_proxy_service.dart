import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Routes all Gemini AI requests through the server-side `gemini-proxy`
/// Supabase Edge Function so `GEMINI_API_KEY` never leaves the server.
class GeminiProxyService {
  /// Invokes `gemini-proxy` with a Gemini `generateContent` payload and
  /// returns the decoded JSON response map, or `null` on failure.
  static Future<Map<String, dynamic>?> generateContent({
    required List<Map<String, dynamic>> contents,
    Map<String, dynamic>? systemInstruction,
    Map<String, dynamic>? generationConfig,
    String model = 'gemini-3.5-flash-lite',
    SupabaseClient? client,
  }) async {
    try {
      final supabase = client ?? Supabase.instance.client;
      final payload = <String, dynamic>{
        'model': model,
        'contents': contents,
        if (systemInstruction != null) 'systemInstruction': systemInstruction,
        if (generationConfig != null) 'generationConfig': generationConfig,
      };

      final response = await supabase.functions.invoke(
        'gemini-proxy',
        body: payload,
      );

      if (response.status != 200) {
        debugPrint('GeminiProxyService: HTTP ${response.status}');
        return null;
      }

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return data;
      }
      if (data is String && data.isNotEmpty) {
        final decoded = jsonDecode(data);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      }
    } catch (e) {
      debugPrint('GeminiProxyService error: $e');
    }
    return null;
  }
}
