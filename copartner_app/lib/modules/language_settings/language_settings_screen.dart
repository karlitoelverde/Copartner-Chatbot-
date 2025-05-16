import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:copartner/services/language_provider.dart';

class LanguageSettingsScreen extends StatefulWidget {
  const LanguageSettingsScreen({Key? key}) : super(key: key);

  @override
  State<LanguageSettingsScreen> createState() => _LanguageSettingsScreenState();
}

class _LanguageSettingsScreenState extends State<LanguageSettingsScreen> {
  late String _tempSelectedLanguage;
  final double _radioFontSize = 20.0;

  @override
  void initState() {
    super.initState();
    // Get current language from provider to set the initial radio selection
    final isEnglish = context.read<LanguageProvider>().isEnglish;
    _tempSelectedLanguage = isEnglish ? "English" : "Tagalog";
  }

  @override
  Widget build(BuildContext context) {
    // Access the theme to check for dark mode
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    // Define app bar and background colors based on dark mode
    final Color appBarColor = isDarkMode ? Colors.grey[850]! : Colors.white;
    final Color textColor = isDarkMode ? Colors.white : Colors.black;
    final Color backgroundColor = isDarkMode ? Colors.grey[900]! : Colors.white;

    final languageProvider = context.watch<LanguageProvider>();
    final bool isEnglish = languageProvider.isEnglish;

    final screenTitle = isEnglish ? "Language Settings" : "Mga Setting ng Wika";
    final promptText = isEnglish
        ? "Select your preferred language:"
        : "Piliin ang iyong gustong wika:";
    final saveBtnText = isEnglish ? "Save" : "I-save";

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: appBarColor,
        elevation: 0,
        automaticallyImplyLeading: true,
        iconTheme: IconThemeData(color: textColor),
        title: Text(
          screenTitle,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: textColor,
            fontFamily: 'Poppins',
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Text(
              promptText,
              style: TextStyle(
                fontSize: 17,
                fontFamily: "Poppins",
                color: textColor,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),

            // English RadioListTile
            RadioListTile<String>(
              title: Text(
                "English",
                style: TextStyle(
                  fontFamily: "Poppins",
                  fontSize: 15,
                  color: textColor,
                ),
              ),
              value: "English",
              groupValue: _tempSelectedLanguage,
              activeColor: isDarkMode ? Colors.white70 : Colors.black87,
              onChanged: (value) {
                setState(() {
                  _tempSelectedLanguage = value!;
                });
              },
            ),

            // Tagalog RadioListTile
            RadioListTile<String>(
              title: Text(
                "Tagalog",
                style: TextStyle(
                  fontFamily: "Poppins",
                  fontSize: 15,
                  color: textColor,
                ),
              ),
              value: "Tagalog",
              groupValue: _tempSelectedLanguage,
              activeColor: isDarkMode ? Colors.white70 : Colors.black87,
              onChanged: (value) {
                setState(() {
                  _tempSelectedLanguage = value!;
                });
              },
            ),
            const Spacer(),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  // Update the global language
                  languageProvider.setLanguage(_tempSelectedLanguage);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD62229),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  saveBtnText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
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
