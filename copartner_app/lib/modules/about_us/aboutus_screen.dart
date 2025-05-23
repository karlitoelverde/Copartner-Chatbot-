import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:copartner/services/language_provider.dart';

class AboutUsScreen extends StatelessWidget {
  const AboutUsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final isEnglish = context.watch<LanguageProvider>().isEnglish;

    // Colors for dark/light mode
    final Color scaffoldColor = isDarkMode ? Colors.grey[900]! : Colors.white;
    final Color appBarColor = isDarkMode ? Colors.grey[850]! : Colors.white;
    final Color containerColor =
        isDarkMode ? Colors.grey[800]! : const Color(0xFFF6F6F6);
    final Color textColor = isDarkMode ? Colors.white : Colors.black87;
    final Color headingColor = isDarkMode ? Colors.white : Colors.black;

    // Supervisor data
    const supervisor = {
      'image': 'assets/images/supervisor.jpg',
      'name': 'Ilacad, Dionell',
      'title': 'PLT, Supervisor',
    };

    // Dev team data
    final devTeam = [
      {
        'image': 'assets/images/member1.jpg',
        'name': 'Baquiran, Julius',
        'school': 'TIP - QC',
      },
      {
        'image': 'assets/images/member2.jpg',
        'name': 'Del Castillo, Harvey',
        'school': 'TIP - QC',
      },
      {
        'image': 'assets/images/member3.jpg',
        'name': 'Sanota, Mika',
        'school': 'TIP - QC',
      },
      {
        'image': 'assets/images/member4.jpg',
        'name': 'Velarde, Karl',
        'school': 'TIP - QC',
      },
      {
        'image': 'assets/images/member5.jpg',
        'name': 'Celmar, Mark',
        'school': 'STI - ORCA',
      },
      {
        'image': 'assets/images/member6.jpg',
        'name': 'Lobrio, Jeremy',
        'school': 'STI - ORCA',
      },
      {
        'image': 'assets/images/member7.jpg',
        'name': 'Saniel, Yuri',
        'school': 'STI - ORCA',
      },
    ];

    return Scaffold(
      backgroundColor: scaffoldColor,
      appBar: AppBar(
        title: Text(
          isEnglish ? 'About Us' : 'Tungkol sa Amin',
          style: const TextStyle(fontFamily: 'Poppins', fontSize: 18),
        ),
        elevation: 0,
        backgroundColor: appBarColor,
        iconTheme: IconThemeData(
          color: isDarkMode ? Colors.white : Colors.black87,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // -- HEADING --
              Text(
                isEnglish ? 'Our Purpose' : 'Ang Aming Layunin',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Poppins',
                  color: headingColor,
                ),
              ),
              const SizedBox(height: 10),

              // -- DESCRIPTION / MISSION --
              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: containerColor,
                  borderRadius: BorderRadius.circular(8.0),
                ),
                child: Text(
                  isEnglish
                      ? 'CoPartner is designed as a PNP Assistance Chatbot, aiming to provide quick responses to the questions and issues of PNP personnel and officers. Through our system, we hope to ease the work of IT support and improve the process of finding solutions to everyday problems.'
                      : 'Ang CoPartner ay dinisenyo bilang isang PNP Assistance Chatbot, na layuning magbigay ng mabilis na tugon sa mga katanhuan at isyu ng mga kawani at opisyal ng PNP. Sa pamamagitan ng aming sistema, inaasahan naming mapagaan ang trabaho ng IT support at mapabuti ang proseso ng paghahanap ng solusyon sa mga pang-araw-araw na problema.',
                  style: TextStyle(
                    fontSize: 15,
                    fontFamily: 'Poppins',
                    color: textColor,
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // -- SECURITY / DATA PRIVACY SECTION --
              Text(
                isEnglish
                    ? 'Security and Data Privacy'
                    : 'Seguridad at Data Privacy',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Poppins',
                  color: headingColor,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: containerColor,
                  borderRadius: BorderRadius.circular(8.0),
                ),
                child: Text(
                  isEnglish
                      ? 'We value the security of your information. The data provided is processed in accordance with PNP guidelines and data privacy laws. We employ appropriate measures to keep your information safe, such as secure authentication and encryption where necessary.'
                      : 'Pinahahalagahan namin ang seguridad ng iyong impormasyon. Ang mga datos na ibinibigay ay pinoproseso alinsunod sa mga alituntunin ng PNP at mga batas ukol sa data privacy. Gumagamit kami ng mga angkop na hakbang para mapanatiling ligtas ang iyong impormasyon, tulad ng secure authentication at encryption kung kinakailangan.',
                  style: TextStyle(
                    fontSize: 15,
                    fontFamily: 'Poppins',
                    color: textColor,
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // -- CONTACT SECTION --
              Text(
                isEnglish
                    ? 'Contact Information'
                    : 'Impormasyon sa Pakikipag-ugnayan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Poppins',
                  color: headingColor,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: containerColor,
                  borderRadius: BorderRadius.circular(8.0),
                ),
                child: Text(
                  isEnglish
                      ? 'If you have questions or additional needs, you can contact our IT support or send an email via:\n\n• Viber\n• Chat with the CoPartner Admin\n\nWe are ready to help in any way we can.'
                      : 'Kung may katanungan o karagdagang pangangailangan, maaari kang makipag-ugnayan sa aming IT support o magpadala ng email sa:\n\n• Viber\n• Chat sa Admin ng Copartner\n\nKami ay nakahandang tumulong sa abot ng aming makakaya.',
                  style: TextStyle(
                    fontSize: 15,
                    fontFamily: 'Poppins',
                    color: textColor,
                  ),
                ),
              ),
              const SizedBox(height: 40),

              // -- SUPERVISOR SECTION --
              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 64,
                      backgroundImage: AssetImage(supervisor['image']!),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      supervisor['name']!,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      supervisor['title']!,
                      style: TextStyle(
                        fontSize: 16,
                        color: textColor.withOpacity(0.7),
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              // -- DEV TEAM SECTION --
              Text(
                isEnglish ? 'Dev Team' : 'Grupo ng Developers',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Poppins',
                  color: headingColor,
                ),
              ),
              const SizedBox(height: 16),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: devTeam.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 24,
                  crossAxisSpacing: 24,
                  childAspectRatio: 0.75,
                ),
                itemBuilder: (context, i) {
                  final member = devTeam[i];
                  return Column(
                    children: [
                      CircleAvatar(
                        radius: 48,
                        backgroundImage: AssetImage(member['image']!),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        member['name']!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Poppins',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        member['school']!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: textColor.withOpacity(0.7),
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 40),

              // -- FOOTER / THANK YOU --
              Center(
                child: Text(
                  isEnglish
                      ? 'Thank you for your trust!'
                      : 'Maraming Salamat sa iyong tiwala!',
                  style: TextStyle(
                    fontSize: 13,
                    fontFamily: 'Poppins',
                    color: isDarkMode
                        ? Colors.grey.shade300
                        : Colors.grey.shade700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
