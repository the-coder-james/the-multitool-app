import 'package:flutter_test/flutter_test.dart';
import 'package:the_multitool/subapps/wifi/data/wifi_assessment.dart';

/// Verdict rollup rules — docs/sub-apps/WIFI_SECURITY_CHECKER.md §4.
///
/// This is the logic that decides what the user is told about a network, so
/// the cases that matter most are the ones where being wrong is dangerous:
/// a failing probe that gets ignored, or an inconclusive run that reads as
/// "Safe".

Finding _finding(
  Severity severity,
  FindingStatus status, {
  Probe probe = Probe.dns,
}) =>
    Finding(
      probe: probe,
      severity: severity,
      status: status,
      title: 'test',
    );

void main() {
  group('verdict rollup', () {
    test('no findings at all is safe', () {
      expect(const Assessment(findings: []).verdict, Verdict.safe);
    });

    test('all passing findings are safe regardless of their severity', () {
      // A `pass` carries a severity for display only — an enterprise-EAP
      // network is an `info` pass, and a port rule that passed shouldn't
      // drag the verdict down.
      const assessment = Assessment(findings: [
        Finding(
          probe: Probe.encryption,
          severity: Severity.critical,
          status: FindingStatus.pass,
          title: 'passed but severe-looking',
        ),
      ]);
      expect(assessment.verdict, Verdict.safe);
    });

    test('a failing medium is caution', () {
      final a = Assessment(
        findings: [_finding(Severity.medium, FindingStatus.fail)],
      );
      expect(a.verdict, Verdict.caution);
    });

    test('a failing high is unsafe', () {
      final a = Assessment(
        findings: [_finding(Severity.high, FindingStatus.fail)],
      );
      expect(a.verdict, Verdict.unsafe);
    });

    test('a failing critical is unsafe', () {
      final a = Assessment(
        findings: [_finding(Severity.critical, FindingStatus.fail)],
      );
      expect(a.verdict, Verdict.unsafe);
    });

    test('failing low/info do not escalate past safe', () {
      final a = Assessment(findings: [
        _finding(Severity.low, FindingStatus.fail),
        _finding(Severity.info, FindingStatus.fail),
      ]);
      expect(a.verdict, Verdict.safe);
    });

    test('the worst failing finding wins', () {
      final a = Assessment(findings: [
        _finding(Severity.low, FindingStatus.fail),
        _finding(Severity.critical, FindingStatus.fail),
        _finding(Severity.medium, FindingStatus.fail),
      ]);
      expect(a.worstSeverity, Severity.critical);
      expect(a.verdict, Verdict.unsafe);
    });

    test('a passing critical does not outweigh a failing medium', () {
      final a = Assessment(findings: [
        _finding(Severity.critical, FindingStatus.pass),
        _finding(Severity.medium, FindingStatus.fail),
      ]);
      expect(a.verdict, Verdict.caution);
    });

    test('unknown findings never count toward the verdict', () {
      final a = Assessment(findings: [
        _finding(Severity.critical, FindingStatus.unknown),
        _finding(Severity.medium, FindingStatus.fail),
      ]);
      expect(a.verdict, Verdict.caution);
    });
  });

  group('inconclusive runs', () {
    test('all-unknown is flagged inconclusive', () {
      final a = Assessment(findings: [
        _finding(Severity.info, FindingStatus.unknown),
        _finding(Severity.info, FindingStatus.unknown, probe: Probe.tls),
      ]);
      expect(a.isInconclusive, isTrue);
    });

    test('all-unknown reports caution, never safe', () {
      // The dangerous failure mode: every probe times out on a hostile
      // network and the user is told it looks fine.
      final a = Assessment(findings: [
        _finding(Severity.info, FindingStatus.unknown),
      ]);
      expect(a.verdict, Verdict.caution);
    });

    test('one passing probe makes a run conclusive', () {
      final a = Assessment(findings: [
        _finding(Severity.info, FindingStatus.unknown),
        _finding(Severity.info, FindingStatus.pass, probe: Probe.tls),
      ]);
      expect(a.isInconclusive, isFalse);
      expect(a.verdict, Verdict.safe);
    });

    test('an empty findings list is not inconclusive', () {
      expect(const Assessment(findings: []).isInconclusive, isFalse);
    });
  });

  group('stored verdict', () {
    test('is used when findings were not loaded', () {
      // The history list fetches scans without their findings. Recomputing
      // from an empty list would report every past scan as Safe.
      const a = Assessment(
        findings: [],
        storedVerdict: Verdict.unsafe,
      );
      expect(a.verdict, Verdict.unsafe);
    });

    test('is ignored once findings are present', () {
      final a = Assessment(
        findings: [_finding(Severity.medium, FindingStatus.fail)],
        storedVerdict: Verdict.safe,
      );
      expect(a.verdict, Verdict.caution);
    });

    test('round-trips through fromMap', () {
      final a = Assessment.fromMap({
        'id': 'abc',
        'verdict': 'unsafe',
        'ssid': null,
        'gateway_ip': '192.168.1.1',
        'created_at': '2026-08-01T10:00:00Z',
      });
      expect(a.verdict, Verdict.unsafe);
      expect(a.isAnonymous, isTrue);
      expect(a.gatewayIp, '192.168.1.1');
    });
  });

  group('severity ordering', () {
    test('ladder is ascending', () {
      expect(Severity.critical > Severity.high, isTrue);
      expect(Severity.high > Severity.medium, isTrue);
      expect(Severity.medium > Severity.low, isTrue);
      expect(Severity.low > Severity.info, isTrue);
    });
  });

  group('wire names', () {
    test('probes round-trip through their snake_case DB names', () {
      // The DB CHECK constraint and the Dart enum must agree; camelCase
      // `name` would not round-trip for the two-word cases.
      for (final probe in Probe.values) {
        expect(Probe.fromWireName(probe.wireName), probe);
      }
      expect(Probe.captivePortal.wireName, 'captive_portal');
      expect(Probe.gatewayPorts.wireName, 'gateway_ports');
    });

    test('unrecognised security types degrade to unknown', () {
      expect(SecurityType.fromName('wpa4-imaginary'), SecurityType.unknown);
    });
  });

  group('finding serialization', () {
    test('toInsert carries the scan id and wire names', () {
      const finding = Finding(
        probe: Probe.gatewayPorts,
        severity: Severity.critical,
        status: FindingStatus.fail,
        title: 'Telnet exposed',
        detail: 'detail',
        advice: 'advice',
        matchedIds: ['SVC-TELNET'],
      );
      final map = finding.toInsert('scan-1');
      expect(map['scan_id'], 'scan-1');
      expect(map['probe'], 'gateway_ports');
      expect(map['severity'], 'critical');
      expect(map['status'], 'fail');
      expect(map['matched_ids'], ['SVC-TELNET']);
    });

    test('fromMap tolerates a missing matched_ids', () {
      final finding = Finding.fromMap({
        'probe': 'dns',
        'severity': 'high',
        'status': 'fail',
        'title': 'DNS tampering',
        'detail': null,
        'advice': null,
      });
      expect(finding.matchedIds, isEmpty);
      expect(finding.probe, Probe.dns);
    });
  });
}
