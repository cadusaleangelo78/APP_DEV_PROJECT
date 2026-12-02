import 'package:flutter/material.dart';

import 'api.dart';
import 'models.dart';
import 'screens.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TrackFlowApp());
}

class TrackFlowApp extends StatefulWidget {
  const TrackFlowApp({super.key});

  @override
  State<TrackFlowApp> createState() => _TrackFlowAppState();
}

class _TrackFlowAppState extends State<TrackFlowApp> {
  final TrackFlowApi _api = TrackFlowApi(localOnly: true);
  TrackFlowUser? _user;
  bool _loading = true;
  String? _startupError;
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _api.initializeLocal();
      _user = await _api.currentUser();
      final response = await _api.settings();
      _themeMode = _parseThemeMode(
          (response['settings'] as Map<String, dynamic>)['theme'] as String?);
    } catch (error) {
      _startupError = 'Could not open local TrackFlow storage: $error';
    }
    if (mounted) setState(() => _loading = false);
  }

  ThemeMode _parseThemeMode(String? value) => switch (value) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  void _updateTheme(ThemeMode mode) => setState(() => _themeMode = mode);

  void _updateUser(TrackFlowUser user) => setState(() => _user = user);

  void _signIn(TrackFlowUser user) {
    setState(() {
      _user = user;
      _startupError = null;
    });
  }

  Future<void> _signOut() async {
    try {
      await _api.logout();
    } catch (_) {
      await _api.clearSession();
    }
    if (mounted) setState(() => _user = null);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'TrackFlow',
        debugShowCheckedModeBanner: false,
        theme: buildTrackFlowTheme(),
        darkTheme: buildTrackFlowDarkTheme(),
        themeMode: _themeMode,
        home: _loading
            ? const SplashScreen()
            : _user != null
                ? HomeScreen(
                    api: _api,
                    user: _user!,
                    onSignOut: _signOut,
                    onProfileUpdated: _updateUser,
                    onThemeChanged: _updateTheme,
                  )
                : _startupError != null
                    ? Scaffold(
                        body: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_startupError!, textAlign: TextAlign.center),
                                const SizedBox(height: 12),
                                FilledButton(
                                  onPressed: () {
                                    setState(() => _loading = true);
                                    _initialize();
                                  },
                                  child: const Text('Try again'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : AuthScreen(
                      api: _api,
                      onSignedIn: _signIn,
                      startupError: _startupError,
                      onRetry: () {
                        setState(() => _loading = true);
                        _initialize();
                      },
                      ),
      );
}
