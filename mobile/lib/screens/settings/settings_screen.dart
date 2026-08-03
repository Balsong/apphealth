import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/notification_service.dart';
import '../../theme/app_theme.dart';

// Simple persisted prefs using in-memory state (survives hot-reload, resets on cold restart)
// A real app would use shared_preferences, but avoids adding a new dependency.
final notifWorkoutProvider = StateProvider<bool>((ref) => true);
final notifWaterProvider = StateProvider<bool>((ref) => true);
final notifHourProvider = StateProvider<int>((ref) => 9);
final weightUnitProvider = StateProvider<String>((ref) => 'kg');

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifWorkout = ref.watch(notifWorkoutProvider);
    final notifWater = ref.watch(notifWaterProvider);
    final notifHour = ref.watch(notifHourProvider);
    final weightUnit = ref.watch(weightUnitProvider);

    return Scaffold(
      backgroundColor: bgColor(context),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: cardColor(context),
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 3, offset: const Offset(0, 1))],
                      ),
                      child: Icon(Icons.chevron_left_rounded, size: 26, color: textPrimary(context)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text('Settings', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: textPrimary(context))),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionHeader('Notifications', context),
                    const SizedBox(height: 8),
                    _SettingsCard(children: [
                      _ToggleRow(
                        icon: Icons.fitness_center_rounded,
                        iconColor: AppColors.primary,
                        label: 'Workout reminder',
                        subtitle: 'Daily at ${_hourLabel(notifHour)}',
                        value: notifWorkout,
                        onChanged: (v) {
                          ref.read(notifWorkoutProvider.notifier).state = v;
                          if (v) {
                            NotificationService.scheduleWorkoutReminder();
                          } else {
                            NotificationService.cancelWorkoutReminder();
                          }
                        },
                        context: context,
                      ),
                      _Divider(context),
                      _ToggleRow(
                        icon: Icons.water_drop_rounded,
                        iconColor: AppColors.primary,
                        label: 'Water reminder',
                        subtitle: 'Every 2 hours',
                        value: notifWater,
                        onChanged: (v) {
                          ref.read(notifWaterProvider.notifier).state = v;
                          if (v) {
                            NotificationService.scheduleWaterReminder();
                          } else {
                            NotificationService.cancelWaterReminder();
                          }
                        },
                        context: context,
                      ),
                      if (notifWorkout) ...[
                        _Divider(context),
                        _HourPickerRow(
                          label: 'Reminder time',
                          hour: notifHour,
                          onChanged: (h) => ref.read(notifHourProvider.notifier).state = h,
                          context: context,
                        ),
                      ],
                    ]),
                    const SizedBox(height: 22),

                    _SectionHeader('Units', context),
                    const SizedBox(height: 8),
                    _SettingsCard(children: [
                      _SegmentRow(
                        label: 'Weight unit',
                        icon: Icons.monitor_weight_outlined,
                        iconColor: AppColors.orange,
                        options: const ['kg', 'lbs'],
                        selected: weightUnit,
                        onChanged: (v) => ref.read(weightUnitProvider.notifier).state = v,
                        context: context,
                      ),
                    ]),
                    const SizedBox(height: 22),

                    _SectionHeader('About', context),
                    const SizedBox(height: 8),
                    _SettingsCard(children: [
                      _InfoRow(
                        icon: Icons.info_outline_rounded,
                        iconColor: AppColors.primary,
                        label: 'Version',
                        value: '1.0.0',
                        context: context,
                      ),
                      _Divider(context),
                      _InfoRow(
                        icon: Icons.lock_outline_rounded,
                        iconColor: AppColors.green,
                        label: 'Privacy',
                        value: 'Video never leaves your device',
                        context: context,
                      ),
                    ]),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _hourLabel(int h) {
    final period = h < 12 ? 'AM' : 'PM';
    final display = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$display:00 $period';
  }
}

Widget _SectionHeader(String text, BuildContext context) => Text(
  text,
  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textSecondaryColor(context)),
);

Widget _Divider(BuildContext context) => Container(
  height: 1,
  color: separatorColor(context),
);

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor(context),
        borderRadius: BorderRadius.circular(AppRadius.cardLg),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 2, offset: const Offset(0, 1))],
      ),
      child: Column(children: children),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String subtitle;
  final bool value;
  final void Function(bool) onChanged;
  final BuildContext context;
  const _ToggleRow({required this.icon, required this.iconColor, required this.label, required this.subtitle, required this.value, required this.onChanged, required this.context});

  @override
  Widget build(BuildContext ctx) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 16, color: textPrimary(context))),
                Text(subtitle, style: TextStyle(fontSize: 13, color: textSecondaryColor(context))),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

class _HourPickerRow extends StatelessWidget {
  final String label;
  final int hour;
  final void Function(int) onChanged;
  final BuildContext context;
  const _HourPickerRow({required this.label, required this.hour, required this.onChanged, required this.context});

  @override
  Widget build(BuildContext ctx) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: TextStyle(fontSize: 16, color: textPrimary(context))),
          ),
          GestureDetector(
            onTap: () async {
              final picked = await showTimePicker(
                context: ctx,
                initialTime: TimeOfDay(hour: hour, minute: 0),
                builder: (ctx, child) => MediaQuery(data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: false), child: child!),
              );
              if (picked != null) onChanged(picked.hour);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                SettingsScreen._hourLabel(hour),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.primary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentRow extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color iconColor;
  final List<String> options;
  final String selected;
  final void Function(String) onChanged;
  final BuildContext context;
  const _SegmentRow({required this.label, required this.icon, required this.iconColor, required this.options, required this.selected, required this.onChanged, required this.context});

  @override
  Widget build(BuildContext ctx) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(color: iconColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: TextStyle(fontSize: 16, color: textPrimary(context)))),
          Row(
            children: options.map((opt) {
              final active = selected == opt;
              return GestureDetector(
                onTap: () => onChanged(opt),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  margin: const EdgeInsets.only(left: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: active ? AppColors.primary : Colors.black.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(opt, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: active ? Colors.white : textSecondaryColor(context))),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final BuildContext context;
  const _InfoRow({required this.icon, required this.iconColor, required this.label, required this.value, required this.context});

  @override
  Widget build(BuildContext ctx) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(color: iconColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: TextStyle(fontSize: 16, color: textPrimary(context)))),
          Text(value, style: TextStyle(fontSize: 14, color: textSecondaryColor(context))),
        ],
      ),
    );
  }
}
