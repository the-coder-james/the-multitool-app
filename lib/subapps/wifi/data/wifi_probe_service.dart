import 'dart:async';
import 'dart:io';

import 'vulnerability_dataset.dart';
import 'wifi_assessment.dart';

/// Runs the Tier A network probes — docs/sub-apps/WIFI_SECURITY_CHECKER.md §4.
///
/// Every probe is independently fallible and independently timed out: one
/// hanging must degrade that single finding to [FindingStatus.unknown], never
/// fail the whole assessment. That mirrors the Grocery lesson where a missed
/// Open Food Facts lookup routes to manual entry instead of becoming an error
/// state.
///
/// None of these checks needs an Apple entitlement. They observe the network's
/// *behaviour* (does DNS answer honestly, does TLS validate, is the gateway's
/// telnet port open) rather than its *identity*, which is the part iOS gates.
///
/// Deliberately not implemented: LAN host sweeps. Probing is limited to the
/// user's own gateway and known-good public endpoints — nmap-style scanning of
/// a network you do not own is slow, noisy, and arguably hostile (spec §2).
class WifiProbeService {
  WifiProbeService({
    required this.dataset,
    HttpClient Function()? httpClientFactory,
    Future<List<InternetAddress>> Function(String host)? resolver,
    Future<Socket> Function(String host, int port, {Duration? timeout})?
        socketConnector,
    this.timeout = const Duration(seconds: 5),
  })  : _httpClientFactory = httpClientFactory ?? HttpClient.new,
        _resolve = resolver ?? InternetAddress.lookup,
        _connect = socketConnector ?? Socket.connect;

  final VulnerabilityDataset dataset;
  final Duration timeout;

  // Injectable so the probes are testable without real sockets.
  final HttpClient Function() _httpClientFactory;
  final Future<List<InternetAddress>> Function(String host) _resolve;
  final Future<Socket> Function(String host, int port, {Duration? timeout})
      _connect;

  /// A well-known endpoint that answers 204 with an empty body. Anything else
  /// back — a redirect, a login page, injected markup — means something is
  /// intercepting HTTP.
  static const captivePortalProbeUrl = 'http://connectivitycheck.gstatic.com/generate_204';

  /// Hosts used to sanity-check DNS answers. Public, stable, and not
  /// plausibly resolvable to a private address by an honest resolver.
  static const dnsProbeHosts = ['cloudflare.com', 'google.com'];

  /// TLS target for interception detection. A validation failure here is a
  /// strong MITM signal, since a healthy network cannot break a normal
  /// handshake to a major host.
  static const tlsProbeHost = 'www.cloudflare.com';

  /// Gateway ports worth reporting on, most severe first so the findings list
  /// leads with the worst news.
  ///
  /// Every port here must have a matching `services` rule in the dataset, or
  /// it falls back to a generic "port N is open" finding with no advice.
  static const gatewayPorts = [
    23, // telnet
    2323, // telnet on the port Mirai-family botnets scan
    21, // ftp
    445, // smb
    3389, // rdp
    22, // ssh
    1900, // upnp
    80, // http admin
    443, // https admin
  ];

  /// How long a single port connect may take.
  ///
  /// Shorter than [timeout] because a closed port on a LAN refuses almost
  /// instantly — a long wait here means the host is filtering rather than
  /// answering, and treating that as "closed" quickly is both accurate and
  /// keeps the whole scan responsive.
  static const portTimeout = Duration(seconds: 2);

  /// Runs every Tier A probe concurrently and returns their findings.
  ///
  /// [gatewayIp] may be null — a device can legitimately fail to report a
  /// gateway. The port probe then degrades to `unknown` rather than being
  /// skipped silently, so the UI can say why it has nothing to show.
  ///
  /// [onProbeComplete] fires as each probe settles, so the UI can show real
  /// progress instead of an opaque spinner. It is called from within the
  /// concurrent block, so callers must tolerate it firing in any order — the
  /// order reflects which network check finished first, not the list below.
  Future<List<Finding>> runAll({
    String? gatewayIp,
    void Function(Probe probe)? onProbeComplete,
  }) async {
    Future<List<Finding>> track(Probe probe, Future<List<Finding>> work) async {
      final findings = await work;
      onProbeComplete?.call(probe);
      return findings;
    }

    final results = await Future.wait([
      track(Probe.captivePortal, checkCaptivePortal()),
      track(Probe.dns, checkDns()),
      track(Probe.tls, checkTls()),
      track(Probe.gatewayPorts, checkGatewayPorts(gatewayIp)),
    ]);
    return results.expand((f) => f).toList();
  }

  /// The probes [runAll] executes, in the order the UI lists them.
  static const trackedProbes = [
    Probe.captivePortal,
    Probe.dns,
    Probe.tls,
    Probe.gatewayPorts,
  ];

