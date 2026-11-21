import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'api.dart';
import 'models.dart';
import 'session.dart';
import 'screens/details.dart';
import 'screens/notifications.dart';

/// App ka mukhya navigator — push tap par yahi se Notifications khulta hai.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

/// Push notification vyavastha — FCM token server par darj karna, app khula
/// ho to suchna dikhana, aur tap par Notifications screen kholna.
/// Koi bhi gadbad ho to app bina push ke aaram se chalta rehta hai.
class Push {
  static final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'bidmitra_alerts',
    'BidMitra Alerts',
    description: 'Naye tender, request update aur expert jawab ki suchnaein',
    importance: Importance.high,
  );

  /// Home ke ghanti (bell) par bina-padhi suchnaon ki ginati
  static final ValueNotifier<int> unread = ValueNotifier<int>(0);

  static bool _inited = false;

  /// Band app notification tap se khula ho to MainShell ise padhkar
  /// Notifications khol deta hai.
  static bool openNotificationsOnStart = false;

  static Future<void> init() async {
    if (_inited) return;
    _inited = true;
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);

      const settings = InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'));
      await _local.initialize(settings,
          onDidReceiveNotificationResponse: (_) => openNotifications());
      await _local
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_channel);

      final fm = FirebaseMessaging.instance;
      await fm.requestPermission(alert: true, badge: true, sound: true);
      FirebaseMessaging.onMessage.listen(_onForeground);
      FirebaseMessaging.onMessageOpenedApp
          .listen((_) => openNotifications());
      final initial = await fm.getInitialMessage();
      if (initial != null) openNotificationsOnStart = true;
      fm.onTokenRefresh.listen((t) => _sendToken(t));

      session.addListener(() {
        if (session.isLoggedIn) syncToken();
      });
      await syncToken();
      await refreshUnread();
    } catch (_) {
      // Push set na ho paye to bhi app rukega nahi
    }
  }

  static Future<void> syncToken() async {
    if (!session.isLoggedIn) return;
    try {
      final t = await FirebaseMessaging.instance.getToken();
      if (t != null) await _sendToken(t);
    } catch (_) {}
  }

  static Future<void> _sendToken(String token) async {
    if (!session.isLoggedIn) return;
    try {
      await registerFcmToken(token);
    } catch (_) {}
  }

  static Future<void> refreshUnread() async {
    if (!session.isLoggedIn) {
      unread.value = 0;
      return;
    }
    try {
      final r = await fetchNotifications();
      unread.value =
          r.items.where((n) => !n.read && n.type != 'admin').length;
    } catch (_) {}
  }

  static void _onForeground(RemoteMessage message) {
    final n = message.notification;
    if (n != null) {
      _local.show(
        n.hashCode,
        n.title,
        n.body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'bidmitra_alerts',
            'BidMitra Alerts',
            channelDescription:
                'Naye tender, request update aur expert jawab ki suchnaein',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
        ),
      );
    }
    refreshUnread();
  }

  static void openNotifications() {
    final nav = appNavigatorKey.currentState;
    if (nav == null) {
      openNotificationsOnStart = true;
      return;
    }
    nav.push(MaterialPageRoute(
      builder: (ctx) => NotificationsScreen(
        onOpenTender: (Tender t) {
          Navigator.of(ctx).push(MaterialPageRoute(
              builder: (_) => TenderDetailsScreen(tender: t)));
        },
      ),
    ));
  }
}
