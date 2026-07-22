import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../infra/lane_vault.dart';
import '../infra/masked_client.dart';
import '../infra/reach_probe.dart';
import '../infra/signal_relay.dart';
import 'offline_page.dart';

/// Full-screen WebView shell that hosts the offer. Handles safe-area insets,
/// zoom lock, tap polish, keyboard lift, inline media, rotation reflow,
/// redirect-loop recovery, cold-start viewport settling and offline routing.
class RelayPortal extends StatefulWidget {
  const RelayPortal({
    super.key,
    required this.url,
    required this.vault,
    required this.probe,
    required this.signals,
    required this.client,
    this.coldLaunch = false,
  });

  final String url;
  final LaneVault vault;
  final ReachProbe probe;
  final SignalRelay signals;
  final MaskedClient client;
  final bool coldLaunch;

  @override
  State<RelayPortal> createState() => _RelayPortalState();
}

class _RelayPortalState extends State<RelayPortal> with WidgetsBindingObserver {
  late final WebViewController _controller;
  StreamSubscription<List<ConnectivityResult>>? _networkSubscription;
  bool _viewportReady = false;
  bool _coldReloadIssued = false;
  bool _offlineShown = false;
  int _redirectAttempts = 0;
  String? _lastMainUrl;
  Timer? _metricsDebounce;
  Size? _lastMetricsSize;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _enterImmersive();
    SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    final params = Platform.isIOS
        ? WebKitWebViewControllerCreationParams(
            allowsInlineMediaPlayback: true,
            mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
          )
        : const PlatformWebViewControllerCreationParams();
    _controller =
        WebViewController.fromPlatformCreationParams(
            params,
            onPermissionRequest: (request) => request.grant(),
          )
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setBackgroundColor(Colors.black)
          ..setUserAgent(widget.client.userAgent)
          ..enableZoom(false)
          ..setNavigationDelegate(_navigation());
    if (_controller.platform is WebKitWebViewController) {
      (_controller.platform as WebKitWebViewController)
          .setAllowsBackForwardNavigationGestures(true);
    }

    widget.signals.onDestination = (url) {
      final uri = Uri.tryParse(url);
      if (mounted && uri != null && uri.hasScheme) {
        _controller.loadRequest(uri);
      }
    };
    _networkSubscription = widget.probe.changes.listen((states) {
      if (states.every((state) => state == ConnectivityResult.none)) {
        _goOffline();
      }
    });

