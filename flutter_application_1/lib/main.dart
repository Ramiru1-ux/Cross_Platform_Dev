import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  // ensures bindings are initialized before async operations
  WidgetsFlutterBinding.ensureInitialized();
  // loads environment variables (API key)
  await dotenv.load(fileName: ".env");

  runApp(const NasaApp());
}

class NasaApp extends StatefulWidget {
  const NasaApp({super.key});

  @override
  State<NasaApp> createState() => _NasaAppState();
}

class _NasaAppState extends State<NasaApp> {
  double fontSize = 16;
  bool isDarkMode = false;

  @override
  void initState() {
    super.initState();
    // load saved user preferences (font size + theme)
    _loadSettings();
  }

  // retrieves saved settings from SharedPreferences
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    setState(() {
      fontSize = prefs.getDouble('fontSize') ?? 16;
      isDarkMode = prefs.getBool('darkMode') ?? false;
    });
  }

  // updates global font size and saves it
  void _updateFontSize(double size) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('fontSize', size);

    setState(() {
      fontSize = size;
    });
  }

  // toggles dark mode and persists the value
  void toggleTheme(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('darkMode', value);

    setState(() {
      isDarkMode = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NASA Explorer',

      // light theme configuration with dynamic font sizes
      theme: ThemeData(
        brightness: Brightness.light,
        textTheme: TextTheme(
          bodyLarge: TextStyle(fontSize: fontSize),
          bodyMedium: TextStyle(fontSize: fontSize - 2),
          titleLarge: TextStyle(fontSize: fontSize + 2),
        ),
      ),

      // dark theme configuration with same font scaling
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        textTheme: TextTheme(
          bodyLarge: TextStyle(fontSize: fontSize),
          bodyMedium: TextStyle(fontSize: fontSize - 2),
          titleLarge: TextStyle(fontSize: fontSize + 2),
        ),
      ),

      // switches theme based on user preference
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,

      // main home screen with global controls passed down
      home: HomeScreen(
        isDarkMode: isDarkMode,
        onThemeChanged: toggleTheme,
        onFontSizeChanged: _updateFontSize,
      ),
    );
  }
}
