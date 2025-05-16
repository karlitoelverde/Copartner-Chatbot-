import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:copartner/services/theme_provider.dart';
import 'package:copartner/services/language_provider.dart';

class AppearanceSettingsScreen extends StatefulWidget {
  const AppearanceSettingsScreen({super.key});

  @override
  State<AppearanceSettingsScreen> createState() =>
      _AppearanceSettingsScreenState();
}

class _AppearanceSettingsScreenState extends State<AppearanceSettingsScreen> {
  late bool _tempIsDarkMode;

  @override
  void initState() {
    super.initState();
    _tempIsDarkMode = context.read<ThemeProvider>().isDarkMode;
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final languageProvider = context.watch<LanguageProvider>();
    final isEnglish = languageProvider.isEnglish;

    // Check current theme to adapt colors
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    final Color appBarColor = isDarkMode ? Colors.grey[850]! : Colors.white;
    final Color textColor = isDarkMode ? Colors.white : Colors.black;
    final Color backgroundColor = isDarkMode ? Colors.grey[900]! : Colors.white;
    final Color iconColor = isDarkMode ? Colors.white70 : Colors.black;

    final screenTitle =
        isEnglish ? "Appearance Settings" : "Mga Setting ng Hitsura";
    final headingText =
        isEnglish ? "Select your preferred appearance:" : "Piliin ang Mode ng Hitsura:";
    final lightText = isEnglish ? "Light Mode" : "Maliwanag";
    final darkText = isEnglish ? "Dark Mode" : "Madilim";
    final saveText = isEnglish ? "Save" : "I-save";

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: appBarColor,
        elevation: 0,
        automaticallyImplyLeading: true,
        iconTheme: IconThemeData(color: iconColor),
        title: Text(
          screenTitle,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: textColor,
            fontFamily: "Poppins",
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Text(
              headingText,
              style: TextStyle(
                fontSize: 17,
                fontFamily: "Poppins",
                fontWeight: FontWeight.w500,
                color: textColor,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),

            // Light Mode Radio
            RadioListTile<bool>(
              title: Text(
                lightText,
                style: TextStyle(
                  fontFamily: "Poppins",
                  fontSize: 15,
                  color: textColor,
                ),
              ),
              value: false,
              groupValue: _tempIsDarkMode,
              activeColor: iconColor,
              onChanged: (val) {
                setState(() {
                  _tempIsDarkMode = val!;
                });
              },
            ),

            // Dark Mode Radio
            RadioListTile<bool>(
              title: Text(
                darkText,
                style: TextStyle(
                  fontFamily: "Poppins",
                  fontSize: 15,
                  color: textColor,
                ),
              ),
              value: true,
              groupValue: _tempIsDarkMode,
              activeColor: iconColor,
              onChanged: (val) {
                setState(() {
                  _tempIsDarkMode = val!;
                });
              },
            ),
            const Spacer(),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  themeProvider.setDarkMode(_tempIsDarkMode);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD62229),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  saveText,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    fontFamily: "Poppins",
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
