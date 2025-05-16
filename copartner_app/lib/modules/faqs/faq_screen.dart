import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:copartner/services/language_provider.dart';
import 'package:copartner/services/theme_provider.dart';

class FAQScreen extends StatefulWidget {
  const FAQScreen({Key? key}) : super(key: key);

  @override
  State<FAQScreen> createState() => _FAQScreenState();
}

class _FAQScreenState extends State<FAQScreen> {
  int? _expandedIndex; // Tracks the currently expanded index

  @override
  Widget build(BuildContext context) {
    final isEnglish = Provider.of<LanguageProvider>(context).isEnglish;
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;

    // Colors based on the theme
    final Color appBarColor = isDarkMode ? Colors.grey[850]! : Colors.white;
    final Color textColor = isDarkMode ? Colors.white : Colors.black;
    final Color backgroundColor = isDarkMode ? Colors.grey[900]! : Colors.white;
    final Color iconColor = isDarkMode ? Colors.white70 : Colors.black;

    final titleText = isEnglish ? "FAQs" : "Mga Madalas Itanong";

    // -----------------------------------------------------------------------
    // ENGLISH FAQs about the CoPartner App & LDIMS
    // -----------------------------------------------------------------------
    final faqsEnglish = [
      {
        "question": "What is the CoPartner App?",
        "answer":
            "The CoPartner App is a virtual assistant designed for the Philippine National Police (PNP) to provide immediate support on common inquiries, account issues, and technical concerns related to the LDIMS system.\n"
      },
      {
        "question": "How do I use the CoPartner App?",
        "answer":
            "Simply navigate through the app’s menus, select a category, and the chatbot will guide you step-by-step. For issues that require personal attention, you can send a support ticket directly from the chat.\n"
      },
      {
        "question": "What are the benefits of using CoPartner?",
        "answer":
            "CoPartner offers instant responses, reduces waiting times, helps streamline routine inquiries, and frees up your IT staff to focus on complex issues.\n"
      },
      {
        "question": "How secure is my data?",
        "answer":
            "Your data is protected by industry-standard encryption and secure authentication protocols. The app uses your existing LDIMS credentials, and sensitive information is never stored locally.\n"
      },
      {
        "question": "How do I change the language of the app?",
        "answer":
            "You can change the language from the Language Settings in the app menu. The app supports both English and Tagalog to accommodate all PNP employees.\n"
      },
      {
        "question": "How do I reset or change my LDIMS password?",
        "answer":
            "If you forget your password, use the “Forgot Password” link on the login screen to request a password reset. You'll receive an email with instructions to set a new password.\n"
      },
      {
        "question": "Where can I download PDF templates?",
        "answer":
            "PDF templates are available from the bottom navigation bar. Tap on the 'Documents' icon to browse and download the templates you need.\n"
      },
      {
        "question": "How do I send a support ticket?",
        "answer":
            "If your question isn’t answered by the FAQs, tap the ‘Support’ icon in the bottom navbar to open the support ticket form and describe your issue in detail.\n"
      },
      {
        "question": "What happens if I remain inactive?",
        "answer":
            "For security reasons, the app may log you out after a period of inactivity. Please log in again using your LDIMS credentials if needed.\n"
      },
      {
        "question": "Contact information updates not reflecting?",
        "answer":
            "LDIMS may show outdated contact details if OPRMS data isn’t synchronized in real time. Coordinate with your unit’s OPRMS administrator for updates.\n"
      },
    ];

    // -----------------------------------------------------------------------
    // TAGALOG FAQs about the CoPartner App & LDIMS
    // -----------------------------------------------------------------------
    final faqsFilipino = [
      {
        "question": "Ano ang CoPartner App?",
        "answer":
            "Ang CoPartner App ay isang virtual assistant na dinisenyo para sa Philippine National Police (PNP) upang magbigay ng agarang suporta sa mga karaniwang katanungan, isyu sa account, at teknikal na problema na may kaugnayan sa LDIMS system.\n"
      },
      {
        "question": "Paano gamitin ang CoPartner App?",
        "answer":
            "Mag-navigate lamang sa mga menu ng app, piliin ang isang kategorya, at gagabayan ka ng chatbot sa bawat hakbang. Para sa mga isyung nangangailangan ng personal na atensyon, maaari kang magpadala ng support ticket direkta mula sa chat.\n"
      },
      {
        "question": "Ano ang mga benepisyo ng paggamit ng CoPartner?",
        "answer":
            "Nagbibigay ang CoPartner ng agarang tugon, nagpapabawas sa oras ng paghihintay, at nakatutulong sa pag-streamline ng mga routine inquiries, na nagpapalaya sa IT staff para sa mas kumplikadong mga isyu.\n"
      },
      {
        "question": "Gaano ka-secure ang aking data?",
        "answer":
            "Pinoprotektahan ang iyong data gamit ang industry-standard encryption at secure authentication protocols. Ginagamit ng app ang iyong LDIMS credentials at hindi iniimbak ang sensitibong impormasyon sa lokal.\n"
      },
      {
        "question": "Paano ko mababago ang wika ng app?",
        "answer":
            "Maaari mong baguhin ang wika sa Language Settings ng app. Sinusuportahan ng app ang parehong English at Tagalog.\n"
      },
      {
        "question": "Paano ko mare-reset o mababago ang aking LDIMS password?",
        "answer":
            "Kung nakalimutan mo ang password, gamitin ang “Forgot Password” na link sa login screen para humiling ng password reset. Makakatanggap ka ng email na may mga tagubilin.\n"
      },
      {
        "question": "Saan ako makakadownload ng PDF templates?",
        "answer":
            "Makikita ang mga PDF template sa bottom navigation bar. I-tap ang 'Documents' icon para mag-browse at i-download ang kinakailangang templates.\n"
      },
      {
        "question": "Paano magpadala ng support ticket?",
        "answer":
            "Kung ang FAQs ay hindi nakatugon sa iyong tanong, i-tap ang ‘Support’ icon sa bottom navbar para buksan ang support ticket form at ilahad ang iyong isyu.\n"
      },
      {
        "question": "Ano ang mangyayari kung ako ay hindi aktibo?",
        "answer":
            "Para sa seguridad, maaaring awtomatikong i-log out ka ng app matapos ang ilang minuto ng hindi paggamit. Mag-log in muli gamit ang iyong LDIMS credentials.\n"
      },
      {
        "question": "Hindi nagre-reflect ang pagbabago sa contact information?",
        "answer":
            "Maaaring hindi real-time naka-synchronize ang OPRMS data sa LDIMS. Makipag-ugnayan sa OPRMS administrator ng iyong yunit para sa update.\n"
      },
    ];

    // Choose the appropriate list based on language
    final faqs = isEnglish ? faqsEnglish : faqsFilipino;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: appBarColor,
        elevation: 1, // Slight shadow for separation
        iconTheme: IconThemeData(color: iconColor),
        title: Text(
          titleText,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ),
      body: ListView.builder(
        itemCount: faqs.length,
        itemBuilder: (context, index) {
          final item = faqs[index];
          return ExpansionTile(
            key: Key(index.toString()),
            title: Text(
              item["question"]!,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                color: textColor,
              ),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 8.0,
                ),
                child: Text(
                  item["answer"]!,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    color: textColor.withOpacity(0.7),
                  ),
                ),
              ),
            ],
            onExpansionChanged: (isExpanded) {
              setState(() {
                _expandedIndex = isExpanded ? index : null;
              });
            },
            initiallyExpanded: _expandedIndex == index,
          );
        },
      ),
    );
  }
}
