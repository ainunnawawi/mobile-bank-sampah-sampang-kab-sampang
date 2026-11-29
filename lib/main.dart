import 'dart:async';
import 'package:flutter/material.dart';
import 'package:app_links/app_links.dart';
import 'services/api_service.dart';
import 'utils/app_colors.dart';
import 'utils/app_settings.dart';
import 'screens/auth/login_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSub;

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    super.dispose();
  }

  void _initDeepLinks() {
    _linkSub = _appLinks.uriLinkStream.listen((uri) async {
      if (!mounted) return;
      if (uri.scheme == 'sajuang' && uri.host == 'verify-email') {
        final token = uri.queryParameters['token'] ?? '';
        final email = uri.queryParameters['email'] ?? '';

        if (token.isNotEmpty && email.isNotEmpty) {
          final result = await ApiService.verifikasiEmailToken(
            email: email,
            token: token,
          );
          if (!mounted) return;

          final isSuccess = result['success'] == true;
          final context = _navigatorKey.currentContext;
          if (context != null && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  (result['message'] ?? 'Verifikasi diproses').toString(),
                ),
                backgroundColor: isSuccess ? Colors.green : Colors.red,
              ),
            );
          }

          if (isSuccess) {
            final savedToken = await ApiService.getToken();
            if (!mounted) return;
            _navigatorKey.currentState?.pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (context) => savedToken != null
                    ? const DashboardScreen()
                    : const LoginScreen(),
              ),
              (route) => false,
            );
          }
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppSettings.themeMode,
      builder: (context, currentMode, _) {
        return ValueListenableBuilder<double>(
          valueListenable: AppSettings.textScale,
          builder: (context, currentScale, _) {
            return MaterialApp(
              navigatorKey: _navigatorKey,
              title: 'SAJUANG',
              debugShowCheckedModeBanner: false,
              themeMode: currentMode,
              theme: ThemeData(
                useMaterial3: true,
                brightness: Brightness.light,
                colorScheme: ColorScheme.fromSeed(
                  seedColor: AppColors.primarySage,
                  brightness: Brightness.light,
                ),
              ),
              darkTheme: ThemeData(
                useMaterial3: true,
                brightness: Brightness.dark,
                scaffoldBackgroundColor: const Color(0xFF121815),
                colorScheme: ColorScheme.fromSeed(
                  seedColor: AppColors.primarySage,
                  brightness: Brightness.dark,
                ),
              ),
              builder: (context, child) {
                final mediaQuery = MediaQuery.of(context);
                return MediaQuery(
                  data: mediaQuery.copyWith(
                    textScaler: TextScaler.linear(currentScale),
                  ),
                  child: child ?? const SizedBox.shrink(),
                );
              },
              home: FutureBuilder<bool>(
                future: ApiService.isSessionValid(maxDays: 7),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Scaffold(
                      body: Center(child: CircularProgressIndicator()),
                    );
                  }
                  return (snapshot.data == true)
                      ? const DashboardScreen()
                      : const LoginScreen();
                },
              ),
            );
          },
        );
      },
    );
  }
}