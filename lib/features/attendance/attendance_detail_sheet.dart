import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../core/models/attendance_model.dart';
import '../../widgets/user_avatar.dart';

/// One attendance record, in full.
///
/// The list could not be tapped at all, so everything the server already sent
/// about a record — where the person was, whether that was checked, how far
/// off they were, what overtime was logged — was unreachable on the phone.
/// The browser has shown this since the beginning.
///
/// Opened by tapping a row. [onViewPerson] is offered to anyone who can see
/// other people's records, because the question after "what happened here?"
/// is almost always "what does the rest of their month look like?".
class AttendanceDetailSheet extends StatelessWidget {
  final AttendanceModel log;
  final bool canSeeOthers;
  final void Function(AttendanceModel log)? onViewPerson;

  const AttendanceDetailSheet({
    super.key,
    required this.log,
    this.canSeeOthers = false,
    this.onViewPerson,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                UserAvatar(
                  imageUrl: log.avatarUrl,
                  name: log.employee,
                  radius: 22,
                  backgroundColor: AppColors.infoLight,
                  foregroundColor: AppColors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        log.employee ?? 'This record',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        log.date,
                        style: const TextStyle(
                            fontSize: 12.5, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                _StatusChip(status: log.status),
              ],
            ),

            const SizedBox(height: 18),
            const Divider(height: 1, color: AppColors.cardBorder),
            const SizedBox(height: 14),

            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Row(label: 'Clocked in', value: log.clockIn ?? 'Not recorded'),
                    _Row(
                      label: 'Clocked out',
                      value: log.clockOut ??
                          (log.isClockedIn ? 'Still clocked in' : 'Not recorded'),
                    ),
                    _Row(
                      label: 'Hours worked',
                      value: log.totalHours != null ? '${log.totalHours} hours' : '—',
                    ),
                    if (log.overtimeHours != null && log.overtimeHours! > 0)
                      _Row(
                        label: 'Overtime logged',
                        value: '${log.overtimeHours} hours',
                        // Logged is not approved, and payroll only pays what
                        // was approved. Saying "logged" keeps that straight.
                        hint: 'Logged, not necessarily approved',
                      ),

                    const SizedBox(height: 6),
                    const Divider(height: 1, color: AppColors.cardBorder),
                    const SizedBox(height: 10),

                    _LocationBlock(log: log),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            Row(
              children: [
                if (canSeeOthers && log.employeeId != null && onViewPerson != null)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        onViewPerson!(log);
                      },
                      icon: const Icon(Icons.person_search_rounded, size: 18),
                      label: const Text('All their records'),
                    ),
                  ),
                if (canSeeOthers && log.employeeId != null && onViewPerson != null)
                  const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Where the person was, and whether anybody checked.
///
/// The three cases are deliberately kept apart. "Away from site" is an
/// accusation; "not verified" is a statement about the phone. Collapsing them
/// would put a red flag against somebody whose handset could not get a fix.
class _LocationBlock extends StatelessWidget {
  final AttendanceModel log;

  const _LocationBlock({required this.log});

  @override
  Widget build(BuildContext context) {
    final (colour, background, icon) = switch (log.locationStatus) {
      'verified' => (AppColors.success, AppColors.successLight, Icons.verified_rounded),
      'outside' => (AppColors.warning, AppColors.warningLight, Icons.wrong_location_rounded),
      _ => (AppColors.textSecondary, AppColors.infoLight, Icons.help_outline_rounded),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'LOCATION',
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 8),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: colour),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  log.locationLabel ?? 'Not recorded',
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600, color: colour),
                ),
              ),
            ],
          ),
        ),

        if (log.locationChecked && log.distanceMetres != null)
          _Row(
            label: 'Distance from site',
            value: '${log.distanceMetres} m',
          ),

        if (log.hasClockInFix)
          _Coordinates(
            label: 'Clock-in position',
            lat: log.clockInLat!,
            lng: log.clockInLng!,
          ),

        if (log.hasClockOutFix)
          _Coordinates(
            label: 'Clock-out position',
            lat: log.clockOutLat!,
            lng: log.clockOutLng!,
          ),

        if (!log.hasClockInFix)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text(
              'No coordinates were recorded for this clock-in.',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ),
      ],
    );
  }
}

/// A coordinate pair, copyable.
///
/// Copying beats a map link: this workforce is spread across client sites and
/// the person checking is often pasting the pair into whatever they already
/// use.
class _Coordinates extends StatelessWidget {
  final String label;
  final double lat;
  final double lng;

  const _Coordinates({required this.label, required this.lat, required this.lng});

  @override
  Widget build(BuildContext context) {
    final text = '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 2),
                Text(text,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Copy',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.copy_rounded, size: 16),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: text));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Coordinates copied')),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final String? hint;

  const _Row({required this.label, required this.value, this.hint});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12.5, color: AppColors.textSecondary)),
          ),
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(value,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
                if (hint != null)
                  Text(hint!,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (status) {
      'present' => (AppColors.success, AppColors.successLight),
      'absent' => (AppColors.error, AppColors.errorLight),
      'late' => (AppColors.warning, AppColors.warningLight),
      _ => (AppColors.info, AppColors.infoLight),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Text(
        status.isEmpty ? '—' : status[0].toUpperCase() + status.substring(1),
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}
