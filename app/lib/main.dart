import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'screens/auth_screen.dart';
import 'screens/shell.dart';
import 'session.dart';
import 'theme.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final session = Session(Api(), await SharedPreferences.getInstance());
  session.restore();
  runApp(ChangeNotifierProvider.value(value: session, child: const BuySellApp()));
}

class BuySellApp extends StatefulWidget {
  const BuySellApp({super.key});

  @override
  State<BuySellApp> createState() => _BuySellAppState();
}

class _BuySellAppState extends State<BuySellApp> {
  final _navigator = GlobalKey<NavigatorState>();
  int? _userId;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => context.read<Session>().checkSession());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    // After sign-out (or an expired session), close any screens stacked above the home route.
    if (_userId != null && session.user == null) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _navigator.currentState?.popUntil((r) => r.isFirst));
    }
    _userId = session.user?.id;

    return MaterialApp(
      title: 'BuySell',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigator,
      // Tapping outside a field closes the keyboard (the iOS number pad has no Done key).
      builder: (context, child) => GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: child,
      ),
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: session.themeMode,
      // Lets photo galleries and chip rows be dragged with a mouse on macOS.
      scrollBehavior: const MaterialScrollBehavior()
          .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
      home: session.loading
          ? const Splash()
          : session.startupError != null
              ? Scaffold(
                  body: EmptyState(
                    icon: Icons.cloud_off_outlined,
                    title: session.startupError!,
                    action: FilledButton(onPressed: session.restore, child: const Text('Try again')),
                  ),
                )
              : session.user == null
                  ? const AuthScreen()
                  : const Shell(),
    );
  }
}

class Splash extends StatelessWidget {
  const Splash({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Logo(size: 96)));
}
