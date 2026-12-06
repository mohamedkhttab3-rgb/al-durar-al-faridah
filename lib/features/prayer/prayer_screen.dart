import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/strings.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/hijri_date.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/services/system_settings.dart';
import '../azkar/screens/reminder_settings_screen.dart';
import 'location_picker_screen.dart';
import 'prayer_controller.dart';
import 'prayer_logic.dart';

/// مواقيت الصلاة: أوقات اليوم، الصلاة القادمة، الموقع، طريقة الحساب، وتنبيه الأذان.
class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  Timer? _tick;
  DateTime _now = DateTime.now();
  bool _exactOk = true;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    _checkExact();
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _checkExact() async {
    final ok = await NotificationService.instance.canScheduleExact();
    if (mounted) setState(() => _exactOk = ok);
  }

  String _time(DateTime t) => MaterialLocalizations.of(context)
      .formatTimeOfDay(TimeOfDay.fromDateTime(t), alwaysUse24HourFormat: false);

  void _openLocation() =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LocationPickerScreen()));

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.watch<PrayerController>();
    final today = c.dayFor(_now);
    final next = c.nextPrayer(_now);
    final hijri = HijriDate.fromGregorian(_now, adjustDays: c.hijriAdjust);
    final gregorian = MaterialLocalizations.of(context).formatFullDate(_now);

    return Scaffold(
      appBar: AppBar(title: Text(s.prayerTimes)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          _HeaderCard(
            place: c.hasLocation ? c.place : null,
            gregorian: gregorian,
            hijri: hijri == null ? null : s.hijri(hijri),
            next: next,
            now: _now,
            onLocation: _openLocation,
            timeText: _time,
          ),
          if (!c.hasLocation) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: cardDecoration(context, highlighted: true),
              child: Column(
                children: [
                  Text(s.setLocationPrompt, textAlign: TextAlign.center),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: _openLocation,
                    icon: const Icon(Icons.location_on_rounded),
                    label: Text(s.location),
                  ),
                ],
              ),
            ),
          ] else if (today != null) ...[
            SectionTitle(s.todayPrayerTimes),
            Container(
              decoration: cardDecoration(context),
              child: Column(
                children: [
                  _row(context, s, c, icon: Icons.nights_stay_rounded, label: s.prayerName(PrayerKind.fajr),
                      time: today.fajr, kind: PrayerKind.fajr, isNext: next?.kind == PrayerKind.fajr),
                  const Divider(height: 1),
                  _row(context, s, c, icon: Icons.wb_twilight_rounded, label: s.sunrise, time: today.sunrise,
                      kind: null, isNext: next?.isSunrise == true),
                  const Divider(height: 1),
                  _row(context, s, c, icon: Icons.wb_sunny_rounded, label: s.prayerName(PrayerKind.dhuhr),
                      time: today.dhuhr, kind: PrayerKind.dhuhr, isNext: next?.kind == PrayerKind.dhuhr),
                  const Divider(height: 1),
                  _row(context, s, c, icon: Icons.wb_sunny_outlined, label: s.prayerName(PrayerKind.asr),
                      time: today.asr, kind: PrayerKind.asr, isNext: next?.kind == PrayerKind.asr),
                  const Divider(height: 1),
                  _row(context, s, c, icon: Icons.wb_twilight, label: s.prayerName(PrayerKind.maghrib),
                      time: today.maghrib, kind: PrayerKind.maghrib, isNext: next?.kind == PrayerKind.maghrib),
                  const Divider(height: 1),
                  _row(context, s, c, icon: Icons.dark_mode_rounded, label: s.prayerName(PrayerKind.isha),
                      time: today.isha, kind: PrayerKind.isha, isNext: next?.kind == PrayerKind.isha),
                ],
              ),
            ),
          ],
          SectionTitle(s.adhanTitleSetting),
          if (kIsWeb)
            const _WebAlertsNote()
          else
            _AdhanCard(exactOk: _exactOk, onExactChanged: _checkExact),
          SectionTitle(s.methodsSection),
          _MethodCard(),
          const SizedBox(height: 14),
          Text(s.timesNote, style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.7)),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    S s,
    PrayerController c, {
    required IconData icon,
    required String label,
    required DateTime time,
    required PrayerKind? kind,
    required bool isNext,
  }) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      color: isNext ? AppColors.gold.withAlpha(28) : null,
      child: ListTile(
        leading: Icon(icon, color: isNext ? AppColors.gold : primary),
        title: Text(label, style: TextStyle(fontWeight: isNext ? FontWeight.w800 : FontWeight.w600)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _time(time),
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: isNext ? AppColors.gold : null),
            ),
            if (kind != null && c.adhanOn) ...[
              const SizedBox(width: 4),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: s.adhanForPrayers,
                icon: Icon(
                  c.adhanPrayers.contains(kind) ? Icons.notifications_active_rounded : Icons.notifications_off_outlined,
                  color: c.adhanPrayers.contains(kind) ? AppColors.gold : null,
                ),
                onPressed: () => c.setAdhanPrayer(kind, !c.adhanPrayers.contains(kind)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.place,
    required this.gregorian,
    required this.hijri,
    required this.next,
    required this.now,
    required this.onLocation,
    required this.timeText,
  });

  final String? place;
  final String gregorian;
  final String? hijri;
  final NextPrayer? next;
  final DateTime now;
  final VoidCallback onLocation;
  final String Function(DateTime) timeText;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final n = next;
    String title = s.nextPrayerLabel;
    String? big;
    String? remaining;
    if (n != null) {
      big = n.isSunrise ? s.sunrise : s.prayerName(n.kind!);
      final diff = n.time.difference(now);
      final mins = diff.inMinutes < 0 ? 0 : diff.inMinutes;
      remaining = '${s.nextIn(s.hoursMinutes(mins ~/ 60, mins % 60))} • ${timeText(n.time)}';
    }
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.emeraldDeep, AppColors.emerald],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.gold.withAlpha(120)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on_rounded, color: AppColors.goldSoft, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  place ?? s.setLocationPrompt,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                onPressed: onLocation,
                style: TextButton.styleFrom(foregroundColor: AppColors.goldSoft),
                child: Text(place == null ? s.location : s.chooseCity),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(gregorian, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          if (hijri != null)
            Text(hijri!, style: const TextStyle(color: AppColors.goldSoft, fontSize: 15, fontWeight: FontWeight.w700)),
          if (big != null) ...[
            const SizedBox(height: 14),
            Text(title, style: const TextStyle(color: Colors.white70, fontSize: 13)),
            Text(big, style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
            Text(remaining!, style: const TextStyle(color: AppColors.goldSoft, fontSize: 14)),
          ],
        ],
      ),
    );
  }
}

