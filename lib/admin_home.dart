import 'dart:async';
import 'package:flutter/material.dart';
import 'admin_winner_page.dart';
import '../services/supabase_service.dart';
import 'admin_dashboard_page.dart';
import 'admin_match_list_page.dart';
import 'admin_deposit_page.dart';
import 'admin_match_page.dart';
import 'admin_widthdraw_page.dart';
import 'admin_user_management.dart';
import 'admin_profit_loss_page.dart';
import 'notification_page.dart';

class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  final SupabaseService _service = SupabaseService();

  int _currentIndex = 0;
  String _adminName = "Admin";
  
  int pendingDepositsCount = 0;
  int pendingWithdrawsCount = 0;
  int _unreadNotifications = 0;

  final List<Widget> _pages = const [
    AdminDashboardPage(),
    AdminMatchListPage(),
    AdminWinnerPage(),
    AdminDepositPage(),
    AdminWithdrawPage(),
    AdminUserManagementPage(),
    AdminProfitPage(),
  ];

  @override
  void initState() {
    super.initState();
    _loadAdminInfo();
    _subscribeToPendingRequests();
    _subscribeToAdminNotifications();
  }

  Future<void> _loadAdminInfo() async {
    final user = _service.getCurrentUser();
    if (user != null) {
      final profile = await _service.getProfile(user.id);
      if (mounted) {
        setState(() {
          _adminName = profile?['name'] ?? 'Admin';
        });
      }
    }
  }

  void _subscribeToPendingRequests() {
    _service.client
        .from('deposit_requests')
        .stream(primaryKey: ['id'])
        .eq('status', 'pending')
        .listen((data) {
          if (mounted) {
            setState(() {
              pendingDepositsCount = data.length;
            });
          }
        });

    _service.client
        .from('withdraw_requests')
        .stream(primaryKey: ['id'])
        .eq('status', 'pending')
        .listen((data) {
          if (mounted) {
            setState(() {
              pendingWithdrawsCount = data.length;
            });
          }
        });
  }

  void _subscribeToAdminNotifications() {
    final user = _service.getCurrentUser();
    if (user == null) return;

    _service.client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', user.id)
        .listen((data) {
          if (mounted) {
            setState(() {
              _unreadNotifications = data.where((item) => item['is_read'] == false).length;
            });
          }
        });
  }

  void _onItemTapped(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A12),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: const Color(0xFF161625),
        elevation: 0,
        title: Text(
          "Welcome, $_adminName",
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: false,
        actions: [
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
              if (_unreadNotifications > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.redAccent,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                    child: Text(
                      '$_unreadNotifications',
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
            icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
            onPressed: () async {
              await _service.signOut();
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, '/admin_login');
              }
            },
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: IndexedStack(index: _currentIndex, children: _pages),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AdminCreateMatchPage()),
          );
        },
        backgroundColor: const Color(0xFF00E676),
        foregroundColor: Colors.black,
        elevation: 4,
        icon: const Icon(Icons.add),
        label: const Text("Create Match", style: TextStyle(fontWeight: FontWeight.bold)),
      ),

      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF161625),
          border: Border(top: BorderSide(color: Colors.white10, width: 0.5)),
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          currentIndex: _currentIndex,
          onTap: _onItemTapped,
          backgroundColor: Colors.transparent,
          selectedItemColor: const Color(0xFF00E676),
          unselectedItemColor: Colors.white38,
          elevation: 0,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard_rounded),
              label: 'Dashboard',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.sports_soccer_outlined),
              activeIcon: Icon(Icons.sports_soccer_rounded),
              label: 'Matches',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.emoji_events_outlined),
              activeIcon: Icon(Icons.emoji_events_rounded),
              label: 'Winners',
            ),
            BottomNavigationBarItem(
              icon: Badge(
                isLabelVisible: pendingDepositsCount > 0,
                label: Text('$pendingDepositsCount'),
                child: const Icon(Icons.account_balance_wallet_outlined),
              ),
              activeIcon: Badge(
                isLabelVisible: pendingDepositsCount > 0,
                label: Text('$pendingDepositsCount'),
                child: const Icon(Icons.account_balance_wallet_rounded),
              ),
              label: 'Deposits',
            ),
            BottomNavigationBarItem(
              icon: Badge(
                isLabelVisible: pendingWithdrawsCount > 0,
                label: Text('$pendingWithdrawsCount'),
                child: const Icon(Icons.money_off_outlined),
              ),
              activeIcon: Badge(
                isLabelVisible: pendingWithdrawsCount > 0,
                label: Text('$pendingWithdrawsCount'),
                child: const Icon(Icons.money_off_rounded),
              ),
              label: 'Withdraw',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.people_outline_rounded),
              activeIcon: Icon(Icons.people_rounded),
              label: 'Users',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.trending_up_outlined),
              activeIcon: Icon(Icons.trending_up_rounded),
              label: 'Profit',
            ),
          ],
        ),
      ),
    );
  }
}
