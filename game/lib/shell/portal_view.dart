import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../relay/device_agent.dart';
import '../relay/link_probe.dart';
import '../relay/signal_hub.dart';
import 'offline_notice.dart';

// ----------------------------------------------------------------------------
// PORTAL VIEW — full-screen WebView shell (the "gray" experience).
//
// Bundled fixes:
//  • HUD            — immersiveSticky hides status + nav bars (re-applied on resume)
//  • keyboard       — resizeToAvoidBottomInset:false + JS scroll-into-view fix
//  • safe-area      — JS strips site safe-area insets to kill layout gaps
//  • autoplay       — media gesture requirement disabled on Android
//  • cookies        — third-party cookies accepted (affiliate sites need them)
//  • file upload    — <input type=file> bridged to file_picker
//  • external links — intent/market/tel/mailto/custom schemes → OS
//  • back button    — in-page history first, never exits the app
//  • redirect loop  — bounded retry from the last good URL
//  • no internet    — connectivity drop swaps to OfflineNotice, retry reloads URL
//  • warm push      — signalHub.onInboundUrl loads the URL live in place
// ----------------------------------------------------------------------------

class PortalView extends StatefulWidget {
  const PortalView({
    super.key,
    required this.url,
    required this.signalHub,
    required this.linkProbe,
  });

  final String url;
  final SignalHub signalHub;
  final LinkProbe linkProbe;

  @override
  State<PortalView> createState() => _PortalViewState();
}

class _PortalViewState extends State<PortalView> with WidgetsBindingObserver {
  late final WebViewController _controller;
  bool _loading = true;
  bool _leftForOffline = false;

  StreamSubscription<List<ConnectivityResult>>? _connSub;

  String? _lastGoodUrl;
  int _redirectRetries = 0;

  void _applyImmersive() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _applyImmersive();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _applyImmersive();

    _controller = _buildController();
    _controller.loadRequest(Uri.parse(widget.url));

    // Warm push tap → load the URL live (one-time, never persisted).
    widget.signalHub.onInboundUrl = (url) {
      if (mounted) _controller.loadRequest(Uri.parse(url));
    };