class _AdhanCard extends StatelessWidget {
  const _AdhanCard({required this.exactOk, required this.onExactChanged});

  final bool exactOk;
  final VoidCallback onExactChanged;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.watch<PrayerController>();
    final service = NotificationService.instance;
    return Container(
      decoration: cardDecoration(context),
      child: Column(
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.notifications_active_rounded, color: AppColors.gold),
            title: Text(s.adhanTitleSetting),
            subtitle: Text(c.adhanOn && !c.hasLocation ? s.adhanNeedsLocation : s.adhanSubtitle),
            value: c.adhanOn,
            onChanged: (v) async {
              if (v && !c.hasLocation) {
                showSnack(context, s.adhanNeedsLocation);
                return;
              }
              final ok = await c.setAdhanOn(v);
              if (!context.mounted) return;
              if (!ok) {
                showSnack(context, s.permissionDenied);
              } else {
                showSnack(context, v ? s.adhanEnabled : s.adhanDisabled);
                onExactChanged();
                // حتى لا يوقف النظام الأذان لتوفير البطارية
                if (v && await SystemSettings.batteryUnrestricted() == false) {
                  await SystemSettings.requestBatteryUnrestricted();
                }
              }
            },
          ),
          if (c.adhanOn) ...[
            const Divider(height: 1),
            SwitchListTile(
              secondary: const Icon(Icons.volume_up_rounded),
              title: Text(s.adhanSoundSetting),
              subtitle: service.adhanSoundBundled ? null : Text(s.adhanSoundMissing),
              value: c.adhanSound,
              onChanged: c.setAdhanSound,
            ),
            if (c.adhanSound && service.selectableFajr.isNotEmpty) ...[
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.wb_twilight_rounded, color: AppColors.gold),
                title: Text(s.fajrMuezzinTitle),
                subtitle: Text(s.muezzinName(c.fajrMuezzin)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _pickMuezzin(context, s.fajrMuezzinTitle, service.selectableFajr, c.fajrMuezzin,
                    c.setFajrMuezzin),
              ),
            ],
            if (c.adhanSound && service.selectableMuezzins.isNotEmpty) ...[
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.mosque_rounded, color: AppColors.gold),
                title: Text(s.muezzinTitle),
                subtitle: Text(s.muezzinName(c.muezzin)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () =>
                    _pickMuezzin(context, s.muezzinTitle, service.selectableMuezzins, c.muezzin, c.setMuezzin),
              ),
            ],
            const Divider(height: 1),
            SwitchListTile(
              secondary: const Icon(Icons.groups_rounded),
              title: Text(s.iqamaSetting),
              subtitle: Text(s.iqamaSubtitle),
              value: c.iqamaOn,
              onChanged: c.setIqamaOn,
            ),
            if (c.iqamaOn)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final k in PrayerKind.values)
                      ActionChip(
                        label: Text('${s.prayerName(k)} ${s.iqamaMinutes(c.iqamaMinutes(k))}'),
                        onPressed: () => _editIqama(context, c, k),
                      ),
                  ],
                ),
              ),
            const Divider(height: 1),
            SwitchListTile(
              secondary: const Icon(Icons.auto_stories_rounded),
              title: Text(s.afterAzkarSetting),
              subtitle: Text(s.afterAzkarSubtitle),
              value: c.afterAzkarOn,
              onChanged: c.setAfterAzkarOn,
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.wb_sunny_outlined),
              title: Text(s.morningEveningReminders),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const ReminderSettingsScreen())),
            ),
            const Divider(height: 1),
            const _AdhanHealth(),
            if (!exactOk) ...[
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.alarm_on_rounded, color: AppColors.gold),
                title: Text(s.adhanExactNeeded, style: const TextStyle(fontSize: 13.5, height: 1.6)),
                trailing: TextButton(
                  onPressed: () async {
                    await service.requestExactAlarms();
                    await c.rescheduleAdhan();
                    onExactChanged();
                  },
                  child: Text(s.adhanExactAllow),
                ),
              ),
            ],
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.play_circle_outline_rounded),
              title: Text(s.adhanTest),
              onTap: () => service.showAdhanTest(withSound: c.adhanSound, t: s, sound: c.muezzin),
            ),
            if (c.adhanSound && service.bundledMuezzins.contains(NotificationService.iqamaSound))
              ListTile(
                leading: const Icon(Icons.play_circle_outline_rounded),
                title: Text(s.iqamaTest),
                onTap: () => service.showAdhanTest(withSound: true, t: s, sound: NotificationService.iqamaSound),
              ),
          ],
        ],
      ),
    );
  }

  /// قائمة اختيار المؤذن مع زر تجربة لكل صوت.
  static Future<void> _pickMuezzin(BuildContext context, String title, List<String> keys, String current,
      Future<void> Function(String) onPick) {
    final s = S.of(context);
    final service = NotificationService.instance;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 6),
                child: Text(s.chooseMuezzin, style: Theme.of(ctx).textTheme.bodySmall),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final k in keys)
                      RadioListTile<String>(
                        value: k,
                        groupValue: current,
                        title: Text(s.muezzinName(k)),
                        secondary: IconButton(
                          tooltip: s.adhanTest,
                          icon: const Icon(Icons.play_circle_fill_rounded, color: AppColors.gold),
                          onPressed: () => service.showAdhanTest(withSound: true, t: s, sound: k),
                        ),
                        onChanged: (v) {
                          if (v == null) return;
                          service.stopTest();
                          onPick(v);
                          Navigator.of(ctx).pop();
                        },
                      ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: service.stopTest,
                icon: const Icon(Icons.stop_circle_outlined),
                label: Text(s.stopPreview),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(service.stopTest);
  }

  /// تعديل المدة بين الأذان والإقامة لصلاة واحدة.
  static Future<void> _editIqama(BuildContext context, PrayerController c, PrayerKind k) {
    final s = S.of(context);
    var m = c.iqamaMinutes(k);
    return showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(s.iqamaAfter(s.prayerName(k)), style: const TextStyle(fontSize: 16)),
          content: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                onPressed: m <= 1 ? null : () => set(() => m--),
                icon: const Icon(Icons.remove),
              ),
              SizedBox(
                width: 110,
                child: Center(
                  child: Text(s.minutesLabel(m), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                ),
              ),
              IconButton.filledTonal(
                onPressed: m >= 60 ? null : () => set(() => m++),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel)),
            FilledButton(
              onPressed: () {
                c.setIqamaMinutes(k, m);
                Navigator.of(ctx).pop();
              },
              child: Text(MaterialLocalizations.of(ctx).okButtonLabel),
            ),
          ],
        ),
      ),
    );
  }
}

