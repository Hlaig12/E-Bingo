import 'dart:async';
import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import 'aboutpage.dart';
import 'contactpage.dart';
import 'notification_page.dart';
import 'live_draw_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final SupabaseService supabase = SupabaseService();

  int _selectedIndex = 0;
  bool isLoading = true;
  int balance = 0;
  String userName = "";
  bool _isBalanceVisible = true;
  int unreadCount = 0;

  // 🔴 Live Match States & Matches List
  bool _hasActiveLiveMatch = false;
  int? _activeMatchId;
  int? _activeMatchNumber;
  Timer? _liveCheckTimer;
  List<Map<String, dynamic>> _matches = [];

  @override
  void initState() {
    super.initState();
    loadHomeData();
    _subscribeToWallet();
    _subscribeToUnreadCount();
    
    _fetchMatchesAndLive();
    _liveCheckTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      _checkForLiveMatch();
    });
  }

  @override
  void dispose() {
    _liveCheckTimer?.cancel();
    super.dispose();
  }

  void _subscribeToWallet() {
    final user = supabase.getCurrentUser();
    if (user == null) return;

    supabase.client
        .from('wallets')
        .stream(primaryKey: ['id'])
        .eq('user_id', user.id)
        .listen((data) {
          if (data.isNotEmpty && mounted) {
            setState(() {
              balance = data.first['balance'] ?? 0;
            });
          }
        });
  }

  void _subscribeToUnreadCount() {
    final user = supabase.getCurrentUser();
    if (user == null) return;

    supabase.client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', user.id)
        .listen((data) {
          if (mounted) {
            setState(() {
              unreadCount = data.where((item) => item['is_read'] == false).length;
            });
          }
        });
  }

  Future<void> _fetchMatchesAndLive() async {
    try {
      final matchesData = await supabase.client
          .from('matches')
          .select('*')
          .order('id', ascending: false);

      if (mounted) {
        setState(() {
          _matches = List<Map<String, dynamic>>.from(matchesData);
        });
      }
      _checkForLiveMatch();
    } catch (e) {
      debugPrint('Error fetching matches: $e');
    }
  }

  Future<void> _checkForLiveMatch() async {
    try {
      final matches = await supabase.client
          .from('matches')
          .select('*')
          .eq('draw_started', true)
          .eq('draw_completed', false)
          .limit(1);

      if (mounted) {
        if (matches.isNotEmpty) {
          setState(() {
            _hasActiveLiveMatch = true;
            _activeMatchId = matches[0]['id'];
            _activeMatchNumber = matches[0]['match_number'];
          });
        } else {
          setState(() {
            _hasActiveLiveMatch = false;
            _activeMatchId = null;
            _activeMatchNumber = null;
          });
        }
      }
    } catch (e) {
      debugPrint('Error checking live match: $e');
    }
  }

  Future<void> loadHomeData() async {
    final user = supabase.getCurrentUser();
    if (user == null) return;

    setState(() => isLoading = true);

    try {
      final wallet = await supabase.getWallet(user.id);
      final profile = await supabase.getProfile(user.id);
      await _fetchMatchesAndLive();

      if (mounted) {
        setState(() {
          balance = wallet?['balance'] ?? 0;
          userName = profile?['name'] ?? "User";
        });
      }
    } catch (e) {
      debugPrint('Error: $e');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A12),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _homeScreen(),
          const AboutPage(),
          const ContactPage(),
        ],
      ),
      bottomNavigationBar: _bottomNavigation(),
    );
  }

  Widget _homeScreen() {
    return isLoading
        ? const Center(
            child: CircularProgressIndicator(color: Color(0xFF00E676)),
          )
        : RefreshIndicator(
            onRefresh: loadHomeData,
            color: const Color(0xFF00E676),
            backgroundColor: const Color(0xFF161625),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_hasActiveLiveMatch)
                    GestureDetector(
                      onTap: () {
                        if (_activeMatchId != null && _activeMatchNumber != null) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => LiveDrawPage(
                                matchId: _activeMatchId!,
                                matchNumber: _activeMatchNumber!,
                              ),
                            ),
                          );
                        }
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.red.shade900, Colors.deepOrange.shade800],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.red.withOpacity(0.4),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0.2, end: 1.0),
                              duration: const Duration(milliseconds: 600),
                              builder: (context, value, child) {
                                return Opacity(
                                  opacity: value,
                                  child: Container(
                                    width: 12,
                                    height: 12,
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '🔴 Match #${_activeMatchNumber ?? ""} - LIVE DRAW စတင်နေပါပြီ!',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            const Spacer(),
                            const Icon(Icons.arrow_forward_ios, color: Colors.white70, size: 14),
                          ],
                        ),
                      ),
                    ),

                  _buildHeaderAndWallet(),
                  const SizedBox(height: 25),
                  _buildProfessionalNavShortcuts(),
                  const SizedBox(height: 25),
                  _sectionTitle("ရရှိနိုင်သော ပွဲစဉ်များ (Matches)"),
                  const SizedBox(height: 12),
                  _buildMatchesList(),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          );
  }

  // ================= 1. HEADER & WALLET =================

  Widget _buildHeaderAndWallet() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 55, 20, 25),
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
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 🌟 Profile Avatar & Name (Clickable to Profile Page)
              GestureDetector(
                onTap: () async {
                  await Navigator.pushNamed(context, '/profile_page');
                  loadHomeData();
                },
                child: Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF00E676), width: 2),
                      ),
                      child: CircleAvatar(
                        radius: 24,
                        backgroundColor: const Color(0xFF1B2238),
                        child: Text(
                          userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                          style: const TextStyle(
                            color: Color(0xFF00E676),
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "WELCOME BACK",
                          style: TextStyle(
                            color: Colors.white38,
                            fontSize: 10,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          userName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Stack(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.notifications_active_outlined, color: Colors.white70),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const NotificationPage()),
                          );
                        },
                      ),
                      if (unreadCount > 0)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.redAccent,
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 18,
                              minHeight: 18,
                            ),
                            child: Text(
                              '$unreadCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.power_settings_new_rounded, color: Colors.redAccent),
                    onPressed: () async {
                      await supabase.signOut();
                      if (context.mounted) {
                        Navigator.pushReplacementNamed(context, '/login');
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                colors: [Color(0xFF1E2640), Color(0xFF121829)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(color: const Color(0xFF00E676).withOpacity(0.3)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00E676).withOpacity(0.08),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "TOTAL BALANCE",
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 11,
                        letterSpacing: 1,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        setState(() {
                          _isBalanceVisible = !_isBalanceVisible;
                        });
                      },
                      child: Icon(
                        _isBalanceVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        color: Colors.white54,
                        size: 18,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _isBalanceVisible ? "$balance MMK" : "••••••••",
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF00E676),
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _walletButton(
                        icon: Icons.add_circle_rounded,
                        label: "Deposit",
                        color: const Color(0xFF00E676),
                        onTap: () async {
                          await Navigator.pushNamed(context, '/deposit');
                          loadHomeData();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _walletButton(
                        icon: Icons.remove_circle_rounded,
                        label: "Withdraw",
                        color: Colors.orangeAccent,
                        onTap: () async {
                          await Navigator.pushNamed(context, '/withdraw');
                          loadHomeData();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _walletButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16, color: color),
      label: Text(
        label,
        style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.bold),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withOpacity(0.12),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 10),
      ),
    );
  }

  // ================= 2. PROFESSIONAL SHORTCUTS BAR =================

  Widget _buildProfessionalNavShortcuts() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _shortcutItem(Icons.confirmation_number_rounded, "My Tickets", const Color(0xFF651FFF), '/ticketshistory'),
          _shortcutItem(Icons.sports_soccer_rounded, "Matches", const Color(0xFF00E676), '/matchselection_page'),
          _shortcutItem(Icons.payments_rounded, "History", const Color(0xFF2979FF), '/history'),
          _shortcutItem(Icons.emoji_events_rounded, "Winners", const Color(0xFFFFAB40), '/winnerpage'),
        ],
      ),
    );
  }

  Widget _shortcutItem(IconData icon, String label, Color color, String route) {
    return InkWell(
      onTap: () async {
        await Navigator.pushNamed(context, route);
        loadHomeData();
      },
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withOpacity(0.3), width: 1),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  // ================= 3. MATCHES LIST BUILDER =================

  Widget _buildMatchesList() {
    if (_matches.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(30),
        child: Center(
          child: Text('ပွဲစဉ်များ မရှိသေးပါ', style: TextStyle(color: Colors.white38)),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _matches.length,
      itemBuilder: (context, index) {
        final match = _matches[index];
        final matchId = match['id'];
        final matchNumber = match['match_number'];
        final isStarted = match['draw_started'] ?? false;
        final isCompleted = match['draw_completed'] ?? false;

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF161625),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isStarted && !isCompleted 
                  ? Colors.redAccent.withOpacity(0.6) 
                  : Colors.white.withOpacity(0.05),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: isCompleted
                      ? Colors.green.withOpacity(0.2)
                      : isStarted
                          ? Colors.red.withOpacity(0.2)
                          : const Color(0xFF2575FC).withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isCompleted
                      ? Icons.check_circle_outline
                      : isStarted
                          ? Icons.bolt
                          : Icons.schedule,
                  color: isCompleted
                      ? Colors.greenAccent
                      : isStarted
                          ? Colors.redAccent
                          : const Color(0xFF2575FC),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Match #$matchNumber',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isCompleted
                          ? 'ပွဲပြီးဆုံးပါပြီ'
                          : isStarted
                              ? '🔴 Live လွှင့်နေပါသည်'
                              : 'စောင့်ဆိုင်းဆဲ',
                      style: TextStyle(
                        color: isCompleted
                            ? Colors.greenAccent
                            : isStarted
                                ? Colors.redAccent
                                : Colors.white54,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => LiveDrawPage(
                        matchId: matchId,
                        matchNumber: matchNumber,
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isStarted && !isCompleted
                      ? Colors.redAccent
                      : const Color(0xFF2575FC).withOpacity(0.2),
                  foregroundColor: isStarted && !isCompleted ? Colors.white : const Color(0xFF2575FC),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                child: Text(
                  isCompleted ? 'ရလဒ်ကြည့်ရန်' : 'ဝင်ကြည့်ရန်',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: Colors.white54,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  // ================= BOTTOM NAVIGATION =================

  Widget _bottomNavigation() {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF161625),
        border: Border(top: BorderSide(color: Colors.white10, width: 0.5)),
      ),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          if (index == 1) {
            Navigator.pushNamed(context, '/aboutpage');
          } else if (index == 2) {
            Navigator.pushNamed(context, '/contactpage');
          } else {
            setState(() {
              _selectedIndex = index;
            });
          }
        },
        backgroundColor: Colors.transparent,
        selectedItemColor: const Color(0xFF00E676),
        unselectedItemColor: Colors.white38,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: "Dashboard"),
          BottomNavigationBarItem(icon: Icon(Icons.info_outline_rounded), label: "About"),
          BottomNavigationBarItem(icon: Icon(Icons.support_agent_rounded), label: "Contact"),
        ],
      ),
    );
  }
}