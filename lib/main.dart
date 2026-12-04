import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'aesthetic_screen.dart';
import 'auth_screen.dart';
import 'database.dart';
import 'models.dart';
import 'theme.dart';
import 'theme_prefs.dart';
import 'wardrobe_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  db = await AppDatabase.open();
  final initialDark = await ThemePrefs.loadThemeMode();
  runApp(StyleApp(initialDarkMode: initialDark));
}

class StyleApp extends StatefulWidget {
  const StyleApp({super.key, this.initialDarkMode = true});

  final bool initialDarkMode;

  @override
  State<StyleApp> createState() => _StyleAppState();
}

class _StyleAppState extends State<StyleApp> {
  User? _user;
  bool _changingStyle = false;
  late bool _isDarkMode = widget.initialDarkMode;

  void _toggleTheme() {
    setState(() => _isDarkMode = !_isDarkMode);
    ThemePrefs.saveThemeMode(_isDarkMode);
  }

  void _onLogin(User u) => setState(() {
    _user = u;
    _changingStyle = false;
  });

  void _onAestheticSaved(String id) => setState(() {
    _user = User(_user!.id, _user!.email, id);
    _changingStyle = false;
  });

  void _logout() => setState(() => _user = null);

  @override
  Widget build(BuildContext context) {
    final a = aestheticById(_user?.aesthetic);
    final accent = a == null ? AppColors.brand : Color(a.color);
    final baseTheme = appTheme(accent);

    final activeTheme = _isDarkMode
        ? baseTheme
        : baseTheme.copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF6F6F9),
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.light,
      ).copyWith(
        primary: accent,
        surface: Colors.white,
        onSurface: const Color(0xFF14141A),
      ),
    );

    // Which screen to show: login -> picker -> wardrobe.
    Widget screen;
    if (_user == null) {
      screen = AuthScreen(onLogin: _onLogin);
    } else if (_user!.aesthetic == null || _changingStyle) {
      screen = AestheticPickerScreen(
        user: _user!,
        onSaved: _onAestheticSaved,
        onCancel: _user!.aesthetic == null
            ? null
            : () => setState(() => _changingStyle = false),
        onLogout: _logout,
      );
    } else {
      screen = WardrobeScreen(
        key: ValueKey('${_user!.id}-${_user!.aesthetic}'),
        user: _user!,
        isDarkMode: _isDarkMode,
        onToggleTheme: _toggleTheme,
        onChangeStyle: () => setState(() => _changingStyle = true),
        onLogout: _logout,
      );
    }

    return MaterialApp(
      title: 'StyleTS',
      debugShowCheckedModeBanner: false,
      theme: activeTheme,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: (_isDarkMode
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark)
            .copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor:
          _isDarkMode ? AppColors.bg : const Color(0xFFF6F6F9),
          systemNavigationBarIconBrightness:
          _isDarkMode ? Brightness.light : Brightness.dark,
        ),
        child: child!,
      ),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.03),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: screen,
      ),
    );
  }
}