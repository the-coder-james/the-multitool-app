import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:the_multitool/subapps/wifi/data/vulnerability_dataset.dart';
import 'package:the_multitool/subapps/wifi/data/wifi_assessment.dart';
import 'package:the_multitool/subapps/wifi/data/wifi_probe_service.dart';

/// Dataset parsing and matching — docs/sub-apps/WIFI_SECURITY_CHECKER.md §6.
///
/// The shipped `assets/wifi/vulns.json` is parsed here directly from disk
/// rather than through `rootBundle`, so a malformed edit to the real asset
/// fails this suite rather than only failing at runtime on a device.

VulnerabilityDataset _fromJson(String source) =>
    VulnerabilityDataset.fromJson(jsonDecode(source) as Map<String, dynamic>);

void main() {
  group('shipped asset', () {
    late VulnerabilityDataset dataset;

    setUpAll(() {
      final file = File('assets/wifi/vulns.json');
      expect(file.existsSync(), isTrue,
          reason: 'the bundled dataset asset is missing');
      dataset = _fromJson(file.readAsStringSync());
    });

    test('parses and is non-empty', () {
      expect(dataset.version, isNotEmpty);
      expect(dataset.protocols, isNotEmpty);
      expect(dataset.services, isNotEmpty);
    });

    test('flags open networks as a failure', () {
      final rule = dataset.matchSecurityType(SecurityType.open);
      expect(rule, isNotNull);
      expect(rule!.isFailure, isTrue);
      expect(rule.severity, Severity.critical);
      expect(rule.advice, isNotEmpty);
    });

    test('flags WEP as a failure', () {
      final rule = dataset.matchSecurityType(SecurityType.wep);
      expect(rule, isNotNull);
      expect(rule!.isFailure, isTrue);
    });

    test('treats enterprise EAP as a healthy state, not a problem', () {
      final rule = dataset.matchSecurityType(SecurityType.enterprise);
      expect(rule, isNotNull);
      expect(rule!.severity, Severity.info);
      expect(rule.isFailure, isFalse);
    });

    test('flags telnet as critical and HTTPS admin as informational', () {
      final telnet = dataset.matchPort(23);
      expect(telnet, isNotNull);
      expect(telnet!.severity, Severity.critical);
      expect(telnet.isFailure, isTrue);

      final https = dataset.matchPort(443);
      expect(https, isNotNull);
      expect(https!.isFailure, isFalse);
    });

    test('returns null for a port it does not describe', () {
      expect(dataset.matchPort(9999), isNull);
    });

    test('every entry carries user-facing detail and advice', () {
      // A finding with no advice is a dead end for the user — the spec's
      // whole premise is explaining what to do, not just what is wrong.
      for (final rule in dataset.protocols) {
        expect(rule.detail, isNotEmpty, reason: '${rule.id} has no detail');
        expect(rule.advice, isNotEmpty, reason: '${rule.id} has no advice');
      }
      for (final rule in dataset.services) {
        expect(rule.detail, isNotEmpty, reason: '${rule.id} has no detail');
        expect(rule.advice, isNotEmpty, reason: '${rule.id} has no advice');
      }
    });

    test('every probed gateway port has a matching rule', () {
      // A port the probe scans but the dataset does not describe falls back to
      // a generic "port N is open" finding with no advice — technically
      // correct, useless to the user. Keep the two lists in step.
      for (final port in WifiProbeService.gatewayPorts) {
        expect(
          dataset.matchPort(port),
          isNotNull,
          reason: 'port $port is probed but has no dataset rule',
        );
      }
    });

    test('vendor OUIs are well-formed and match themselves', () {
      // Generated from the IEEE registry, so a malformed prefix here means the
      // generator regressed. A rule whose own OUI does not match is dead
      // weight — it could never fire.
      for (final vendor in dataset.vendors) {
        expect(
          RegExp(r'^[0-9A-F]{2}:[0-9A-F]{2}:[0-9A-F]{2}$').hasMatch(vendor.oui),
          isTrue,
          reason: '${vendor.vendor} has malformed OUI "${vendor.oui}"',
        );
        expect(
          dataset.matchOui(vendor.oui)?.vendor,
          isNotNull,
          reason: '${vendor.oui} does not match itself',
        );
        expect(vendor.issues, isNotEmpty,
            reason: '${vendor.vendor} has no issues');
      }
    });

    test('vendor advisories never claim a diagnosis', () {
      // Vendor matching is by product family, not device. The copy must stay
      // advisory — this guards against a future edit (or a generator change)
      // quietly turning "check your model" into "you are vulnerable".
      for (final vendor in dataset.vendors) {
        for (final issue in vendor.issues) {
          expect(
            issue.detail.toLowerCase(),
            isNot(contains('your router is vulnerable')),
            reason: '${vendor.vendor}/${issue.id} overclaims',
          );
          expect(issue.advice, isNotEmpty);
        }
      }
    });

    test('no vendor issue exceeds the advisory severity cap', () {
      // Vendor matching is inherently approximate (OUI identifies a product
      // family, not the firmware actually running), so it must never on its
      // own drive an Unsafe verdict.
      for (final vendor in dataset.vendors) {
        for (final issue in vendor.issues) {
          expect(
            issue.severity.index,
            lessThanOrEqualTo(VendorIssue.maxSeverity.index),
            reason: '${vendor.vendor}/${issue.id} exceeds the cap',
          );
        }
      }
    });
  });

  group('OUI matching', () {
    final dataset = _fromJson('''
    {
      "version": "test",
      "protocols": [],
      "services": [],
      "vendors": [
        {"oui": "00:1D:7E", "vendor": "TestCo", "issues": [
          {"id": "X", "severity": "medium", "title": "t",
           "detail": "d", "advice": "a"}
        ]}
      ]
    }
    ''');

    test('matches a full BSSID by its first three octets', () {
      expect(dataset.matchOui('00:1D:7E:AA:BB:CC')?.vendor, 'TestCo');
    });

    test('is case-insensitive and separator-agnostic', () {
      expect(dataset.matchOui('00-1d-7e-aa-bb-cc')?.vendor, 'TestCo');
      expect(dataset.matchOui('001d7eaabbcc')?.vendor, 'TestCo');
      expect(dataset.matchOui('001D.7EAA.BBCC')?.vendor, 'TestCo');
    });

    test('returns null for an unknown vendor', () {
      expect(dataset.matchOui('FF:FF:FF:00:00:00'), isNull);
    });

    test('returns null for null or malformed input', () {
      // Tier A always passes null here — no entitlement means no BSSID.
      expect(dataset.matchOui(null), isNull);
      expect(dataset.matchOui(''), isNull);
      expect(dataset.matchOui('zz'), isNull);
      expect(dataset.matchOui('00:1D'), isNull);
    });
  });

  group('vendor severity cap', () {
    test('a declared critical is clamped down to the advisory maximum', () {
      final dataset = _fromJson('''
      {
        "version": "test", "protocols": [], "services": [],
        "vendors": [
          {"oui": "AA:BB:CC", "vendor": "Loud", "issues": [
            {"id": "Y", "severity": "critical", "title": "t",
             "detail": "d", "advice": "a"}
          ]}
        ]
      }
      ''');
      final issue = dataset.vendors.single.issues.single;
      expect(issue.severity, VendorIssue.maxSeverity);
    });
  });

  group('tolerant parsing', () {
    test('missing sections default to empty rather than throwing', () {
      final dataset = _fromJson('{"version": "bare"}');
      expect(dataset.version, 'bare');
      expect(dataset.protocols, isEmpty);
      expect(dataset.services, isEmpty);
      expect(dataset.vendors, isEmpty);
      expect(dataset.matchPort(23), isNull);
    });

    test('a missing version degrades to a placeholder', () {
      expect(_fromJson('{}').version, 'unknown');
    });
  });
}