/// «حالة الأذان»: كل ما قد يمنع الأذان على الجهاز، مع أزرار الإصلاح وتجربة حقيقية بعد دقيقة.
class _AdhanHealth extends StatefulWidget {
  const _AdhanHealth();

  @override
  State<_AdhanHealth> createState() => _AdhanHealthState();
}

class _AdhanHealthState extends State<_AdhanHealth> with WidgetsBindingObserver {
  bool? _notif, _exact, _battery;
  int? _volume;
  DateTime? _testAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // بعد الرجوع من إعدادات النظام
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final n = NotificationService.instance;
    final notif = await n.notificationsAllowed();
    final exact = await n.canScheduleExact();
    final battery = await SystemSettings.batteryUnrestricted();
    final volume = await SystemSettings.alarmVolume();
    if (!mounted) return;
    setState(() {
      _volume = volume;
      _notif = notif;
      _exact = exact;
      _battery = battery;
    });
  }

  Widget _row(String label, bool? ok, {String? action, VoidCallback? onAction}) {
    final color = ok == null ? Colors.grey : (ok ? Colors.green : Colors.redAccent);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(ok == false ? Icons.error_rounded : Icons.check_circle_rounded, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13.5))),
          if (action != null)
            TextButton(onPressed: onAction, style: TextButton.styleFrom(visualDensity: VisualDensity.compact), child: Text(action)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.watch<PrayerController>();
    final service = NotificationService.instance;
    final st = service.lastStatus;
    final ok = (st?['ok'] as num?)?.toInt() ?? 0;
    final failed = (st?['failed'] as num?)?.toInt() ?? 0;
    final nextMs = (st?['next'] as num?)?.toInt();
    final next = nextMs == null ? null : DateTime.fromMillisecondsSinceEpoch(nextMs);
    final nextTitle = st?['nextTitle'] as String?;
    final loc = MaterialLocalizations.of(context);
    String fmt(DateTime d) =>
        '${loc.formatShortDate(d)} ${loc.formatTimeOfDay(TimeOfDay.fromDateTime(d))}';
    final scheduledOk = ok > 0 && next != null && next.isAfter(DateTime.now());

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(s.adhanHealthTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          _row(s.healthNotifications, _notif,
              action: _notif == false ? s.healthAllow : null,
              onAction: () async {
                await service.requestPermission();
                await SystemSettings.openAppSettings();
              }),
          _row(s.healthExact, _exact,
              action: _exact == false ? s.healthAllow : null,
              onAction: () async {
                await service.requestExactAlarms();
                await c.rescheduleAdhan();
                _refresh();
              }),
          _row(s.healthBattery, _battery,
              action: _battery == true ? null : s.healthAllow, onAction: SystemSettings.requestBatteryUnrestricted),
          _row(s.healthAutostart, null, action: s.healthOpen, onAction: SystemSettings.openAutostart),
          if (_volume != null)
            _row(s.healthAlarmVolume(_volume!), _volume! >= 70,
                action: _volume! < 100 ? s.healthRaise : null,
                onAction: () async {
                  await SystemSettings.raiseAlarmVolume();
                  _refresh();
                }),
          _row(
            scheduledOk
                ? s.healthScheduled(ok, '${nextTitle ?? ''} — ${fmt(next!)}')
                : (st == null ? s.healthNotScheduled : s.healthScheduleFailed(failed)),
            scheduledOk,
            action: scheduledOk ? null : s.healthRetry,
            onAction: () async {
              await c.rescheduleAdhan();
              if (mounted) setState(() {});
            },
          ),
          if (st?['error'] != null && failed > 0)
            Text('${st!['error']}', style: const TextStyle(fontSize: 11, color: Colors.redAccent)),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.timer_outlined),
            label: Text(_testAt == null ? s.testInOneMinute : s.testScheduledAt(loc.formatTimeOfDay(TimeOfDay.fromDateTime(_testAt!)))),
            onPressed: () async {
              final at = await service.scheduleTestInOneMinute(
                  withSound: c.adhanSound, t: s, sound: c.adhanSound ? c.muezzin : null);
              if (!mounted) return;
              setState(() => _testAt = at);
              showSnack(context,
                  at == null ? '${s.healthScheduleFailed(1)}\n${service.lastTestError ?? ''}' : s.testInOneMinuteHint);
            },
          ),
        ],
      ),
    );
  }
}

