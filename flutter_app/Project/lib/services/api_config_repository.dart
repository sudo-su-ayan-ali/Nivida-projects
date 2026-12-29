import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Dynamically retrieves non-secret publishable gateway keys from the
/// encrypted database vault (`public.get_public_gateway_config`), falling
/// back to `Credential.env` only when offline or unseeded.
class ApiConfigRepository {
  static Future<String> fetchPublicGatewayKey(
    String provider, {
    String? tenantId,
  }) async {
    try {
      final result = await Supabase.instance.client.rpc(
        'get_public_gateway_config',
        params: {
          'p_provider': provider,
          if (tenantId != null) 'p_tenant_id': tenantId,
        },
      );
      if (result is String && result.trim().isNotEmpty) {
        return result.trim();
      }
    } catch (_) {
      // Fall back to Credential.env in offline/test environments.
    }

    try {
      if (dotenv.isInitialized && provider.toLowerCase() == 'razorpay') {
        return dotenv.env['RAZORPAY_KEY_ID']?.trim() ?? '';
      }
    } catch (_) {}

    return '';
  }
}
