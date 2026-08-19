import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/supabase_service.dart';

class WinnerListPage extends StatefulWidget {
  const WinnerListPage({super.key});

  @override
  State<WinnerListPage> createState() => _WinnerListPageState();
}

class _WinnerListPageState extends State<WinnerListPage>
    with SingleTickerProviderStateMixin {
  final SupabaseService _service = SupabaseService();

  bool _isLoading = true;
  String? _errorMessage;
  late TabController _tabController;

  List<Map<String, dynamic>> _allWinners = [];
  List<Map<String, dynamic>> _leaderboard = [];
  int _totalWinners = 0;
  int _totalPrizes = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadWinnerData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadWinnerData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await Future.wait([
        _loadAllWinners(),
        _loadLeaderboard(),
        _loadStatistics(),
      ]);
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading winner data: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadAllWinners() async {
    try {
      final response = await _service.client
          .from('winners')
          .select(
            '*, profiles:user_id (name, phone), matches:match_id (match_number)',
          )
          .order('created_at', ascending: false);
      _allWinners = List<Map<String, dynamic>>.from(response);
    } catch (e) {
      _allWinners = [];
    }
  }

  Future<void> _loadLeaderboard() async {
    try {
      final response = await _service.client
          .from('winners')
          .select('user_id, prize_amount, profiles!inner (name, phone)');
      Map<String, Map<String, dynamic>> userStats = {};
      for (var winner in response) {
        final userId = winner['user_id'] as String;
        final profile = winner['profiles'] ?? {};
        if (!userStats.containsKey(userId)) {
          userStats[userId] = {
            'user_id': userId,
            'name': profile['name'] ?? 'Unknown',
            'phone': profile['phone'] ?? 'N/A',
            'wins': 0,
            'total_prize': 0,
          };
        }
        userStats[userId]!['wins'] = (userStats[userId]!['wins'] as int) + 1;
        userStats[userId]!['total_prize'] =
            (userStats[userId]!['total_prize'] as int) +
            (winner['prize_amount'] as int? ?? 0);
      }
      List<Map<String, dynamic>> leaderboard = userStats.values.toList();
      leaderboard.sort(
        (a, b) => (b['wins'] as int).compareTo(a['wins'] as int),
      );
      setState(() {
        _leaderboard = leaderboard.take(10).toList();
      });
    } catch (e) {
      _leaderboard = [];
    }
  }

  Future<void> _loadStatistics() async {
    try {
      final response = await _service.client
          .from('winners')
          .select('prize_amount');
      _totalWinners = response.length;
      int prizeSum = 0;
      for (var item in response) {
        prizeSum += (item['prize_amount'] as int? ?? 0);
      }
      _totalPrizes = prizeSum;
    } catch (e) {
      _totalWinners = 0;
      _totalPrizes = 0;
    }
  }

  String _formatCurrency(int amount) {
    return '${NumberFormat('#,###').format(amount)} MMK';
  }

  String _formatDate(String dateString) {
    try {
      return DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(dateString));
    } catch (e) {
      return 'N/A';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A12),
      appBar: AppBar(
        backgroundColor: const Color(0xFF161625),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Winners Gallery',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF00E676),
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold),
          labelColor: const Color(0xFF00E676),
          unselectedLabelColor: Colors.white54,
          tabs: const [
            Tab(text: 'Leaderboard'),
            Tab(text: 'History'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white70),
            onPressed: _loadWinnerData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF00E676)),
            )
          : TabBarView(
              controller: _tabController,
              children: [_buildLeaderboardTab(), _buildWinnerListTab()],
            ),
    );
  }

  Widget _buildLeaderboardTab() {
    return RefreshIndicator(
      onRefresh: _loadWinnerData,
      color: const Color(0xFF00E676),
      backgroundColor: const Color(0xFF161625),
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 20),
        children: [
          _buildStatsHeader(),
          const SizedBox(height: 25),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              "Top 10 Champions",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white54,
              ),
            ),
          ),
          const SizedBox(height: 12),
          _leaderboard.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40.0),
                    child: Text('No winners record found', style: TextStyle(color: Colors.white38)),
                  ),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: _leaderboard.length,
                  itemBuilder: (context, index) =>
                      _buildLeaderboardItem(_leaderboard[index], index),
                ),
        ],
      ),
    );
  }

  Widget _buildStatsHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF161625),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _statColumn(
              "Total Winners",
              "$_totalWinners",
              Icons.emoji_events,
              const Color(0xFFFFAB40),
            ),
            Container(width: 1, height: 40, color: Colors.white10),
            _statColumn(
              "Total Prizes",
              _formatCurrency(_totalPrizes),
              Icons.payments,
              const Color(0xFF00E676),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statColumn(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 16,
            color: color,
          ),
        ),
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
      ],
    );
  }

  Widget _buildLeaderboardItem(Map<String, dynamic> user, int index) {
    final rank = index + 1;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF161625),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: rank <= 3
                ? const Color(0xFFFFAB40).withOpacity(0.2)
                : Colors.white10,
            child: Text(
              "$rank",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: rank <= 3 ? const Color(0xFFFFAB40) : Colors.white54,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user['name'],
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user['phone'],
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                "${user['wins']} Wins",
                style: const TextStyle(
                  color: Color(0xFF00E676),
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _formatCurrency(user['total_prize']),
                style: const TextStyle(fontSize: 12, color: Color(0xFFFFAB40), fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWinnerListTab() {
    return _allWinners.isEmpty
        ? const Center(child: Text('No history available', style: TextStyle(color: Colors.white38)))
        : ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: _allWinners.length,
            itemBuilder: (context, index) {
              final winner = _allWinners[index];
              final profile = winner['profiles'] ?? {};
              final match = winner['matches'] ?? {};

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF161625),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white.withOpacity(0.05)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: const Color(0xFFFFAB40).withOpacity(0.15),
                          child: const Icon(
                            Icons.person,
                            color: Color(0xFFFFAB40),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile['name'] ?? 'Unknown',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _formatDate(winner['created_at']),
                                style: const TextStyle(
                                  color: Colors.white38,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          "+${_formatCurrency(winner['prize_amount'] ?? 0)}",
                          style: const TextStyle(
                            color: Color(0xFF00E676),
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white10, height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.sports_soccer,
                              size: 16,
                              color: Color(0xFFFFAB40),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "Match #${match['match_number'] ?? '?'}",
                              style: const TextStyle(fontSize: 13, color: Colors.white70),
                            ),
                          ],
                        ),
                        const Text(
                          "Winner 🏆",
                          style: TextStyle(
                            color: Color(0xFFFFAB40),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
  }
}