  /// Detects an intercepting captive portal or HTTP-rewriting middlebox.
  Future<List<Finding>> checkCaptivePortal() => _guard(
        probe: Probe.captivePortal,
        unknownTitle: 'Could not check for a captive portal',
        run: () async {
          final client = _httpClientFactory()
            ..connectionTimeout = timeout
            // A portal announces itself by redirecting; following it would
            // hide the very signal being probed for.
            ..userAgent = null;
          try {
            final request =
                await client.getUrl(Uri.parse(captivePortalProbeUrl));
            request.followRedirects = false;
            final response = await request.close();
            final body = await response
                .fold<int>(0, (sum, chunk) => sum + chunk.length);

            if (response.statusCode == 204 && body == 0) {
              return const Finding(
                probe: Probe.captivePortal,
                severity: Severity.info,
                status: FindingStatus.pass,
                title: 'No captive portal detected',
                detail:
                    'A test request returned exactly what was expected, so nothing appears to be intercepting ordinary web traffic.',
              );
            }

            return Finding(
              probe: Probe.captivePortal,
              severity: Severity.medium,
              status: FindingStatus.fail,
              title: 'Traffic is being intercepted',
              detail:
                  'A test request that should have returned an empty response came back as HTTP ${response.statusCode}'
                  '${body > 0 ? ' with $body bytes of content' : ''}. This usually means a captive portal or sign-in page, though it can also indicate a device rewriting your traffic.',
              advice:
                  'If you expected a sign-in page, complete it and run the check again. Until then, treat anything you send over this network as readable by the network operator.',
              matchedIds: const ['CAPTIVE-PORTAL'],
            );
          } finally {
            client.close(force: true);
          }
        },
      );

  /// Detects a resolver returning answers an honest one would not.
  Future<List<Finding>> checkDns() => _guard(
        probe: Probe.dns,
        unknownTitle: 'Could not check DNS integrity',
        run: () async {
          final suspicious = <String>[];

          for (final host in dnsProbeHosts) {
            final addresses = await _resolve(host);
            if (addresses.isEmpty) {
              suspicious.add('$host did not resolve at all');
              continue;
            }
            // A public hostname resolving into private/loopback space means
            // something local is answering for it.
            for (final address in addresses) {
              if (_isPrivate(address)) {
                suspicious.add('$host resolved to ${address.address}');
                break;
              }
            }
          }

          if (suspicious.isEmpty) {
            return const Finding(
              probe: Probe.dns,
              severity: Severity.info,
              status: FindingStatus.pass,
              title: 'DNS answers look normal',
              detail:
                  'Well-known websites resolved to public addresses, as they should.',
            );
          }

          return Finding(
            probe: Probe.dns,
            severity: Severity.high,
            status: FindingStatus.fail,
            title: 'DNS answers look tampered with',
            detail:
                'This network answered name lookups in a way an honest resolver would not: ${suspicious.join('; ')}. That can redirect you to an impostor version of a site.',
            advice:
                'Do not sign in to anything on this network. If you must use it, a trusted VPN will bypass the network\'s DNS.',
            matchedIds: const ['DNS-TAMPER'],
          );
        },
      );

  /// Detects TLS interception (a proxy presenting its own certificate).
  Future<List<Finding>> checkTls() => _guard(
        probe: Probe.tls,
        unknownTitle: 'Could not check for TLS interception',
        run: () async {
          SecureSocket? socket;
          try {
            socket = await SecureSocket.connect(
              tlsProbeHost,
              443,
              timeout: timeout,
              // Never accept a bad certificate: rejecting it *is* the signal.
              onBadCertificate: (_) => false,
            );
            return const Finding(
              probe: Probe.tls,
              severity: Severity.info,
              status: FindingStatus.pass,
              title: 'Encrypted connections validate correctly',
              detail:
                  'A secure connection to a well-known site completed with a valid certificate, so nothing is decrypting HTTPS traffic.',
            );
          } on HandshakeException catch (e) {
            return Finding(
              probe: Probe.tls,
              severity: Severity.critical,
              status: FindingStatus.fail,
              title: 'Encrypted traffic may be intercepted',
              detail:
                  'A secure connection to a well-known site failed certificate validation (${_shortError(e.message)}). On a healthy network this succeeds, so something on this one may be decrypting HTTPS traffic.',
              advice:
                  'Stop using this network for anything sensitive. Do not accept certificate warnings, and do not sign in to accounts.',
              matchedIds: const ['TLS-MITM'],
            );
          } finally {
            await socket?.close();
          }
        },
      );

