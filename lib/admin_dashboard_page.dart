import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/supabase_service.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  final SupabaseService _service = SupabaseService();

  bool _isLoading = true;
  String? _errorMessage;

  int _totalUsers = 0;
  int _systemBalance = 0;
  int _pendingDeposits = 0;
  int _pendingWithdraws = 0;
  int _totalTickets = 0;
  int _totalRevenue = 0;
  int _totalPrizes = 0;
  int _totalProfit = 0;

  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
    _startAutoRefresh();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _startAutoRefresh() {
    _refreshTimer = Timer.periodic(const Duration(minutes: 3), (timer) {
      _loadDashboardData();
    });
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _service.client.from('profiles').select('id'),
        _service.client.from('wallets').select('balance'),
        _service.client.from('deposit_requests').select('id').eq('status', 'pending'),
        _service.client.from('withdraw_requests').select('id').eq('status', 'pending'),
        _service.client.from('tickets').select('price'),
        _service.client.from('winners').select('prize_amount'),
      ]);

      if (mounted) {
        setState(() {
          _totalUsers = (results[0] as List).length;
          
          final wallets = results[1] as List;
          _systemBalance = wallets.fold(0, (sum, item) => sum + (item['balance'] as int? ?? 0));

          _pendingDeposits = (results[2] as List).length;
          _pendingWithdraws = (results[3] as List).length;

          final tickets = results[4] as List;
          _totalTickets = tickets.length;
          _totalRevenue = tickets.fold(0, (sum, item) => sum + (item['price'] as int? ?? 0));

          final winners = results[5] as List;
          _totalPrizes = winners.fold(0, (sum, item) => sum + (item['prize_amount'] as int? ?? 0));

          _totalProfit = _totalRevenue - _totalPrizes;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Error loading dashboard: $e';
          _isLoading = false;
        });
      }
    }
  }

  String _formatCurrency(int amount) {
    return '${NumberFormat('#,###').format(amount)} MMK';
  }

  Future<bool> _onWillPop() async => false;

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0A12),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: const Color(0xFF161625),
          elevation: 0,
          title: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: Color(0xFF00E676),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                "Admin Command Center",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E676)))
            : RefreshIndicator(
                onRefresh: _loadDashboardData,
                color: const Color(0xFF00E676),
                backgroundColor: const Color(0xFF161625),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 🔔 Pending Action Banner (Soft Rounded Capsule Design)
                      if (_pendingDeposits > 0 || _pendingWithdraws > 0) ...[
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.orangeAccent.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: Colors.orangeAccent.withOpacity(0.3)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.orangeAccent.withOpacity(0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.bolt_rounded, color: Colors.orangeAccent, size: 22),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Action Required',
                                      style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.w900, fontSize: 13),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Pending Deposits: $_pendingDeposits | Withdraws: $_pendingWithdraws',
                                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],

                      if (_errorMessage != null) ...[
                        Center(child: Text(_errorMessage!, style: const TextStyle(color: Colors.redAccent))),
                        const SizedBox(height: 20),
                      ],

                      // 🌟 Hero Financial Overview Card (Curved Smooth Container)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFF161625),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: const Color(0xFF00E676).withOpacity(0.3)),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black45,
                              blurRadius: 15,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'NET SYSTEM PROFIT',
                              style: TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _formatCurrency(_totalProfit),
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                color: _totalProfit >= 0 ? const Color(0xFF00E676) : Colors.redAccent,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Divider(color: Colors.white10, height: 1),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _miniStatItem('Total Revenue', _formatCurrency(_totalRevenue), Colors.white),
                                Container(width: 1, height: 30, color: Colors.white10),
                                _miniStatItem('Total Prizes', _formatCurrency(_totalPrizes), Colors.orangeAccent),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 25),
                      const Text(
                        'Platform Metrics',
                        style: TextStyle(color: Colors.white54, fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 14),

                      // 🧊 Modern 2-Column Curved Cards
                      Row(
                        children: [
                          Expanded(
                            child: _analyticsCard(
                              title: 'Total Users',
                              value: '$_totalUsers',
                              icon: Icons.people_alt_rounded,
                              color: const Color(0xFF2575FC),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _analyticsCard(
                              title: 'System Balance',
                              value: _formatCurrency(_systemBalance),
                              icon: Icons.account_balance_wallet_rounded,
                              color: const Color(0xFF00E676),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _analyticsCard(
                              title: 'Tickets Sold',
                              value: '$_totalTickets',
                              icon: Icons.confirmation_number_rounded,
                              color: Colors.purpleAccent,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _analyticsCard(
                              title: 'Active Status',
                              value: 'Online',
                              icon: Icons.online_prediction_rounded,
                              color: Colors.amberAccent,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _miniStatItem(String label, String val, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        const SizedBox(height: 2),
        Text(val, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }

  Widget _analyticsCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF161625),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(fontSize: 12, color: Colors.white54, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}