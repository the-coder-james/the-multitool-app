/// Domain model for a Wi-Fi security assessment —
/// docs/sub-apps/WIFI_SECURITY_CHECKER.md.
///
/// Pure Dart, no I/O and no Flutter imports, so the verdict rollup and the
/// severity ladder are unit-testable without a device or a network.
library;

/// How bad a finding is. Ordered — [index] is the comparison key, so cases
/// must stay in ascending order of severity.
enum Severity {
  info,
  low,
  medium,
  high,
  critical;

  static Severity fromName(String value) =>
      Severity.values.firstWhere((s) => s.name == value);

  bool operator >(Severity other) => index > other.index;
  bool operator >=(Severity other) => index >= other.index;
}

/// Whether a probe actually reached a conclusion.
///
/// [unknown] exists so a probe that timed out or errored can never be
/// mistaken for a clean result: the spec requires one failing probe to
/// degrade a single finding, not the whole assessment.
enum FindingStatus {
  pass,
  fail,
  unknown;

  static FindingStatus fromName(String value) =>
      FindingStatus.values.firstWhere((s) => s.name == value);
}

/// Which check produced a finding. Values match the `wifi_findings.probe`
/// CHECK constraint in migration 0010.
enum Probe {
  captivePortal,
  dns,
  tls,
  gatewayPorts,
  encryption;

  /// snake_case wire name — the DB constraint and the JSON dataset both use
  /// it; Dart's camelCase `name` would not round-trip.
  String get wireName => switch (this) {
        Probe.captivePortal => 'captive_portal',
        Probe.dns => 'dns',
        Probe.tls => 'tls',
        Probe.gatewayPorts => 'gateway_ports',
        Probe.encryption => 'encryption',
      };

  static Probe fromWireName(String value) =>
      Probe.values.firstWhere((p) => p.wireName == value);
}

/// The overall answer the user sees.
enum Verdict {
  safe,
  caution,
  unsafe;

  static Verdict fromName(String value) =>
      Verdict.values.firstWhere((v) => v.name == value);
}

/// One probe's result.
class Finding {
  const Finding({
    required this.probe,
    required this.severity,
    required this.status,
    required this.title,
    this.detail,
    this.advice,
    this.matchedIds = const [],
  });

  final Probe probe;
  final Severity severity;
  final FindingStatus status;
  final String title;
  final String? detail;
  final String? advice;

  /// Ids of bundled-dataset entries that matched (e.g. `OPEN-NET`).
  final List<String> matchedIds;

  /// A finding only counts toward the verdict when the probe actually
  /// concluded something bad. A `pass` carries its severity for display
  /// purposes only, and an `unknown` proves nothing either way.
  bool get countsTowardVerdict => status == FindingStatus.fail;

  factory Finding.fromMap(Map<String, dynamic> map) => Finding(
        probe: Probe.fromWireName(map['probe'] as String),
        severity: Severity.fromName(map['severity'] as String),
        status: FindingStatus.fromName(map['status'] as String),
        title: map['title'] as String,
        detail: map['detail'] as String?,
        advice: map['advice'] as String?,
        matchedIds:
            (map['matched_ids'] as List?)?.cast<String>() ?? const <String>[],
      );

  Map<String, dynamic> toInsert(String scanId) => {
        'scan_id': scanId,
        'probe': probe.wireName,
        'severity': severity.name,
        'status': status.name,
        'title': title,
        'detail': detail,
        'advice': advice,
        'matched_ids': matchedIds,
      };
}

/// Security type as reported by Apple's `NEHotspotNetworkSecurityType`.
///
/// Deliberately has no `wpa2`/`wpa3` distinction: Apple's enum collapses both
/// into `personal` and cannot tell them apart. The UI must not claim
/// otherwise (spec §9).
enum SecurityType {
  open,
  wep,
  personal,
  enterprise,
  unknown;

  static SecurityType fromName(String value) => SecurityType.values
      .firstWhere((s) => s.name == value, orElse: () => SecurityType.unknown);