/// نسخة الويب: لا يمكن للمتصفح تشغيل الأذان والتطبيق مغلق.
class _WebAlertsNote extends StatelessWidget {
  const _WebAlertsNote();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Container(
      decoration: cardDecoration(context),
      child: ListTile(
        leading: const Icon(Icons.notifications_off_outlined, color: AppColors.gold),
        title: Text(s.webNoAdhan, style: const TextStyle(fontSize: 13.5, height: 1.6)),
      ),
    );
  }
}

class _MethodCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.watch<PrayerController>();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      decoration: cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.calculation, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: c.methodKey,
            isExpanded: true,
            decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
            items: [
              DropdownMenuItem(
                value: 'auto',
                child: Text(
                  '${s.calculationAuto} — ${c.effectiveMethod.label(s.isAr)}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              for (final m in PrayerLogic.methods)
                DropdownMenuItem(value: m.key, child: Text(m.label(s.isAr), overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) {
              if (v != null) c.setMethod(v);
            },
          ),
          const SizedBox(height: 14),
          Text(s.asrMadhab, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: c.madhabKey,
            isExpanded: true,
            decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
            items: [
              DropdownMenuItem(value: 'auto', child: Text(s.madhabAuto)),
              DropdownMenuItem(value: 'shafi', child: Text(s.madhabShafi, overflow: TextOverflow.ellipsis)),
              DropdownMenuItem(value: 'hanafi', child: Text(s.madhabHanafi)),
            ],
            onChanged: (v) {
              if (v != null) c.setMadhab(v);
            },
          ),
          const SizedBox(height: 14),
          Text(s.hijriAdjustTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
          Row(
            children: [
              IconButton.filledTonal(
                onPressed: c.hijriAdjust <= -2 ? null : () => c.setHijriAdjust(c.hijriAdjust - 1),
                icon: const Icon(Icons.remove),
              ),
              Expanded(child: Center(child: Text(s.hijriAdjustValue(c.hijriAdjust)))),
              IconButton.filledTonal(
                onPressed: c.hijriAdjust >= 2 ? null : () => c.setHijriAdjust(c.hijriAdjust + 1),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
