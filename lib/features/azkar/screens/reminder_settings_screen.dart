import 'package:flutter/material.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';

/// إعداد التذكير اليومي بأذكار الصباح والمساء (إشعارات محلية بلا إنترنت).
class ReminderSettingsScreen extends StatefulWidget {
  const ReminderSettingsScreen({super.key});

  @override
  State<ReminderSettingsScreen> createState() => _ReminderSettingsScreenState();
}

class _ReminderSettingsScreenState extends State<ReminderSettingsScreen> {
  final _service = NotificationService.instance;
  late ReminderSetting _morning = _service.morning;
  late ReminderSetting _evening = _service.evening;
  bool _busy = false;

  Future<void> _setEnabled({required bool morning, required bool value}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (value) {
        final granted = await _service.requestPermission();
        if (!granted) {
          if (mounted) showSnack(context, S.of(context).permissionDenied);
          return;
        }
      }
      if (morning) {
        _morning = ReminderSetting(enabled: value, minutesOfDay: _morning.minutesOfDay);
        await _service.saveMorning(_morning);
      } else {
        _evening = ReminderSetting(enabled: value, minutesOfDay: _evening.minutesOfDay);
        await _service.saveEvening(_evening);
      }
      if (mounted) showSnack(context, value ? S.of(context).reminderOn : S.of(context).reminderOff);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickTime({required bool morning}) async {
    final current = morning ? _morning : _evening;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
      helpText: morning ? S.of(context).morningReminderTime : S.of(context).eveningReminderTime,
    );
    if (picked == null || !mounted) return;
    final updated = ReminderSetting(
      enabled: current.enabled,
      minutesOfDay: picked.hour * 60 + picked.minute,
    );
    if (morning) {
      _morning = updated;
      await _service.saveMorning(updated);
    } else {
      _evening = updated;
      await _service.saveEvening(updated);
    }
    if (mounted) setState(() {});
  }

  String _format(ReminderSetting s) =>
      MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay(hour: s.hour, minute: s.minute));

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.azkarReminders)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ReminderCard(
            icon: Icons.wb_sunny_rounded,
            title: s.morningAzkar,
            time: _format(_morning),
            enabled: _morning.enabled,
            busy: _busy,
            onToggle: (v) => _setEnabled(morning: true, value: v),
            onPickTime: () => _pickTime(morning: true),
          ),
          const SizedBox(height: 12),
          _ReminderCard(
            icon: Icons.nightlight_round,
            title: s.eveningAzkar,
            time: _format(_evening),
            enabled: _evening.enabled,
            busy: _busy,
            onToggle: (v) => _setEnabled(morning: false, value: v),
            onPickTime: () => _pickTime(morning: false),
          ),
          const SizedBox(height: 12),
          const _DhikrCard(),
          const SizedBox(height: 16),
          Text(
            s.reminderInfo,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.7),
          ),
        ],
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.icon,
    required this.title,
    required this.time,
    required this.enabled,
    required this.busy,
    required this.onToggle,
    required this.onPickTime,
  });

  final IconData icon;
  final String title;
  final String time;
  final bool enabled;
  final bool busy;
  final ValueChanged<bool> onToggle;
  final VoidCallback onPickTime;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Container(
      decoration: cardDecoration(context, highlighted: enabled),
      child: Column(
        children: [
          SwitchListTile(
            secondary: Icon(icon, color: AppColors.gold),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(enabled ? s.on : s.off),
            value: enabled,
            onChanged: busy ? null : onToggle,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.schedule_rounded),
            title: Text(s.reminderTime),
            trailing: Text(time, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            onTap: onPickTime,
          ),
        ],
      ),
    );
  }
}


/// الذكر الدوري: كل ربع/نصف ساعة/ساعة بين وقتين.
class _DhikrCard extends StatefulWidget {
  const _DhikrCard();

  @override
  State<_DhikrCard> createState() => _DhikrCardState();
}

class _DhikrCardState extends State<_DhikrCard> {
  final _service = NotificationService.instance;

  String _fmt(int m) => MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay(hour: m ~/ 60, minute: m % 60));

  Future<void> _pick({required bool from}) async {
    final cur = from ? _service.dhikrFrom : _service.dhikrTo;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: cur ~/ 60, minute: cur % 60));
    if (t == null) return;
    final m = t.hour * 60 + t.minute;
    await (from ? _service.saveDhikr(from: m) : _service.saveDhikr(to: m));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final on = _service.dhikrOn;
    return Container(
      decoration: cardDecoration(context),
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.favorite_rounded, color: AppColors.gold),
            title: Text(s.dhikrSetting, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(s.dhikrSettingDesc),
            value: on,
            onChanged: (v) async {
              if (v && !await _service.requestPermission()) {
                if (context.mounted) showSnack(context, s.permissionDenied);
                return;
              }
              await _service.saveDhikr(on: v);
              if (mounted) setState(() {});
            },
          ),
          if (on) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Wrap(
                spacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (final m in const [15, 30, 60])
                    ChoiceChip(
                      label: Text(s.dhikrEvery(m)),
                      selected: _service.dhikrInterval == m,
                      onSelected: (_) async {
                        await _service.saveDhikr(interval: m);
                        if (mounted) setState(() {});
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => _pick(from: true),
                    icon: const Icon(Icons.wb_sunny_outlined, size: 18),
                    label: Text('${s.dhikrFromLabel} ${_fmt(_service.dhikrFrom)}'),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => _pick(from: false),
                    icon: const Icon(Icons.bedtime_outlined, size: 18),
                    label: Text('${s.dhikrToLabel} ${_fmt(_service.dhikrTo)}'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
