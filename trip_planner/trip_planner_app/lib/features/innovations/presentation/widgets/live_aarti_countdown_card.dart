import 'dart:async';
import 'package:flutter/material.dart';
import '../../domain/models/aarti_schedule_model.dart';
import '../../../../app/theme/app_colors.dart';

class LiveAartiCountdownCard extends StatefulWidget {
  final AartiScheduleItem item;
  final VoidCallback? onTap;

  const LiveAartiCountdownCard({
    super.key,
    required this.item,
    this.onTap,
  });

  @override
  State<LiveAartiCountdownCard> createState() => _LiveAartiCountdownCardState();
}

class _LiveAartiCountdownCardState extends State<LiveAartiCountdownCard> {
  late Timer _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = widget.item.timeRemaining;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _remaining = widget.item.timeRemaining;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours}h ${minutes}m ${seconds}s';
    }
    return '${minutes}m ${seconds}s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDoorsClosed = widget.item.isDoorsClosed;
    final isImminent = _remaining.inMinutes <= 30;

    final badgeColor = isDoorsClosed
        ? AppColors.errorRed
        : isImminent
            ? AppColors.marigoldSecondary
            : AppColors.saffronPrimary;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isDoorsClosed ? AppColors.errorRed.withValues(alpha: 0.3) : AppColors.stoneBorder,
        ),
      ),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: badgeColor.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isDoorsClosed ? Icons.door_front_door : Icons.notifications_active,
                          size: 14,
                          color: badgeColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          widget.item.ritualType.title.toUpperCase(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: badgeColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    widget.item.formattedTime,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                widget.item.templeName,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 4),
              Text(
                widget.item.ritualType.description,
                style: TextStyle(
                  fontSize: 12,
                  color: isDoorsClosed ? AppColors.errorRed : AppColors.subtleGrey,
                  fontWeight: isDoorsClosed ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.timer_outlined, size: 16, color: badgeColor),
                      const SizedBox(width: 6),
                      Text(
                        isDoorsClosed ? 'Doors close in:' : 'Begins in:',
                        style: const TextStyle(fontSize: 12, color: AppColors.subtleGrey),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      _formatDuration(_remaining),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                        color: isImminent ? AppColors.saffronPrimary : theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
