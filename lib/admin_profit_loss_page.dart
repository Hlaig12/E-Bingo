import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/supabase_service.dart';

class AdminProfitPage extends StatefulWidget {
  const AdminProfitPage({super.key});

  @override
  State<AdminProfitPage> createState() => _AdminProfitPageState();
}

class _AdminProfitPageState extends State<AdminProfitPage> {
  final SupabaseService _service = SupabaseService();

  bool _isLoading = true;
  String? _errorMessage;
  DateTime _selectedDate = DateTime.now();

  int _dailyTotalMatches = 0;
  int _dailyTotalRevenue = 0;
  int _dailyTotalPrizes = 0;
  int _dailyTotalProfit = 0;

  List<Map<String, dynamic>> _dailyMatches = [];

  @override
  void initState() {
    super.initState();
    _loadDailyData();
  }

  Future<void> _loadDailyData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final dayStart = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );
    final dayEnd = dayStart.add(const Duration(days: 1));

    try {
      final matches = await _service.client
          .from('matches')
          .select()
          .eq('status', 'closed')
          .gte('completed_at', dayStart.toIso8601String())
          .lt('completed_at', dayEnd.toIso8601String())
          .order('completed_at', ascending: false);

      List<Map<String, dynamic>> matchProfits = [];
      int totalRevenue = 0;
      int totalPrizes = 0;

      for (var match in matches) {
        final matchId = match['id'];
        final ticketsSold = match['tickets_sold'] as int? ?? 0;
        final ticketPrice = match['ticket_price'] as int? ?? 1000;
        final revenue = ticketsSold * ticketPrice;

        int prizeAmount = 0;
        final winner = await _service.client
            .from('winners')
            .select('prize_amount')
            .eq('match_id', matchId)
            .maybeSingle();

        if (winner != null) {
          prizeAmount = winner['prize_amount'] as int? ?? 0;
        }

        final profit = revenue - prizeAmount;
        final isProfit = profit >= 0;

        totalRevenue += revenue;
        totalPrizes += prizeAmount;

        matchProfits.add({
          'match_number': match['match_number'],
          'completed_at': match['completed_at'],
          'tickets_sold': ticketsSold,
          'ticket_price': ticketPrice,
          'revenue': revenue,
          'prize': prizeAmount,
          'profit': profit,
          'isProfit': isProfit,
        });
      }

      setState(() {
        _dailyMatches = matchProfits;
        _dailyTotalMatches = matches.length;
        _dailyTotalRevenue = totalRevenue;
        _dailyTotalPrizes = totalPrizes;
        _dailyTotalProfit = totalRevenue - totalPrizes;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading data: $e';
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF00E676),
              onPrimary: Colors.black,
              surface: Color(0xFF161625),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
      _loadDailyData();
    }
  }

  String _formatCurrency(int amount) {
    final formatter = NumberFormat('#,###');
    return '${formatter.format(amount)} MMK';
  }

  Widget _buildStatItem(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildMatchCard(Map<String, dynamic> match) {
    final profit = match['profit'] as int;
    final isProfit = match['isProfit'] as bool;
    final revenue = match['revenue'] as int;
    final prize = match['prize'] as int;
    final ticketPrice = match['ticket_price'] as int;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF161625),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Match #${match['match_number']}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                Text(
                  isProfit
                      ? '+${_formatCurrency(profit)}'
                      : '-${_formatCurrency(profit.abs())}',
                  style: TextStyle(
                    color: isProfit ? const Color(0xFF00E676) : Colors.redAccent,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const Divider(color: Colors.white10, height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  Icons.confirmation_number_rounded,
                  'Tickets',
                  '${match['tickets_sold']}',
                  const Color(0xFF2575FC),
                ),
                _buildStatItem(
                  Icons.attach_money_rounded,
                  'Price',
                  _formatCurrency(ticketPrice),
                  Colors.amberAccent,
                ),
                _buildStatItem(
                  Icons.trending_up_rounded,
                  'Revenue',
                  _formatCurrency(revenue),
                  const Color(0xFF00E676),
                ),
                _buildStatItem(
                  Icons.emoji_events_rounded,
                  'Prize',
                  prize > 0 ? _formatCurrency(prize) : '-',
                  Colors.orangeAccent,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF161625),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF00E676).withOpacity(0.3)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Total Matches: $_dailyTotalMatches',
                style: const TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Revenue: ${_formatCurrency(_dailyTotalRevenue)}',
                style: const TextStyle(
                  color: Color(0xFF00E676),
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Prizes: ${_formatCurrency(_dailyTotalPrizes)}',
                style: const TextStyle(
                  color: Colors.orangeAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'Net Profit',
                style: TextStyle(color: Colors.white54, fontSize: 11),
              ),
              const SizedBox(height: 2),
              Text(
                _dailyTotalProfit >= 0
                    ? '+${_formatCurrency(_dailyTotalProfit)}'
                    : '-${_formatCurrency(_dailyTotalProfit.abs())}',
                style: TextStyle(
                  color: _dailyTotalProfit >= 0 ? const Color(0xFF00E676) : Colors.redAccent,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A12),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E676)))
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!, style: const TextStyle(color: Colors.redAccent)))
              : Column(
                  children: [
                    /// 📅 FIXED DATE CARD
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: InkWell(
                        onTap: () => _selectDate(context),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF161625),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white.withOpacity(0.05)),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_rounded,
                                color: Color(0xFF00E676),
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                DateFormat('dd MMMM yyyy').format(_selectedDate),
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              const Spacer(),
                              const Icon(Icons.arrow_drop_down, color: Colors.white54),
                            ],
                          ),
                        ),
                      ),
                    ),

                    /// 📊 FIXED SUMMARY CARD
                    if (_dailyMatches.isNotEmpty) _buildSummaryCard(),

                    /// 📜 SCROLLABLE MATCH LIST
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _loadDailyData,
                        color: const Color(0xFF00E676),
                        backgroundColor: const Color(0xFF161625),
                        child: _dailyMatches.isEmpty
                            ? const Center(
                                child: Text(
                                  'No matches on this day',
                                  style: TextStyle(color: Colors.white38, fontSize: 14),
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.only(bottom: 20),
                                itemCount: _dailyMatches.length,
                                itemBuilder: (context, index) {
                                  return _buildMatchCard(_dailyMatches[index]);
                                },
                              ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
