import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'device_agent.dart';
import 'vault.dart';

// ----------------------------------------------------------------------------
// SIGNAL HUB — Firebase Messaging + local notification display.
//
// Inbound-URL rules:
//   cold start (app killed)  → stash URL in the vault, boot gate consumes it
//   warm tap (backgrounded)  → fire onInboundUrl callback, never persisted
//   foreground push          → render a local notification; tap fires callback
//
// If Firebase is absent the hub fails silently and the app keeps working.
// ----------------------------------------------------------------------------

const String _channelId = 'high_importance_channel';
const String _channelName = 'High Importance Notifications';
const String _noteIcon = '@drawable/ic_notification';

@pragma('vm:entry-point')
Future<void> _backgroundSink(RemoteMessage message) async {
  // OS owns background delivery; nothing to do off-isolate.
}

class SignalHub {
  final Vault _vault;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  FirebaseMessaging? _fm;
  String? _token;
  bool _ready = false;

  /// Fired when a warm/foreground tap carries a one-time URL.
  void Function(String url)? onInboundUrl;

  /// Fired when the FCM token rotates.
  void Function(String token)? onTokenRotated;

  SignalHub(this._vault);

  String? get token => _token;

  Future<void> ignite() async {
    if (_ready) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _fm = FirebaseMessaging.instance;
      FirebaseMessaging.onBackgroundMessage(_backgroundSink);

      await _wireLocal();

      _token = await _fm!.getToken();
      _fm!.onTokenRefresh.listen((fresh) {
        _token = fresh;
        onTokenRotated?.call(fresh);
      });

      FirebaseMessaging.onMessage.listen(_renderForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(_handleWarmTap);

      final cold = await _fm!.getInitialMessage();
      if (cold != null) {
        final url = cold.data['url'] as String?;
        if (url != null && url.isNotEmpty) {
          await _vault.stashInboundUrl(url);
        }
      }

      _ready = true;
    } catch (_) {
      // Firebase not configured — push disabled, rest of app unaffected.
    }
  }

  Future<void> _wireLocal() async {
    const androidInit = AndroidInitializationSettings(_noteIcon);
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _local.initialize(
      settings: const InitializationSettings(android: androidInit, iOS: darwinInit),
      onDidReceiveNotificationResponse: (response) {
        final raw = response.payload;
        if (raw == null) return;
        try {
          final data = jsonDecode(raw) as Map<String, dynamic>;
          final url = data['url'] as String?;
          if (url != null && url.isNotEmpty) onInboundUrl?.call(url);
        } catch (_) {}
      },
    );

    if (Platform.isAndroid) {
      final androidPlugin = _local.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: 'Delivery channel for Zeus Rising alerts',
          importance: Importance.high,
        ),
      );
    }
  }

  /// Shows the system permission dialog. Records an OS block when the dialog
  /// is refused so the promo screen is never shown again (re-asking is a no-op
  /// on Android once denied).
  Future<bool> askPermission() async {
    final fm = _fm;
    if (fm == null) return false;
    final settings = await fm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    final status = settings.authorizationStatus;
    final granted = status == AuthorizationStatus.authorized ||
        status == AuthorizationStatus.provisional;
    await _vault.markPushGranted(granted);
    if (status == AuthorizationStatus.denied) {
      await _vault.markPushOsBlocked();
    }
    return granted;
  }

  void _renderForeground(RemoteMessage message) async {
    final note = message.notification;
    if (note == null || !Platform.isAndroid) return;

    final imageUrl = note.android?.imageUrl;
    AndroidNotificationDetails details = _plainDetails();

    if (imageUrl != null && imageUrl.isNotEmpty) {
      final bytes = await _fetchImage(imageUrl);
      if (bytes != null) {
        details = AndroidNotificationDetails(
          _channelId,
          _channelName,
          importance: Importance.high,
          priority: Priority.high,
          icon: _noteIcon,
          styleInformation: BigPictureStyleInformation(
            ByteArrayAndroidBitmap(bytes),
            largeIcon:
                const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
          ),
        );
      }
    }

    final payload =
        message.data.isNotEmpty ? jsonEncode(message.data) : null;
    await _local.show(
      id: note.hashCode,
      title: note.title,
      body: note.body,
      notificationDetails: NotificationDetails(android: details),
      payload: payload,
    );
  }

  AndroidNotificationDetails _plainDetails() =>
      const AndroidNotificationDetails(
        _channelId,
        _channelName,
        importance: Importance.high,
        priority: Priority.high,
        icon: _noteIcon,
      );

  void _handleWarmTap(RemoteMessage message) {
    final url = message.data['url'] as String?;
    if (url != null && url.isNotEmpty) onInboundUrl?.call(url);
  }

  Future<Uint8List?> _fetchImage(String url) async {
    try {
      final res = await deviceAgent
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) return res.bodyBytes;
    } catch (_) {}
    return null;
  }
}