    if (widget.coldLaunch) {
      _settleColdViewport();
    } else {
      _viewportReady = true;
      _controller.loadRequest(Uri.parse(widget.url));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _consumePending());
  }

  void _enterImmersive() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  Future<void> _settleColdViewport() async {
    _enterImmersive();
    // Let immersive mode settle in the phone's ACTUAL orientation before the
    // WebView mounts so WKWebView measures the correct viewport. No forced
    // rotation nudge (that made cold-start push links open sideways then flip).
    await Future<void>.delayed(const Duration(milliseconds: 280));
    if (!mounted) return;
    setState(() => _viewportReady = true);
    await _controller.loadRequest(Uri.parse(widget.url));
  }

  @override
  void didChangeMetrics() {
    if (!mounted) return;
    setState(() {});
    final view = View.of(context);
    final size = view.physicalSize;
    final rotated = _lastMetricsSize != null &&
        ((_lastMetricsSize!.width < _lastMetricsSize!.height) !=
            (size.width < size.height));
    _lastMetricsSize = size;
    if (!rotated) return;
    _enterImmersive();
    _metricsDebounce?.cancel();
    _pokeReflow(const [40, 160, 320, 560, 850]);
  }

  void _pokeReflow(List<int> delaysMs) {
    for (final ms in delaysMs) {
      Timer(Duration(milliseconds: ms), () {
        if (!mounted) return;
        _controller.runJavaScript(
          'window.dispatchEvent(new Event("orientationchange"));'
          'window.dispatchEvent(new Event("resize"));'
          'if(window.visualViewport)'
          '  window.visualViewport.dispatchEvent(new Event("resize"));',
        ).catchError((_) {});
      });
    }
    _metricsDebounce = Timer(const Duration(milliseconds: 320), () {
      if (!mounted) return;
      _installInsetGuard();
      _installZoomLock();
      // Re-apply after rotation — WKWebView re-computes text-size-adjust on
      // orientation flips and, without an explicit lock, the landscape "auto
      // grown" font-size sticks after rotating back to portrait.
      _installTextSizeGuard();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _enterImmersive();
      _consumePending();
    }
  }

  Future<void> _consumePending() async {
    final value = await widget.vault.consumePushUrl();
    final uri = value == null ? null : Uri.tryParse(value);
    if (mounted && uri != null && uri.hasScheme) {
      await _controller.loadRequest(uri);
    }
  }

  NavigationDelegate _navigation() {
    return NavigationDelegate(
      onPageStarted: (url) {
        _lastMainUrl = url;
      },
      onPageFinished: (_) {
        _redirectAttempts = 0;
        _installInsetGuard();
        _installZoomLock();
        _installTextSizeGuard();
        _installTapPolish();
        _installKeyboardLift();
        _installFocusScaleGuard();
        _installInlinePlayback();
        Future<void>.delayed(const Duration(milliseconds: 800), () async {
          if (!mounted) return;
          setState(() {});
          await _controller.runJavaScript(
            'window.dispatchEvent(new Event("resize"));'
            'window.visualViewport?.dispatchEvent(new Event("resize"));',
          );
          _installInsetGuard();
          if (widget.coldLaunch && !_coldReloadIssued) {
            _coldReloadIssued = true;
            await _controller.reload();
          }
        });
      },
      onWebResourceError: (error) {
        // -999 = cancelled (a new navigation superseded this one).
        if (error.errorCode == -999) return;
        // WKWebView sometimes reports isForMainFrame null for the main
        // navigation — treat null as main-frame so a real load failure is
        // never silently swallowed.
        final mainFrame = error.isForMainFrame ?? true;
        final lower = error.description.toLowerCase();
        final redirectLoop = error.errorCode == -1007 ||
            lower.contains('too_many_redirects') ||
            lower.contains('too many redirects');
        if (redirectLoop && _lastMainUrl != null && _redirectAttempts < 3) {
          _redirectAttempts++;
          _controller.loadRequest(Uri.parse(_lastMainUrl!));
          return;
        }
        if (!mainFrame) return;
        _showOfflineAfterProbe();
      },
      onNavigationRequest: (request) {
        final uri = Uri.tryParse(request.url);
        if (uri == null) return NavigationDecision.prevent;
        if (<String>{'http', 'https', 'about', 'data', 'blob'}
            .contains(uri.scheme)) {
          if (request.isMainFrame) _lastMainUrl = request.url;
          return NavigationDecision.navigate;
        }
        launchUrl(uri, mode: LaunchMode.externalApplication);
        return NavigationDecision.prevent;
      },
    );
  }

  Future<void> _showOfflineAfterProbe() async {
    if (_offlineShown) return;
    bool online = true;
    try {
      online = await widget.probe.canReachNetwork();
    } catch (_) {
      online = false;
    }
    if (online) return;
    _goOffline();
  }

  Future<void> _goOffline() async {
    if (_offlineShown || !mounted) return;
    _offlineShown = true;
    String current;
    try {
      current = await _controller.currentUrl() ?? widget.url;
    } catch (_) {
      current = widget.url;
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => OfflinePage(
          probe: widget.probe,
          retryBuilder: (_) => RelayPortal(
            url: current,
            vault: widget.vault,
            probe: widget.probe,
            signals: widget.signals,
            client: widget.client,
          ),
        ),
      ),
    );
  }

  void _installInsetGuard() {
    _controller.runJavaScript(r'''
(() => {
  const view = window;
  if (view.__rrrInsetLock) return;
  view.__rrrInsetLock = true;
  const tag = 'rrr-inset-sheet';
  const css = [
    ':root{',
    '--safe-area-inset-top:0px!important;',
    '--safe-area-inset-right:0px!important;',
    '--safe-area-inset-bottom:0px!important;',
    '--safe-area-inset-left:0px!important;',
    '--sat:0px!important;--sar:0px!important;',
    '--sab:0px!important;--sal:0px!important;',
    '--safe-top:0px!important;--safe-right:0px!important;',
    '--safe-bottom:0px!important;--safe-left:0px!important;',
    '}',
    'html,body{overscroll-behavior:none!important;',
    'overscroll-behavior-y:none!important;}'
  ].join('');
  const kbOpen = () => {
    const vv = view.visualViewport;
    return !!vv && vv.height < view.innerHeight * 0.75;
  };
  const apply = () => {
    if (kbOpen()) return;
    const head = document.head || document.documentElement;
    if (!head) return;
    let meta = document.querySelector('meta[name="viewport"]');
    if (!meta) {
      meta = document.createElement('meta');
      meta.name = 'viewport';
      meta.content = 'width=device-width, initial-scale=1, viewport-fit=contain';
      head.appendChild(meta);
    } else {
      const trimmed = (meta.content || '')
        .replace(/,?\s*viewport-fit\s*=\s*\w+/ig, '').trim();
      meta.content = `${trimmed}${trimmed ? ', ' : ''}viewport-fit=contain`;
    }
    let sheet = document.getElementById(tag);
    if (!sheet) {
      sheet = document.createElement('style');
      sheet.id = tag;
      head.appendChild(sheet);
    }
    sheet.textContent = css;
  };
  const queue = () => {
    view.setTimeout(apply, 170);
    view.setTimeout(apply, 640);
  };
  ['pushState', 'replaceState'].forEach((fn) => {
    const orig = history[fn];
    history[fn] = function(...a) {
      const r = orig.apply(this, a);
      queue();
      return r;
    };
  });
  view.addEventListener('popstate', queue);
  apply();
  view.setInterval(apply, 2900);
})();
''');
  }

  void _installZoomLock() {
    _controller.runJavaScript(r'''
(() => {
  if (window.__rrrZoomLock) return;
  window.__rrrZoomLock = true;
  const setVp = () => {
    const head = document.head || document.documentElement;
    if (!head) return;
    let meta = document.querySelector('meta[name="viewport"]');
    if (!meta) {
      meta = document.createElement('meta');
      meta.setAttribute('name', 'viewport');
      head.appendChild(meta);
    }
    meta.setAttribute('content',
      'width=device-width, initial-scale=1.0, maximum-scale=1.0, ' +
      'minimum-scale=1.0, user-scalable=no, viewport-fit=contain');
  };
  setVp();
  const block = (e) => { e.preventDefault(); };
  ['gesturestart', 'gesturechange', 'gestureend'].forEach((t) =>
    document.addEventListener(t, block, {passive: false}));
  document.addEventListener('touchmove', (e) => {
    if (e.scale !== undefined && e.scale !== 1) e.preventDefault();
  }, {passive: false});
  let prevTap = 0;
  document.addEventListener('touchend', (e) => {
    const t = Date.now();
    if (t - prevTap <= 300) e.preventDefault();
    prevTap = t;
  }, {passive: false});
  ['pushState', 'replaceState'].forEach((fn) => {
    const orig = history[fn];
    history[fn] = function(...a) {
      const r = orig.apply(this, a);
      setTimeout(setVp, 150);
      return r;
    };
  });
  window.addEventListener('popstate', () => setTimeout(setVp, 150));
})();
''');
  }

  /// Locks WKWebView's automatic text inflation. Without this, iOS applies
  /// `-webkit-text-size-adjust` when rotating to a wider viewport (landscape)
  /// and the inflated size persists after rotating back to portrait — the
  /// classic "text got bigger and stayed bigger" symptom. The guard is
  /// idempotent (installed on every `onPageFinished` + re-applied after a
  /// rotation reflow) so SPA navigations and orientation flips can't undo it.
  void _installTextSizeGuard() {
    _controller.runJavaScript(r'''
(() => {
  const tag = 'rrr-text-size-lock';
  const apply = () => {
    const head = document.head || document.documentElement;
    if (!head) return;
    let sheet = document.getElementById(tag);
    if (!sheet) {
      sheet = document.createElement('style');
      sheet.id = tag;
      // Insert LAST so cascade lets our !important win over site styles.
      head.appendChild(sheet);
    } else if (sheet.parentNode !== head || sheet.nextSibling !== null) {
      // Site scripts may reorder <head>; keep our sheet at the end.
      head.appendChild(sheet);
    }
    sheet.textContent =
      'html{-webkit-text-size-adjust:100%!important;' +
      'text-size-adjust:100%!important;}' +
      'body,body *{-webkit-text-size-adjust:100%!important;' +
      'text-size-adjust:100%!important;}';
    // WKWebView also honours the inline attribute on <html>; belt-and-braces.
    const root = document.documentElement;
    if (root) {
      root.style.setProperty('-webkit-text-size-adjust', '100%', 'important');
      root.style.setProperty('text-size-adjust', '100%', 'important');
    }
  };
  if (!window.__rrrTextSize) {
    window.__rrrTextSize = true;
    // Re-apply on every rotation and SPA route change so nothing can win.
    window.addEventListener('orientationchange', () => setTimeout(apply, 60));
    window.addEventListener('resize', () => setTimeout(apply, 60));
    ['pushState', 'replaceState'].forEach((fn) => {
      const orig = history[fn];
      history[fn] = function(...a) {
        const r = orig.apply(this, a);
        setTimeout(apply, 80);
        return r;
      };
    });
    window.addEventListener('popstate', () => setTimeout(apply, 80));
  }
  apply();
})();
''');
  }

  void _installTapPolish() {
    _controller.runJavaScript(r'''
(() => {
  if (window.__rrrTapPolish) return;
  window.__rrrTapPolish = true;
  const s = document.createElement('style');
  s.id = 'rrr-tap-polish';
  s.textContent =
    '*{-webkit-tap-highlight-color:transparent!important;}' +
    '*:not(input):not(textarea):not([contenteditable="true"]){' +
      '-webkit-touch-callout:none!important;}';
  (document.head || document.documentElement).appendChild(s);
})();
''');
  }

  void _installKeyboardLift() {
    _controller.runJavaScript(r'''
(() => {
  if (window.__rrrKbLift) return;
  window.__rrrKbLift = true;
  const isField = (n) => !!n && (
    n.matches?.('input, textarea, select, [contenteditable="true"]')
  );
  const bring = () => {
    const a = document.activeElement;
    if (!isField(a)) return;
    a.scrollIntoView({behavior: 'auto', block: 'nearest'});
  };
  document.addEventListener('focusin', (e) => {
    if (isField(e.target)) window.setTimeout(bring, 350);
  }, true);
})();
''');
  }

  void _installFocusScaleGuard() {
    if (!Platform.isIOS) return;
    _controller.runJavaScript(r'''
(() => {
  if (window.__rrrFocusScale) return;
  window.__rrrFocusScale = true;
  const s = document.createElement('style');
  s.textContent =
    'input,textarea,select,[contenteditable="true"]{' +
    'font-size:max(16px,1em)!important;}';
  (document.head || document.documentElement).appendChild(s);
})();
''');
  }

  void _installInlinePlayback() {
    _controller.runJavaScript(r'''
(() => {
  if (window.__rrrInlineMedia) return;
  window.__rrrInlineMedia = true;
  const wake = (v) => {
    if (!(v instanceof HTMLVideoElement)) return;
    v.setAttribute('playsinline', '');
    v.setAttribute('webkit-playsinline', '');
    v.playsInline = true;
    v.autoplay = true;
    const p = v.play();
    if (p?.catch) p.catch(() => {});
  };
  const walk = (n) => {
    if (n instanceof HTMLVideoElement) wake(n);
    n.querySelectorAll?.('video').forEach(wake);
  };
  walk(document);
  new MutationObserver((recs) => {
    recs.forEach((rec) => rec.addedNodes.forEach(walk));
  }).observe(document.documentElement, {childList: true, subtree: true});
})();
''');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _metricsDebounce?.cancel();
    _networkSubscription?.cancel();
    widget.signals.onDestination = null;
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.of(context).viewPadding;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop && await _controller.canGoBack()) {
          await _controller.goBack();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        resizeToAvoidBottomInset: false,
        body: _viewportReady
            ? Padding(
                // Respect notch/Dynamic Island (top + sides) AND the home
                // indicator (bottom) in BOTH orientations. Cold-start uses
                // viewPadding (never EdgeInsets.zero).
                padding: EdgeInsets.only(
                  top: safe.top,
                  bottom: safe.bottom,
                  left: safe.left,
                  right: safe.right,
                ),
                child: WebViewWidget(controller: _controller),
              )
            : const ColoredBox(color: Colors.black),
      ),
    );
  }
}
