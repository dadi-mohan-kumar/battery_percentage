import 'package:battery_plus/battery_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'battery_logger.dart';
import 'firebase_options.dart';
import 'notion_service.dart';

/// Runs in a separate headless isolate when a push arrives while the app is
/// in the background or terminated. Must be top-level and kept by the compiler.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (!_shouldLog(message)) return;
  try {
    await captureAndLog(source: 'push');
  } catch (e) {
    debugPrint('[BatteryLogger] background log failed: $e');
  }
}

/// Logs on every push, unless the push carries custom data `action` set to
/// something other than `log_battery`.
bool _shouldLog(RemoteMessage m) {
  final action = m.data['action'];
  return action == null || action == 'log_battery';
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  runApp(const BatteryApp());
}

class BatteryApp extends StatelessWidget {
  const BatteryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Battery Logger',
      theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String? _token;
  int? _level;
  String _status = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(alert: true, badge: true, sound: true);

    // Push received while the app is open (foreground).
    FirebaseMessaging.onMessage.listen((message) async {
      if (!_shouldLog(message)) return;
      await _log(source: 'push-foreground');
    });

    // getToken() is deprecated in favour of register()/onRegistered (FID), but
    // the Firebase console's "Send test message" needs a classic FCM token.
    // ignore: deprecated_member_use
    final token = await messaging.getToken();
    debugPrint('[BatteryLogger] FCM token: $token');
    // ignore: deprecated_member_use
    messaging.onTokenRefresh.listen((t) => setState(() => _token = t));

    final level = await Battery().batteryLevel;
    if (!mounted) return;
    setState(() {
      _token = token;
      _level = level;
      if (!NotionService.isConfigured) {
        _status = 'Notion not configured: run with --dart-define values.';
      }
    });
  }

  Future<void> _log({required String source}) async {
    setState(() {
      _busy = true;
      _status = 'Logging…';
    });
    try {
      final level = await captureAndLog(source: source);
      final now = DateTime.now();
      final hhmm =
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      _level = level;
      _status = 'Logged $level% to Notion at $hhmm';
    } catch (e) {
      _status = 'Failed: $e';
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Battery Logger')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            _level == null ? '--%' : '$_level%',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.displayLarge,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : () => _log(source: 'manual'),
            icon: const Icon(Icons.cloud_upload),
            label: const Text('Log now'),
          ),
          const SizedBox(height: 12),
          Text(_status, textAlign: TextAlign.center),
          const Divider(height: 40),
          const Text('FCM token (paste in Firebase console → Send test message):'),
          const SizedBox(height: 8),
          SelectableText(_token ?? 'Fetching…',
              style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _token == null
                ? null
                : () {
                    Clipboard.setData(ClipboardData(text: _token!));
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Token copied')));
                  },
            icon: const Icon(Icons.copy),
            label: const Text('Copy token'),
          ),
        ],
      ),
    );
  }
}
