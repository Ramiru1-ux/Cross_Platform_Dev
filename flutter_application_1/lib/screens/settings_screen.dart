import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'search_screen.dart';

class SettingsScreen extends StatefulWidget {
  final bool isDarkMode;
  final Function(bool) onThemeChanged;
  final Function(double) onFontSizeChanged;

  const SettingsScreen({
    super.key,
    required this.isDarkMode,
    required this.onThemeChanged,
    required this.onFontSizeChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool notificationsEnabled = true;
  double fontSize = 16;

  @override
  void initState() {
    super.initState();
    // load saved font size when screen initializes
    _loadFontSize();
  }

  // retrieves font size from SharedPreferences
  Future<void> _loadFontSize() async {
    final prefs = await SharedPreferences.getInstance();
    final savedSize = prefs.getDouble('fontSize') ?? 16;

    setState(() {
      fontSize = savedSize;
    });
  }

  // updates font size locally and globally
  Future<void> _updateFontSize(double value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('fontSize', value);

    widget.onFontSizeChanged(value); // propagate change to app

    setState(() {
      fontSize = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text("Settings", style: textTheme.titleLarge),
        actions: [
          // navigate to search screen
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SearchScreen()),
              );
            },
          ),
        ],
      ),

      body: ListView(
        padding: const EdgeInsets.all(8),
        children: [
          // toggle notifications (UI only)
          ListTile(
            title: Text("Notifications", style: textTheme.bodyLarge),
            trailing: Switch(
              value: notificationsEnabled,
              onChanged: (value) {
                setState(() {
                  notificationsEnabled = value;
                });

                // show feedback message
                ScaffoldMessenger.of(context).hideCurrentSnackBar();

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      value
                          ? "Notifications are enabled 🔔"
                          : "Notifications are disabled 🔕",
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
            ),
          ),

          const Divider(),

          // dark mode toggle (controlled by parent)
          ListTile(
            title: Text("Dark Mode", style: textTheme.bodyLarge),
            trailing: Switch(
              value: widget.isDarkMode,
              onChanged: widget.onThemeChanged,
            ),
          ),

          const Divider(),

          // font size slider with live update
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Font Size", style: textTheme.bodyLarge),

                const SizedBox(height: 6),

                Text(
                  "Current size: ${fontSize.toInt()} px",
                  style: textTheme.bodySmall,
                ),

                Slider(
                  value: fontSize,
                  min: 10,
                  max: 30,
                  divisions: 20,
                  label: fontSize.toStringAsFixed(0),
                  onChanged: (value) {
                    _updateFontSize(value);
                  },
                ),
              ],
            ),
          ),

          const Divider(),

          // about section describing the app
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Text(
              "About",
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          Container(
            margin: const EdgeInsets.symmetric(horizontal: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              "AstroLens is a mobile application that allows users to explore NASA’s vast collection of space images and videos. "
              "It features the Astronomy Picture of the Day (APOD), media exploration, search functionality, favorites saving, "
              "dark mode, and customizable font sizes to enhance accessibility and user experience.",
              textAlign: TextAlign.justify,
              style: textTheme.bodyMedium, // scales with selected font size
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