    _connSub = widget.linkProbe.changes.listen((states) {
      if (states.every((s) => s == ConnectivityResult.none)) {
        _bailToOfflineIfDown();
      }
    });
  }

  WebViewController _buildController() {
    late final PlatformWebViewControllerCreationParams params;
    if (WebViewPlatform.instance is AndroidWebViewPlatform) {
      params = AndroidWebViewControllerCreationParams();
    } else {
      params = const PlatformWebViewControllerCreationParams();
    }

    final controller = WebViewController.fromPlatformCreationParams(params)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setUserAgent(deviceAgent.userAgent)
      ..enableZoom(false)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _loading = true);
          },
          onPageFinished: (_) {
            _redirectRetries = 0;
            if (mounted) setState(() => _loading = false);
            _injectSafeAreaKill();
            _injectKeyboardFix();
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame != true) return;
            final desc = error.description.toLowerCase();
            final loop = desc.contains('too_many_redirects') ||
                desc.contains('too many redirects') ||
                error.errorCode == -1007 ||
                error.errorCode == -9;
            if (loop && _lastGoodUrl != null && _redirectRetries < 3) {
              _redirectRetries++;
              _controller.loadRequest(Uri.parse(_lastGoodUrl!));
              return;
            }
            _bailToOfflineIfDown();
          },
          onHttpError: (_) {},
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri == null) return NavigationDecision.prevent;
            const web = {'http', 'https', 'about', 'data', 'blob'};
            if (web.contains(uri.scheme)) {
              if (request.isMainFrame) _lastGoodUrl = request.url;
              return NavigationDecision.navigate;
            }
            _launchExternal(uri);
            return NavigationDecision.prevent;
          },
        ),
      );

    final platform = controller.platform;
    if (platform is AndroidWebViewController) {
      platform.setMediaPlaybackRequiresUserGesture(false);
      platform.setOnShowFileSelector(_pickFiles);
      final cookies = AndroidWebViewCookieManager(
        AndroidWebViewCookieManagerCreationParams
            .fromPlatformWebViewCookieManagerCreationParams(
          const PlatformWebViewCookieManagerCreationParams(),
        ),
      );
      cookies.setAcceptThirdPartyCookies(platform, true);
    }

    return controller;
  }

  Future<void> _bailToOfflineIfDown() async {
    if (_leftForOffline) return;
    final online = await widget.linkProbe.online();
    if (online || !mounted) return;
    _leftForOffline = true;

    final current = await _controller.currentUrl() ?? widget.url;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => OfflineNotice(
          linkProbe: widget.linkProbe,
          retryBuilder: (_) => PortalView(
            url: current,
            signalHub: widget.signalHub,
            linkProbe: widget.linkProbe,
          ),
        ),
      ),
    );
  }

  Future<void> _launchExternal(Uri uri) async {
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Future<List<String>> _pickFiles(FileSelectorParams params) async {
    try {
      final result = await FilePicker.pickFiles(
        allowMultiple: params.mode == FileSelectorMode.openMultiple,
        type: FileType.any,
      );
      if (result != null && result.files.isNotEmpty) {
        return result.files
            .where((f) => f.path != null)
            .map((f) => Uri.file(f.path!).toString())
            .toList();
      }
    } catch (_) {}
    return const [];
  }

  /// Scrolls a focused input above the soft keyboard. behavior:'auto' is
  /// mandatory — 'smooth' fights the keyboard animation and makes it jump,
  /// which is the landscape glitch reported in QA.
  void _injectKeyboardFix() {
    _controller.runJavaScript('''
(function(){
  if (window.__zbKbFix) return;
  window.__zbKbFix = true;
  function isField(el){
    return el && (el.tagName==='INPUT'||el.tagName==='TEXTAREA'||el.isContentEditable);
  }
  function lift(){
    var el=document.activeElement;
    if(!isField(el)) return;
    var vp=window.visualViewport;
    if(vp){
      var r=el.getBoundingClientRect();
      var bottom=vp.offsetTop+vp.height;
      if(r.bottom>bottom-20||r.top<vp.offsetTop){
        el.scrollIntoView({behavior:'auto',block:'nearest'});
      }
    } else {
      el.scrollIntoView({behavior:'auto',block:'nearest'});
    }
  }
  document.addEventListener('focusin',function(e){
    if(isField(e.target)) setTimeout(lift,350);
  });
  if(window.visualViewport){
    var prev=window.visualViewport.height;
    window.visualViewport.addEventListener('resize',function(){
      var h=window.visualViewport.height;
      if(h<prev) setTimeout(lift,120);
      prev=h;
    });
  }
})();
''');
  }

  /// Removes the site's own safe-area padding so the immersive WebView fills
  /// the screen without gaps. Re-applies on SPA route changes.
  void _injectSafeAreaKill() {
    _controller.runJavaScript(r'''
(function(){
  if(window.__zbAreaKill) return;
  window.__zbAreaKill=true;
  var ID='__zbsa';
  var CSS=':root{'+
    '--safe-area-inset-top:0px!important;--safe-area-inset-right:0px!important;'+
    '--safe-area-inset-bottom:0px!important;--safe-area-inset-left:0px!important;'+
    '--sat:0px!important;--sar:0px!important;--sab:0px!important;--sal:0px!important;'+
  '}html,body,#__nuxt,#__layout,#app,#root{'+
    'padding-top:0!important;padding-left:0!important;padding-right:0!important;margin-top:0!important;'+
  '}';
  function apply(){
    var head=document.head||document.documentElement;
    if(!head) return;
    var m=document.querySelector('meta[name="viewport"]');
    if(m && !/viewport-fit\s*=\s*contain/i.test(m.getAttribute('content')||'')){
      var c=(m.getAttribute('content')||'').replace(/,?\s*viewport-fit\s*=\s*\w+/ig,'').trim();
      m.setAttribute('content', c+(c?', ':'')+'viewport-fit=contain');
    }
    var s=document.getElementById(ID);
    if(!s){s=document.createElement('style');s.id=ID;head.appendChild(s);}
    if(s.textContent!==CSS) s.textContent=CSS;
  }
  apply();
  ['pushState','replaceState'].forEach(function(fn){
    var orig=history[fn];
    history[fn]=function(){var r=orig.apply(this,arguments);setTimeout(apply,80);setTimeout(apply,400);return r;};
  });
  window.addEventListener('popstate',function(){setTimeout(apply,80);});
  setInterval(apply,2500);
})();
''');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connSub?.cancel();
    widget.signalHub.onInboundUrl = null;
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final viewPadding = MediaQuery.of(context).viewPadding;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _controller.canGoBack()) {
          await _controller.goBack();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        // CRITICAL: must stay false so the JS keyboard fix can lift inputs
        // instead of the whole WebView being squashed.
        resizeToAvoidBottomInset: false,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              // Portrait: clear the status-bar/notch at the top.
              // Landscape: the camera cutout sits on a side, so pad left/right
              // to keep content out from under it.
              padding: EdgeInsets.only(
                top: landscape ? 0 : viewPadding.top,
                left: landscape ? viewPadding.left : 0,
                right: landscape ? viewPadding.right : 0,
              ),
              child: WebViewWidget(controller: _controller),
            ),
            if (_loading)
              Container(
                color: Colors.black.withValues(alpha: 0.5),
                child: const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF4BE8FF)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
