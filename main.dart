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
  final isDark = await ThemePrefs.loadThemeMode();
  runApp(StyleApp(initialDarkMode: isDark));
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

  void _onLogin(User u) => setState(() {
    _user = u;
    _changingStyle = false;
  });

  void _onAestheticSaved(String id) => setState(() {
    _user = User(_user!.id, _user!.email, id);
    _changingStyle = false;
  });

  void _logout() => setState(() {
    _user = null;
    _changingStyle = false;
  });

  Future<void> _toggleTheme() async {
    final next = !_isDarkMode;
    setState(() => _isDarkMode = next);
    await ThemePrefs.saveThemeMode(next);
  }

  @override
  Widget build(BuildContext context) {
    final a = aestheticById(_user?.aesthetic);
    final accent = a == null ? AppColors.brand : Color(a.color);
    final brightness = _isDarkMode ? Brightness.dark : Brightness.light;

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
        // New key when the style changes, so the wardrobe reloads.
        key: ValueKey('${_user!.id}-${_user!.aesthetic}'),
        user: _user!,
        onChangeStyle: () => setState(() => _changingStyle = true),
        onLogout: _logout,
        isDarkMode: _isDarkMode,
        onToggleTheme: _toggleTheme,
      );
    }

    return MaterialApp(
      title: 'StyleTS',
      debugShowCheckedModeBanner: false,
      theme: appTheme(accent, brightness: brightness),
      // Status-bar icons match the active theme brightness (Android).
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: (_isDarkMode
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark)
            .copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor:
          _isDarkMode ? AppColors.bg : const Color(0xFFF6F5F9),
          systemNavigationBarIconBrightness:
          _isDarkMode ? Brightness.light : Brightness.dark,
        ),
        child: child!,
      ),
      // Screens fade and slide in when they change.
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.03),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: KeyedSubtree(
          key: ValueKey('${_user?.id}-${_user?.aesthetic}-$_changingStyle'),
          child: screen,
        ),
      ),
    );
  }
}

/// One style the user can pick.
class Aesthetic {
  final String id;
  final String name;
  final String vibe;
  final int color; // ARGB accent colour used in the UI

  const Aesthetic(this.id, this.name, this.vibe, this.color);
}

const aesthetics = <Aesthetic>[
  Aesthetic('grunge', 'Grunge', 'Flannel, ripped denim, combat boots', 0xFF8D7B5A),
  Aesthetic('indie', 'Indie', 'Thrifted layers, cardigans, tote bags', 0xFFD9A441),
  Aesthetic('rock_punk', 'Rock Punk', 'Leather, studs, band tees, chains', 0xFFE0383E),
  Aesthetic('soft_boy', 'Soft Boy', 'Pastels, knitwear, pearls, loose fits', 0xFFB8A1E3),
  Aesthetic('y2k', 'Y2K', 'Baggy jeans, tiny tops, shiny accessories', 0xFF4FC3F7),
  Aesthetic('dark_academia', 'Dark Academia', 'Tweed, turtlenecks, loafers', 0xFF7B5E3B),
  Aesthetic('streetwear', 'Streetwear', 'Hoodies, sneakers, cargo pants', 0xFF66BB6A),
];

Aesthetic? aestheticById(String? id) {
  if (id == null) return null;
  for (final a in aesthetics) {
    if (a.id == id) return a;
  }
  return null;
}


class Outfit {
  final int id;
  final int userId;
  final String category;
  final String title;
  final String notes;
  final Uint8List image;
  final String createdAt;

  Outfit({
    required this.id,
    required this.userId,
    required this.category,
    required this.title,
    required this.notes,
    required this.image,
    required this.createdAt,
  });
}

/// Thrown by the database with a message that is safe to show to the user.
class AuthException implements Exception {
  final String message;

  AuthException(this.message);

  @override
  String toString() => message;
}