  /// Probes the gateway's administrative ports.
  Future<List<Finding>> checkGatewayPorts(String? gatewayIp) async {
    if (gatewayIp == null || gatewayIp.isEmpty) {
      return [
        const Finding(
          probe: Probe.gatewayPorts,
          severity: Severity.info,
          status: FindingStatus.unknown,
          title: 'Router address unavailable',
          detail:
              'The router\'s address could not be read, so its exposed services could not be checked.',
        ),
      ];
    }

    // Probe concurrently, not in sequence. Nine ports against a filtering
    // host would otherwise serialise into nine timeouts — long enough that the
    // whole check appears hung. Connecting to a handful of ports on a single
    // gateway in parallel is trivially light for the device and the router.
    final results = await Future.wait([
      for (final port in gatewayPorts) _isPortOpen(gatewayIp, port),
    ]);
    final open = [
      for (var i = 0; i < gatewayPorts.length; i++)
        if (results[i]) gatewayPorts[i],
    ];

    if (open.isEmpty) {
      return [
        const Finding(
          probe: Probe.gatewayPorts,
          severity: Severity.info,
          status: FindingStatus.pass,
          title: 'Router exposes no common admin services',
          detail:
              'None of the usual administration ports answered on the router, which is the safest configuration.',
        ),
      ];
    }

    // One finding per open port, so each carries its own severity and advice
    // rather than being flattened into a single vague warning.
    return [
      for (final port in open)
        if (dataset.matchPort(port) case final rule?)
          Finding(
            probe: Probe.gatewayPorts,
            severity: rule.severity,
            status: rule.isFailure ? FindingStatus.fail : FindingStatus.pass,
            title: rule.title,
            detail: rule.detail,
            advice: rule.advice,
            matchedIds: [rule.id],
          )
        else
          Finding(
            probe: Probe.gatewayPorts,
            severity: Severity.low,
            status: FindingStatus.fail,
            title: 'Port $port is open on the router',
            detail:
                'The router is accepting connections on port $port from the local network.',
            advice:
                'If you do not recognise this service, check your router\'s administration settings.',
          ),
    ];
  }

  /// Builds the encryption finding from a Tier B security type.
  ///
  /// Separate from [runAll] because it needs the `wifi-info` entitlement to
  /// have produced a [SecurityType] in the first place; Tier A never calls it.
  Finding? encryptionFinding(SecurityType? type) {
    if (type == null) return null;
    final rule = dataset.matchSecurityType(type);
    if (rule == null) return null;

    return Finding(
      probe: Probe.encryption,
      severity: rule.severity,
      status: rule.isFailure ? FindingStatus.fail : FindingStatus.pass,
      title: rule.title,
      detail: rule.detail,
      advice: rule.advice,
      matchedIds: [rule.id],
    );
  }

  Future<bool> _isPortOpen(String host, int port) async {
    Socket? socket;
    try {
      socket = await _connect(host, port, timeout: portTimeout);
      return true;
    } on Object {
      // Refused, unreachable, or timed out — all mean "not open to us".
      return false;
    } finally {
      socket?.destroy();
    }
  }

  /// Runs [run] under a timeout, converting any failure into a single
  /// `unknown` finding so one broken probe cannot sink the assessment.
  Future<List<Finding>> _guard({
    required Probe probe,
    required String unknownTitle,
    required Future<Finding> Function() run,
  }) async {
    try {
      return [await run().timeout(timeout)];
    } on Object catch (e) {
      return [
        Finding(
          probe: probe,
          severity: Severity.info,
          status: FindingStatus.unknown,
          title: unknownTitle,
          detail:
              'This check could not complete (${_shortError(e.toString())}). That is not evidence of a problem, but it is not a clean result either.',
        ),
      ];
    }
  }

  static bool _isPrivate(InternetAddress address) =>
      address.isLoopback ||
      address.isLinkLocal ||
      address.type == InternetAddressType.unix ||
      _isPrivateV4(address);

  static bool _isPrivateV4(InternetAddress address) {
    if (address.type != InternetAddressType.IPv4) return false;
    final parts = address.address.split('.').map(int.tryParse).toList();
    if (parts.length != 4 || parts.any((p) => p == null)) return false;
    final [a!, b!, _, _] = parts;
    // RFC1918 space, plus 0.0.0.0/8 which some filters return for blocks.
    return a == 10 ||
        a == 0 ||
        (a == 192 && b == 168) ||
        (a == 172 && b >= 16 && b <= 31);
  }

  /// Keeps error text short enough to read in a finding's detail line.
  static String _shortError(String message) {
    final cleaned = message.replaceAll(RegExp(r'\s+'), ' ').trim();
    return cleaned.length > 80 ? '${cleaned.substring(0, 77)}…' : cleaned;
  }
}
