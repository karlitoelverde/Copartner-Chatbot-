import 'package:flutter/material.dart';

class AboutUsScreen extends StatelessWidget {
  const AboutUsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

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
        'school': 'Technological Institute of the Philippines - QC',
      },
      {
        'image': 'assets/images/member2.jpg',
        'name': 'Del Castillo, Harvey',
        'school': 'Technological Institute of the Philippines - QC',
      },
      {
        'image': 'assets/images/member3.jpg',
        'name': 'Sanota, Mika',
        'school': 'Technological Institute of the Philippines - QC',
      },
      {
        'image': 'assets/images/member4.jpg',
        'name': 'Velarde, Karl',
        'school': 'Technological Institute of the Philippines - QC',
      },
      {
        'image': 'assets/images/member5.jpg',
        'name': 'Celmar, Mark',
        'school': 'Systems Technology Institute - Ortigas Cainta',
      },
      {
        'image': 'assets/images/member6.jpg',
        'name': 'Lobrio, Jeremy',
        'school': 'Systems Technology Institute - Ortigas Cainta',
      },
      {
        'image': 'assets/images/member7.jpg',
        'name': 'Saniel, Yuri',
        'school': 'Systems Technology Institute - Ortigas Cainta',
      },
    ];

    return Scaffold(
      backgroundColor: scaffoldColor,
      appBar: AppBar(
        title: const Text(
          'Tungkol sa Amin',
          style: TextStyle(fontFamily: 'Poppins', fontSize: 18),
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
                'Ang Aming Layunin',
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
                  'Ang CoPartner ay dinisenyo bilang isang PNP Assistance Chatbot, na layuning magbigay ng mabilis na tugon sa mga katanungan at isyu ng mga kawani at opisyal ng PNP. ' +
                      'Sa pamamagitan ng aming sistema, inaasahan naming mapagaan ang trabaho ng IT support at mapabuti ang proseso ng paghahanap ng solusyon sa mga pang-araw-araw na problema.',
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
                'Seguridad at Data Privacy',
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
                  'Pinahahalagahan namin ang seguridad ng iyong impormasyon. ' +
                      'Ang mga datos na ibinibigay ay pinoproseso alinsunod sa mga alituntunin ng PNP at mga batas ukol sa data privacy. ' +
                      'Gumagamit kami ng mga angkop na hakbang para mapanatiling ligtas ang iyong impormasyon, tulad ng secure authentication at encryption kung kinakailangan.',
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
                'Contact Information',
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
                  'Kung may katanungan o karagdagang pangangailangan, maaari kang makipag-ugnayan sa aming IT support o magpadala ng email sa:\n\n' +
                      '• it.support@pnp.gov.ph\n' +
                      '• support@copartner.ph\n\n' +
                      'Kami ay nakahandang tumulong sa abot ng aming makakaya.',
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
                'Dev Team',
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
                  'Maraming Salamat sa iyong tiwala!',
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
