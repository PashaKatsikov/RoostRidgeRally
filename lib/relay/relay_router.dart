import 'dart:async';
import 'dart:io';

import 'config/relay_config.dart';
import 'infra/launch_link_reader.dart';
import 'infra/lane_vault.dart';
import 'infra/masked_client.dart';
import 'infra/reach_probe.dart';
import 'infra/relay_dispatch.dart';
import 'infra/signal_relay.dart';
import 'infra/track_attribution.dart';
import 'models/relay_models.dart';

/// The routing brain of the gray flow. Runs the cold-start → connectivity →
/// attribution → config pipeline exactly once per boot and returns where to go
/// (native game / WebView portal / offline screen).
class RelayRouter {
  RelayRouter({
    required this.vault,
    required this.probe,
    required this.attribution,
    required this.dispatch,
    required this.signals,
    required this.client,
    required this.runtimeEnabled,
  });

  final LaneVault vault;
  final ReachProbe probe;
  final TrackAttribution attribution;
  final RelayDispatch dispatch;
  final SignalRelay signals;
  final MaskedClient client;
  final bool runtimeEnabled;

  bool get enabled => runtimeEnabled && RelayConfig.grayCredentialsReady;

  Future<RelayDestination>? _future;

  /// De-dupes only *concurrent* calls (the splash can build twice at startup).
  /// The cache clears on completion, so a later Retry re-runs the whole
  /// pipeline instead of replaying a cached OfflineLane forever.
  Future<RelayDestination> resolve({
    required void Function(double value) onProgress,
  }) =>
      _future ??= _resolve(onProgress: onProgress)
          .whenComplete(() => _future = null);

  Future<RelayDestination> _resolve({
    required void Function(double value) onProgress,
  }) async {
    if (!enabled) {
      relayTrace(
        () => '[RRR.ROUTER] gate disabled runtime=$runtimeEnabled '
            'creds=${RelayConfig.grayCredentialsReady}',
      );
      onProgress(1);
      return const NativeLane();
    }

    relayTrace(() => '[RRR.ROUTER] resolve start route=${vault.route}');

    signals.onTokenChanged = _refreshForToken;
    final coldLink = await LaunchLinkReader.consume();
    if (coldLink != null) {
      await vault.saveRoute(LaneRoute.portal);
      await vault.consumePushUrl();
      unawaited(_backgroundDispatch());
      onProgress(1);
      return PortalLane(coldLink, coldLaunch: true);
    }

    onProgress(0.12);
    return switch (vault.route) {
      LaneRoute.undecided => _firstDecision(onProgress),
      LaneRoute.portal => _returningPortal(onProgress),
      LaneRoute.native => _returningNative(onProgress),
    };
  }

  Future<RelayDestination> _firstDecision(
    void Function(double) progress,
  ) async {
    if (!await probe.hasInterface()) {
      relayTrace(() => '[RRR.ROUTER] first: no interface -> offline');
      return const OfflineLane(returnToNative: false);
    }
    progress(0.28);
    try {
      await signals.boot();
    } catch (_) {}
    if (!await probe.canReachNetwork()) {
      relayTrace(() => '[RRR.ROUTER] first: DNS probe failed -> offline');
      return const OfflineLane(returnToNative: false);
    }
    progress(0.48);
    await attribution.awaitSignals();
    progress(0.72);
    final reply = await _requestConfig();
    progress(1);
    relayTrace(
      () => '[RRR.ROUTER] first: hasDest=${reply.hasDestination} url=${reply.url}',
    );
    if (reply.hasDestination) {
      await vault.saveRoute(LaneRoute.portal);
      return PortalLane(reply.url!);
    }
    await vault.saveRoute(LaneRoute.native);
    return const NativeLane();
  }

  Future<RelayDestination> _returningPortal(
    void Function(double) progress,
  ) async {
    if (!await probe.hasInterface()) {
      return const OfflineLane(returnToNative: false);
    }
    final pending = await vault.consumePushUrl();
    if (pending != null && pending.isNotEmpty) {
      progress(1);
      return PortalLane(pending);
    }
    final cached = await vault.savedUrl();
    if (cached != null && !vault.cachedUrlExpired) {
      progress(1);
      return PortalLane(cached);
    }

    await Future.wait<void>(<Future<void>>[
      signals.boot(),
      attribution.start(),
    ]);
    if (!await probe.canReachNetwork()) {
      return const OfflineLane(returnToNative: false);
    }
    progress(0.62);
    await attribution.awaitSignals(installTimeout: const Duration(seconds: 5));
    final reply = await _requestConfig();
    progress(1);
    if (reply.hasDestination) return PortalLane(reply.url!);
    if (cached != null) return PortalLane(cached);
    return const OfflineLane(returnToNative: false);
  }

  Future<RelayDestination> _returningNative(
    void Function(double) progress,
  ) async {
    if (!await probe.hasInterface()) {
      progress(1);
      return const NativeLane();
    }
    await Future.wait<void>(<Future<void>>[
      signals.boot(),
      attribution.start(),
    ]);
    if (!await probe.canReachNetwork()) {
      progress(1);
      return const NativeLane();
    }
    progress(0.55);
    await attribution.awaitSignals();
    final reply = await _requestConfig();
    progress(1);
    if (!reply.hasDestination) return const NativeLane();
    await vault.saveRoute(LaneRoute.portal);
    return PortalLane(reply.url!);
  }

  Future<RelayReply> _requestConfig({String? token}) async {
    final body = await attribution.compose(
      locale: Platform.localeName.replaceAll('-', '_'),
      pushToken: token ?? signals.token,
    );
    return dispatch.request(body);
  }

  Future<void> _backgroundDispatch() async {
    try {
      await Future.wait<void>(<Future<void>>[
        signals.boot(),
        attribution.awaitSignals(),
      ]);
      await _requestConfig();
    } catch (_) {}
  }

  Future<void> _refreshForToken(String token) async {
    try {
      await _requestConfig(token: token);
    } catch (_) {}
  }
}
