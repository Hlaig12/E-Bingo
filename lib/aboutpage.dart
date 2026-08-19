import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _launchUrl(String url) async {
    final Uri uri = Uri.parse(url);
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw 'Could not launch $url';
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: const Color(0xFF161625)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A12), // Matching Home Page background
      appBar: AppBar(
        title: const Text(
          'ကျွန်ုပ်တို့အကြောင်း',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF161625),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              _buildSectionCard(
                icon: Icons.info_outline,
                title: 'System Overview',
                content:
                    'ကျွန်ုပ်တို့၏ EBINGO System သည် ခေတ်မီသော နည်းပညာများကို အသုံးပြုထားပြီး ပွင့်လင်းမြင်သာမှု၊ လုံခြုံမှုနှင့် အဆင်ပြေမှုတို့ကို အဓိကထားတည်ဆောက်ထားပါသည်။\n\nအသုံးပြုသူများသည် လွယ်ကူစွာ လက်မှတ်များဝယ်ယူနိုင်ခြင်း၊ ငွေသွင်းခြင်း၊ ငွေထုတ်ခြင်းနှင့် ပွဲစဉ်များကို တိုက်ရိုက်ကြည့်ရှုနိုင်ခြင်းတို့ ပြုလုပ်နိုင်ပါသည်။',
              ),
              const SizedBox(height: 16),
              _buildSectionCard(
                icon: Icons.stars,
                title: 'အဓိကအင်္ဂါရပ်များ',
                content: '',
                isFeatureCard: true,
              ),
              const SizedBox(height: 16),
              _buildSectionCard(
                icon: Icons.timeline,
                title: 'အလုပ်လုပ်ပုံ',
                content: '',
                isHowItWorksCard: true,
              ),
              const SizedBox(height: 16),
              _buildSectionCard(
                icon: Icons.computer,
                title: 'နည်းပညာများ',
                content: '',
                isTechCard: true,
              ),
              const SizedBox(height: 16),
              _buildSectionCard(
                icon: Icons.contact_mail,
                title: 'ဆက်သွယ်ရန်',
                content: '',
                isContactCard: true,
              ),
              const SizedBox(height: 30),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 180,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFF161625),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 15,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: 20,
            right: 20,
            child: Icon(
              Icons.sports_soccer,
              color: Colors.white.withOpacity(0.05),
              size: 100,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Text(
                  'EBINGO Hub',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E676).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF00E676).withOpacity(0.3)),
                  ),
                  child: const Text(
                    'Version 1.0.0',
                    style: TextStyle(
                      color: Color(0xFF00E676),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    required String content,
    bool isFeatureCard = false,
    bool isHowItWorksCard = false,
    bool isTechCard = false,
    bool isContactCard = false,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF161625),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: const Color(0xFF00E676), size: 24),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (content.isNotEmpty)
              Text(
                content,
                style: const TextStyle(
                  color: Colors.white70,
                  height: 1.6,
                  fontSize: 13,
                ),
              ),
            if (isFeatureCard) _buildFeaturesList(),
            if (isHowItWorksCard) _buildHowItWorksList(),
            if (isTechCard) _buildTechStackList(),
            if (isContactCard) _buildContactInfo(),
          ],
        ),
      ),
    );
  }

  Widget _buildFeaturesList() {
    final features = [
      {
        'icon': Icons.sports_soccer,
        'title': 'Live Match',
        'color': const Color(0xFF2575FC),
      },
      {
        'icon': Icons.account_balance_wallet,
        'title': 'Wallet',
        'color': const Color(0xFF00E676),
      },
      {'icon': Icons.emoji_events, 'title': 'Prizes', 'color': Colors.amberAccent},
      {'icon': Icons.security, 'title': 'Security', 'color': Colors.tealAccent},
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 2.5,
      physics: const NeverScrollableScrollPhysics(),
      children: features
          .map(
            (f) => Container(
              decoration: BoxDecoration(
                color: const Color(0xFF0A0A12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withOpacity(0.04)),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 12),
                  Icon(f['icon'] as IconData, color: f['color'] as Color, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    f['title'] as String,
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildHowItWorksList() {
    final steps = [
      'အကောင့်ဖွင့်ပါ',
      'ပွဲစဉ်ရွေးပါ',
      'လက်မှတ်ဝယ်ပါ',
      'Live ကြည့်ပါ',
    ];
    return Column(
      children: steps
          .asMap()
          .entries
          .map(
            (e) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: const Color(0xFF00E676).withOpacity(0.15),
                radius: 14,
                child: Text(
                  "${e.key + 1}",
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF00E676),
                  ),
                ),
              ),
              title: Text(
                e.value,
                style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildTechStackList() {
    final techs = ['Flutter', 'Supabase', 'Dart', 'PostgreSQL'];
    return Wrap(
      spacing: 8,
      children: techs
          .map(
            (t) => Chip(
              label: Text(t),
              backgroundColor: const Color(0xFF0A0A12),
              labelStyle: const TextStyle(color: Colors.white70, fontSize: 12),
              side: BorderSide(color: Colors.white.withOpacity(0.05)),
            ),
          )
          .toList(),
    );
  }

  Widget _buildContactInfo() {
    return Column(
      children: [
        _contactBtn(
          Icons.facebook,
          'Facebook',
          Colors.blueAccent,
          'https://facebook.com/hlaing.min.htet.79966',
        ),
        const SizedBox(height: 10),
        _contactBtn(
          Icons.send,
          'Telegram',
          Colors.lightBlueAccent,
          'https://t.me/hlaingminhtet12',
        ),
      ],
    );
  }

  Widget _contactBtn(IconData icon, String label, Color color, String url) {
    return ListTile(
      tileColor: const Color(0xFF0A0A12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: Icon(icon, color: color, size: 20),
      title: Text(label, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
      trailing: const Icon(Icons.chevron_right, color: Colors.white38, size: 18),
      onTap: () => _launchUrl(url),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.all(24),
      width: double.infinity,
      color: const Color(0xFF161625),
      child: const Column(
        children: [
          Text(
            '© 2026 EBINGO System. All rights reserved.',
            style: TextStyle(color: Colors.white38, fontSize: 11),
          ),
          SizedBox(height: 6),
          Text(
            'Made with ❤️ in Myanmar',
            style: TextStyle(color: Colors.white24, fontSize: 10),
          ),
        ],
      ),
    );
  }
}
