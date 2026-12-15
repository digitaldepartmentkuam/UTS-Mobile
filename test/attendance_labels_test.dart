import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_models.dart';
import 'package:flutter_application_1/features/student/attendance/presentation/attendance_labels.dart';

void main() {
  for (final lang in ['ru', 'kk', 'en']) {
    test(
      '$lang localizes machine codes, preserves campus time and ignores server message',
      () async {
        final l10n = await AppLocalizations.delegate.load(Locale(lang));
        expect(
          attendanceErrorText(
            const AttendanceFailure(
              statusCode: 400,
              serverCode: 'shared_phone',
            ),
            l10n,
          ),
          l10n.attendanceSharedPhone,
        );
        expect(
          attendanceErrorText(
            const AttendanceFailure(statusCode: 400, serverCode: 'stale'),
            l10n,
          ),
          l10n.attendanceStaleQr,
        );
        expect(
          attendanceErrorText(
            const AttendanceFailure(
              statusCode: 400,
              serverCode: 'unknown',
              safeMessage: 'present',
            ),
            l10n,
          ),
          l10n.attendanceGeneralError,
        );
        expect(
          attendanceErrorText(
            const AttendanceFailure(statusCode: 403, serverCode: 'not_for_app'),
            l10n,
          ),
          l10n.attendanceNotForApp,
        );
        expect(
          attendanceErrorText(
            const AttendanceFailure(
              statusCode: 400,
              serverCode: 'locked',
              minutes: 5,
              left: 0,
              opensAt: '2026-12-03 09:00',
            ),
            l10n,
          ),
          allOf(
            contains('2026-12-03 09:00'),
            contains(l10n.attendanceWaitMinutes(5)),
            contains(l10n.attendanceAttemptsLeft(0)),
          ),
        );
        for (final verdict in CheckinVerdict.values.where(
          (v) => v != CheckinVerdict.unknown,
        )) {
          expect(attendanceVerdictText(verdict, l10n), isNotEmpty);
        }
      },
    );
  }
}
