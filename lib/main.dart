import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  final TrackFlowApi _api = TrackFlowApi();
  TrackFlowUser? _user;
  bool _loading = true;
  bool _showOnboarding = false;
  String? _startupError;
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final preferencesFuture = SharedPreferences.getInstance();
      await _api.restoreSession();
      if (_api.hasSession) {
        try {
          final response = await _api.settings();
          _user =
              TrackFlowUser.fromJson(response['user'] as Map<String, dynamic>);
          _themeMode = _parseThemeMode((response['settings']
              as Map<String, dynamic>)['theme'] as String?);
        } on TrackFlowApiException catch (error) {
          if (error.statusCode == 401) {
            await _api.clearSession();
          } else {
            _user = await _api.cachedUser();
            if (_user == null) rethrow;
          }
        }
      } else {
        _user = await _api.cachedUser();
      }
      final preferences = await preferencesFuture;
      _showOnboarding =
          _user == null && !(preferences.getBool('onboarded') ?? false);
    } on TrackFlowApiException catch (error) {
      _startupError = error.message;
    } catch (error) {
      _startupError = 'Could not open TrackFlow. Please try again.';
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _completeOnboarding() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('onboarded', true);
    if (mounted) setState(() => _showOnboarding = false);
  }

  void _signIn(TrackFlowUser user) {
    setState(() {
      _user = user;
      _showOnboarding = false;
      _startupError = null;
    });
    _loadAccountSettings();
  }

  Future<void> _loadAccountSettings() async {
    try {
      final response = await _api.settings();
      if (!mounted) return;
      setState(() {
        _themeMode = _parseThemeMode(
            (response['settings'] as Map<String, dynamic>)['theme'] as String?);
        _user =
            TrackFlowUser.fromJson(response['user'] as Map<String, dynamic>);
      });
    } on TrackFlowApiException catch (error) {
      if (mounted) setState(() => _startupError = error.message);
    }
  }

  ThemeMode _parseThemeMode(String? value) => switch (value) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  void _updateTheme(ThemeMode mode) => setState(() => _themeMode = mode);

  void _updateUser(TrackFlowUser user) => setState(() => _user = user);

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
                : _showOnboarding
                    ? OnboardingScreen(onDone: _completeOnboarding)
                    : AuthScreen(
                        api: _api,
                        startupError: _startupError,
                        onSignedIn: _signIn,
                        onRetry: () {
                          setState(() => _loading = true);
                          _initialize();
                        },
                      ),
      );
}
