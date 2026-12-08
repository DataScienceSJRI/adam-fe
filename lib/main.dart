import 'package:adam/core/constants/supabase_config.dart';
import 'package:adam/service/navigation_service.dart';
import 'package:adam/service/notification_service.dart';
import 'package:adam/service/token_manager.dart';
import 'package:adam/ui/screens/dashboard/dashboard_wrapper.dart';
import 'package:adam/ui/screens/login/login_screen.dart';
import 'package:adam/ui/utils/shimmer.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  try {
    await NotificationService().init();
  } catch (e) {
    debugPrint("OneSignal init failed: $e");
  }

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  final TokenManager _tokenManager = TokenManager();

  late final Future<bool> _loginCheck = isLoggedIn();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state != AppLifecycleState.resumed) return;

    debugPrint("📱 App resumed");

    try {
      final prefs = await SharedPreferences.getInstance();
      final hadSession = (prefs.getString('access_token') ?? '').isNotEmpty;
      if (!hadSession) return;

      final token = await _tokenManager.getValidAccessToken();

      if (token == null || token.isEmpty) {
        debugPrint("❌ Session expired. Logging out.");

        await _tokenManager.clearSession();

        NavigationService.navigatorKey.currentState?.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      } else {
        debugPrint("✅ Token valid");
      }
    } catch (e) {
      debugPrint("🚨 Error while validating token: $e");
    }
  }

  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');
    return token != null && token.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: NavigationService.navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'ADAM Study',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: FutureBuilder<bool>(
        future: _loginCheck,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Scaffold(body: Center(child: Shimmer.card()));
          }

          if (snapshot.data == true) {
            return const MainScreenWrapper();
          }

          return const LoginScreen();
        },
      ),
    );
  }
}
