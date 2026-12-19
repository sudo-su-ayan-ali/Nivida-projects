import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/theme/app_colors.dart';
import '../networking/supabase_client.dart';

class OfficialNoticeItem {
  final String id;
  final String title;
  final String body;
  final String destinationName;
  final String severity;
  final String sourceName;
  final DateTime createdAt;

  const OfficialNoticeItem({
    required this.id,
    required this.title,
    required this.body,
    required this.destinationName,
    required this.severity,
    required this.sourceName,
    required this.createdAt,
  });

  factory OfficialNoticeItem.fromJson(Map<String, dynamic> json) {
    return OfficialNoticeItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      destinationName: json['destination_name'] as String? ?? 'Pan-India',
      severity: json['severity'] as String? ?? 'info',
      sourceName: json['source_name'] as String? ?? '',
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class SponsoredAdItem {
  final String id;
  final String title;
  final String sponsorName;
  final String placement;
  final String destinationName;
  final String? imageUrl;
  final String? targetUrl;

  const SponsoredAdItem({
    required this.id,
    required this.title,
    required this.sponsorName,
    required this.placement,
    required this.destinationName,
    this.imageUrl,
    this.targetUrl,
  });

  factory SponsoredAdItem.fromJson(Map<String, dynamic> json) {
    return SponsoredAdItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      sponsorName: json['sponsor_name'] as String? ?? '',
      placement: json['placement'] as String? ?? 'explore',
      destinationName: json['destination_name'] as String? ?? 'Pan-India',
      imageUrl: json['image_url'] as String?,
      targetUrl: json['target_url'] as String?,
    );
  }
}

final officialNoticesProvider = FutureProvider<List<OfficialNoticeItem>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return const [];
  try {
    final rows = await client
        .from('official_notices')
        .select('id, title, body, destination_name, severity, source_name, created_at')
        .eq('is_active', true)
        .order('created_at', ascending: false)
        .limit(5);
    return (rows as List)
        .map((r) => OfficialNoticeItem.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  } catch (_) {
    return const [];
  }
});

final activeSponsoredAdsProvider =
    FutureProvider.family<List<SponsoredAdItem>, String>((ref, placement) async {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return const [];
  try {
    final rows = await client
        .from('sponsored_ads')
        .select('id, title, sponsor_name, placement, destination_name, image_url, target_url')
        .eq('is_active', true)
        .eq('placement', placement)
        .order('created_at', ascending: false)
        .limit(5);
    return (rows as List)
        .map((r) => SponsoredAdItem.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  } catch (_) {
    return const [];
  }
});

class PlatformSyncService {
  static Future<bool> submitSupportReport({
    required SupabaseClient? client,
    required String targetType,
    required String targetId,
    required String reason,
  }) async {
    if (client == null || reason.trim().isEmpty) return false;
    final user = client.auth.currentUser;
    if (user == null) return false;
    await client.from('support_reports').insert({
      'reporter_id': user.id,
      'reporter_email': user.email ?? '',
      'target_type': targetType,
      'target_id': targetId,
      'reason': reason.trim(),
      'status': 'open',
    });
    return true;
  }
}

/// Compact banner rendered in the app whenever Admin publishes an active Official Notice.
class OfficialNoticesBanner extends ConsumerWidget {
  const OfficialNoticesBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final noticesAsync = ref.watch(officialNoticesProvider);
    return noticesAsync.maybeWhen(
      data: (notices) {
        if (notices.isEmpty) return const SizedBox.shrink();
        final top = notices.first;
        final isUrgent = top.severity == 'urgent';
        final color = isUrgent ? AppColors.errorRed : AppColors.saffronPrimary;
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: color.withAlpha(20),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withAlpha(90)),
          ),
          child: Row(
            children: [
              Icon(Icons.campaign_rounded, color: color, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${top.destinationName} • ${top.title}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: color,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      top.body,
                      style: const TextStyle(fontSize: 11.5),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh_rounded, size: 16),
                tooltip: 'Refresh notices',
                onPressed: () => ref.invalidate(officialNoticesProvider),
              ),
            ],
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

/// Compact sponsored placement card synced from Admin -> Sponsored Ads.
class SponsoredAdBannerCard extends ConsumerWidget {
  final String placement;
  const SponsoredAdBannerCard({super.key, this.placement = 'explore'});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adsAsync = ref.watch(activeSponsoredAdsProvider(placement));
    return adsAsync.maybeWhen(
      data: (ads) {
        if (ads.isEmpty) return const SizedBox.shrink();
        final ad = ads.first;
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.satvikGreen.withAlpha(16),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.satvikGreen.withAlpha(70)),
          ),
          child: Row(
            children: [
              const Icon(Icons.workspace_premium_rounded,
                  color: AppColors.satvikGreen, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'SPONSORED • ${ad.sponsorName}',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppColors.satvikGreen,
                        letterSpacing: 0.4,
                      ),
                    ),
                    Text(
                      ad.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      ad.destinationName,
                      style: const TextStyle(fontSize: 11, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

/// Dialog letting any signed-in user send a support ticket or content report to Admin -> Support Queue.
Future<void> showSupportReportDialog(
  BuildContext context,
  WidgetRef ref, {
  String targetType = 'support',
  String targetId = 'app',
}) async {
  final reasonCtrl = TextEditingController();
  var selectedType = targetType;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDState) => AlertDialog(
        title: const Text('Report / Contact Support'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: selectedType,
              decoration: const InputDecoration(labelText: 'Category'),
              items: const [
                DropdownMenuItem(value: 'support', child: Text('General Support')),
                DropdownMenuItem(value: 'story', child: Text('Flag Story / Reel')),
                DropdownMenuItem(value: 'business', child: Text('Report Business')),
                DropdownMenuItem(value: 'payment', child: Text('Payment / Wallet Issue')),
              ],
              onChanged: (v) => setDState(() => selectedType = v ?? 'support'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reasonCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Describe the issue',
                hintText: 'Your message goes directly to the Admin Support Queue.',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final text = reasonCtrl.text.trim();
              if (text.isEmpty) return;
              Navigator.pop(ctx);
              try {
                final ok = await PlatformSyncService.submitSupportReport(
                  client: ref.read(supabaseClientProvider),
                  targetType: selectedType,
                  targetId: targetId,
                  reason: text,
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? 'Sent to Admin Support Queue!'
                            : 'Please sign in to submit a report.',
                      ),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Could not send report: $e')),
                  );
                }
              }
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    ),
  );
}
