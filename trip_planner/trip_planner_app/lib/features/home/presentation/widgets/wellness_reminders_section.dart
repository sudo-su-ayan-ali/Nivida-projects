import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/models/wellness_reminder.dart';
import '../../../../core/services/wellness_reminder_service.dart';

/// Displays OS notification health status, daily water/step toggles,
/// instant/scheduled alarm test actions, and a one-tap Re-sync button.
class BackgroundNotificationsCard extends StatelessWidget {
  final NotificationHealthStatus? health;
  final bool waterEnabled;
  final bool stepEnabled;
  final ValueChanged<bool> onWaterChanged;
  final ValueChanged<bool> onStepChanged;
  final VoidCallback onRequestNotifications;
  final VoidCallback onRequestExactAlarms;
  final VoidCallback onTestInstant;
  final VoidCallback onTestAlarm;
  final VoidCallback onResyncAll;

  const BackgroundNotificationsCard({
    super.key,
    required this.health,
    required this.waterEnabled,
    required this.stepEnabled,
    required this.onWaterChanged,
    required this.onStepChanged,
    required this.onRequestNotifications,
    required this.onRequestExactAlarms,
    required this.onTestInstant,
    required this.onTestAlarm,
    required this.onResyncAll,
  });

  @override
  Widget build(BuildContext context) {
    final status = health;
    final pendingCount = status?.pendingAlarmCount ?? 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.stoneBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.notifications_active_rounded,
                size: 18,
                color: AppColors.saffronPrimary,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Background Notifications',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkSlate,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (pendingCount > 0
                          ? AppColors.satvikGreen
                          : AppColors.subtleGrey)
                      .withAlpha(22),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  pendingCount > 0
                      ? '$pendingCount active'
                      : 'None active',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: pendingCount > 0
                        ? AppColors.satvikGreen
                        : AppColors.subtleGrey,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (status != null) ...[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _StatusPill(
                  icon: status.notificationsEnabled
                      ? Icons.check_circle_rounded
                      : Icons.block_rounded,
                  label: status.notificationsEnabled
                      ? 'Notifications ON'
                      : 'Notifications OFF',
                  ok: status.notificationsEnabled,
                  onTap: status.notificationsEnabled
                      ? null
                      : onRequestNotifications,
                ),
                _StatusPill(
                  icon: status.exactAlarmsAllowed
                      ? Icons.alarm_on_rounded
                      : Icons.warning_amber_rounded,
                  label: status.exactAlarmsAllowed
                      ? 'Exact Alarms Ready'
                      : 'Allow Exact Alarms',
                  ok: status.exactAlarmsAllowed,
                  onTap:
                      status.exactAlarmsAllowed ? null : onRequestExactAlarms,
                ),
                _StatusPill(
                  icon: Icons.schedule_rounded,
                  label: status.timezoneName,
                  ok: true,
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
          ],
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppColors.peacockTeal,
            title: const Text(
              'Water intake alerts',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              '9 AM, 12 PM, 3 PM, 6 PM & 8 PM daily',
              style: TextStyle(fontSize: 11.5),
            ),
            value: waterEnabled,
            onChanged: onWaterChanged,
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppColors.saffronPrimary,
            title: const Text(
              'Daily step goal check-in',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'Evening check-in at 7:00 PM',
              style: TextStyle(fontSize: 11.5),
            ),
            value: stepEnabled,
            onChanged: onStepChanged,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: onTestInstant,
                icon: const Icon(Icons.notifications_none_rounded, size: 16),
                label: const Text('Test Now'),
              ),
              OutlinedButton.icon(
                onPressed: onTestAlarm,
                icon: const Icon(Icons.alarm_rounded, size: 16),
                label: const Text('Test 10s Alarm'),
              ),
              OutlinedButton.icon(
                onPressed: onResyncAll,
                icon: const Icon(Icons.sync_rounded, size: 16),
                label: const Text('Re-sync All'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool ok;
  final VoidCallback? onTap;

  const _StatusPill({
    required this.icon,
    required this.label,
    required this.ok,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = ok ? AppColors.satvikGreen : Colors.deepOrange;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: color.withAlpha(20),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color.withAlpha(70)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Recreated Medicine, Rest & Wellness reminders card with category icons,
/// today/tomorrow trigger indicator, alarm switch, done-today check, edit, and delete.
class PersonalRemindersCard extends StatelessWidget {
  final List<WellnessReminder> reminders;
  final VoidCallback onAdd;
  final ValueChanged<WellnessReminder> onEdit;
  final ValueChanged<WellnessReminder> onDelete;
  final void Function(WellnessReminder reminder, bool enabled) onToggleEnabled;
  final ValueChanged<WellnessReminder> onToggleDoneToday;

  const PersonalRemindersCard({
    super.key,
    required this.reminders,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleEnabled,
    required this.onToggleDoneToday,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.stoneBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.medication_rounded,
                size: 18,
                color: Color(0xFFD32F2F),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Medicine & Rest Reminders',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkSlate,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_alarm_rounded, size: 16),
                label: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (reminders.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F5F0),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.alarm_add_rounded,
                    size: 28,
                    color: AppColors.subtleGrey,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'No medicine or rest reminders set yet.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.darkSlate,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Add daily alerts that fire even when the app is closed.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.subtleGrey,
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.saffronPrimary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: onAdd,
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text('Create First Reminder'),
                  ),
                ],
              ),
            )
          else
            Column(
              children: reminders.map((rem) {
                final doneToday = rem.isCompletedOn(now);
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: rem.enabled
                        ? const Color(0xFFFCFAF6)
                        : const Color(0xFFF3F3F3),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: rem.enabled
                          ? rem.category.color.withAlpha(55)
                          : AppColors.stoneBorder,
                    ),
                  ),
                  child: Column(
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => onEdit(rem),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: rem.category.color.withAlpha(
                                  rem.enabled ? 24 : 12,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                rem.category.icon,
                                size: 20,
                                color: rem.enabled
                                    ? rem.category.color
                                    : AppColors.subtleGrey,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    rem.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: rem.enabled
                                          ? AppColors.darkSlate
                                          : AppColors.subtleGrey,
                                      decoration: doneToday
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Text(
                                        rem.formattedTime,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: rem.enabled
                                              ? AppColors.saffronPrimary
                                              : AppColors.subtleGrey,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '• ${rem.category.label} • ${rem.enabled ? rem.nextFireLabel(now) : 'Paused'}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.subtleGrey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Switch.adaptive(
                              value: rem.enabled,
                              activeThumbColor: AppColors.saffronPrimary,
                              onChanged: (v) => onToggleEnabled(rem, v),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => onToggleDoneToday(rem),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: doneToday
                                    ? AppColors.satvikGreen.withAlpha(24)
                                    : Colors.black.withAlpha(10),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    doneToday
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    size: 14,
                                    color: doneToday
                                        ? AppColors.satvikGreen
                                        : AppColors.subtleGrey,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    doneToday ? 'Taken today' : 'Mark done today',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: doneToday
                                          ? AppColors.satvikGreen
                                          : AppColors.darkSlate,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            tooltip: 'Edit',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => onEdit(rem),
                            icon: const Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: AppColors.subtleGrey,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => onDelete(rem),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: Colors.redAccent,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

/// Opens the Add / Edit Wellness Reminder bottom sheet and returns the saved
/// [WellnessReminder] (or `null` if cancelled).
Future<WellnessReminder?> showWellnessReminderSheet({
  required BuildContext context,
  WellnessReminder? existing,
  required int nextId,
}) async {
  final titleCtrl = TextEditingController(text: existing?.title ?? '');
  final defaultTime = existing != null
      ? TimeOfDay(hour: existing.hour, minute: existing.minute)
      : TimeOfDay.fromDateTime(DateTime.now().add(const Duration(minutes: 5)));
  var pickedTime = defaultTime;
  var category = existing?.category ?? WellnessReminderCategory.medicine;
  String? errorText;

  String formatTod(TimeOfDay t) {
    final h12 = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final p = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '${h12.toString().padLeft(2, '0')}:$m $p';
  }

  final result = await showModalBottomSheet<WellnessReminder>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.pureWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                existing == null ? 'New Wellness Reminder' : 'Edit Reminder',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.darkSlate,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                autofocus: existing == null,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Reminder name',
                  hintText: 'e.g. BP tablet, Afternoon rest, Electrolyte',
                  errorText: errorText,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (_) {
                  if (errorText != null) setSheet(() => errorText = null);
                },
              ),
              const SizedBox(height: 12),
              const Text(
                'Category',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.subtleGrey,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: WellnessReminderCategory.values.map((cat) {
                  final selected = cat == category;
                  return ChoiceChip(
                    avatar: Icon(
                      cat.icon,
                      size: 16,
                      color: selected ? Colors.white : cat.color,
                    ),
                    label: Text(cat.label),
                    selected: selected,
                    selectedColor: cat.color,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppColors.darkSlate,
                    ),
                    onSelected: (_) => setSheet(() => category = cat),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () async {
                  final next = await showTimePicker(
                    context: ctx,
                    initialTime: pickedTime,
                  );
                  if (next != null) setSheet(() => pickedTime = next);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.saffronPrimary.withAlpha(16),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.saffronPrimary.withAlpha(80),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.alarm_rounded,
                        color: AppColors.saffronPrimary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          formatTod(pickedTime),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.darkSlate,
                          ),
                        ),
                      ),
                      const Text(
                        'Change time',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.saffronPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: const [
                  ('Morning', 8, 0),
                  ('Afternoon', 14, 0),
                  ('Evening', 19, 0),
                  ('Night', 21, 30),
                ].map((preset) {
                  return ActionChip(
                    label: Text(
                      '${preset.$1} (${preset.$2.toString().padLeft(2, '0')}:${preset.$3.toString().padLeft(2, '0')})',
                      style: const TextStyle(fontSize: 11),
                    ),
                    onPressed: () {
                      setSheet(
                        () => pickedTime =
                            TimeOfDay(hour: preset.$2, minute: preset.$3),
                      );
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.saffronPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                onPressed: () {
                  final title = titleCtrl.text.trim();
                  if (title.isEmpty) {
                    setSheet(() => errorText = 'Please enter a reminder name.');
                    return;
                  }
                  Navigator.pop(
                    ctx,
                    (existing ??
                            WellnessReminder(
                              id: nextId,
                              title: title,
                              category: category,
                              hour: pickedTime.hour,
                              minute: pickedTime.minute,
                            ))
                        .copyWith(
                      title: title,
                      category: category,
                      hour: pickedTime.hour,
                      minute: pickedTime.minute,
                      enabled: true,
                      clearCompletedDate: existing == null,
                    ),
                  );
                },
                icon: const Icon(Icons.alarm_on_rounded, size: 18),
                label: Text(
                  existing == null ? 'Save & Set Alarm' : 'Update Alarm',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  await Future<void>.delayed(const Duration(milliseconds: 250));
  titleCtrl.dispose();
  return result;
}