  String get label => switch (this) {
        SecurityType.open => 'Open (no encryption)',
        SecurityType.wep => 'WEP',
        SecurityType.personal => 'WPA/WPA2/WPA3 Personal',
        SecurityType.enterprise => 'Enterprise (EAP)',
        SecurityType.unknown => 'Unknown',
      };
}

/// A complete assessment run: the network context plus every finding.
class Assessment {
  const Assessment({
    required this.findings,
    this.id,
    this.ssid,
    this.bssid,
    this.securityType,
    this.vendor,
    this.gatewayIp,
    this.createdAt,
    this.storedVerdict,
  });

  final String? id;
  final List<Finding> findings;

  /// The verdict as persisted, used when this instance was loaded without its
  /// findings.
  ///
  /// The history list deliberately skips the findings join — it only needs a
  /// verdict and a timestamp. Without this, [verdict] would recompute from an
  /// empty findings list and report every past scan as "Safe", which is both
  /// wrong and the most dangerous direction to be wrong in.
  final Verdict? storedVerdict;

  /// Tier B only — null when the `wifi-info` entitlement is absent.
  final String? ssid;
  final String? bssid;
  final SecurityType? securityType;
  final String? vendor;

  /// Reachable under Tier A; still null on the iOS Simulator, which returns
  /// null for all Wi-Fi info.
  final String? gatewayIp;

  final DateTime? createdAt;

  /// True when this run had no access to network identity — i.e. Tier A.
  /// Drives the "Unidentified network" label in history.
  bool get isAnonymous => ssid == null;

  /// The worst severity among findings that actually failed.
  ///
  /// Returns null when nothing failed, which includes the all-`unknown` case
  /// — hence [isInconclusive], which callers should check first.
  Severity? get worstSeverity {
    final failed = findings.where((f) => f.countsTowardVerdict);
    if (failed.isEmpty) return null;
    return failed.map((f) => f.severity).reduce((a, b) => a > b ? a : b);
  }

  /// Every probe errored or timed out, so "Safe" would be a lie — there is no
  /// evidence either way. Callers should surface this rather than a verdict.
  bool get isInconclusive =>
      findings.isNotEmpty &&
      findings.every((f) => f.status == FindingStatus.unknown);

  /// `high`/`critical` → unsafe, `medium` → caution, otherwise safe.
  ///
  /// A run where every probe was inconclusive maps to [Verdict.caution]: it is
  /// not evidence of safety, and silently reporting "Safe" on a network we
  /// failed to reach is exactly the overstatement spec §9 warns against.
  Verdict get verdict {
    // A scan loaded without its findings (the history list) must trust what
    // was stored rather than recompute from nothing.
    if (findings.isEmpty && storedVerdict != null) return storedVerdict!;
    if (isInconclusive) return Verdict.caution;
    final worst = worstSeverity;
    if (worst == null) return Verdict.safe;
    return switch (worst) {
      Severity.critical || Severity.high => Verdict.unsafe,
      Severity.medium => Verdict.caution,
      Severity.low || Severity.info => Verdict.safe,
    };
  }

  Map<String, dynamic> toInsert() => {
        'ssid': ssid,
        'bssid': bssid,
        'security_type': securityType?.name,
        'vendor': vendor,
        'gateway_ip': gatewayIp,
        'verdict': verdict.name,
      };

  factory Assessment.fromMap(
    Map<String, dynamic> map, {
    List<Finding> findings = const [],
  }) =>
      Assessment(
        id: map['id'] as String?,
        ssid: map['ssid'] as String?,
        bssid: map['bssid'] as String?,
        securityType: map['security_type'] == null
            ? null
            : SecurityType.fromName(map['security_type'] as String),
        vendor: map['vendor'] as String?,
        gatewayIp: map['gateway_ip'] as String?,
        createdAt: map['created_at'] == null
            ? null
            : DateTime.parse(map['created_at'] as String).toLocal(),
        findings: findings,
        storedVerdict: map['verdict'] == null
            ? null
            : Verdict.fromName(map['verdict'] as String),
      );
}
