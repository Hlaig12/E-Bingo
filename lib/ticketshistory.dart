import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/supabase_service.dart';

class UserTicketHistoryPage extends StatefulWidget {
  const UserTicketHistoryPage({super.key});

  @override
  State<UserTicketHistoryPage> createState() => _UserTicketHistoryPageState();
}

class _UserTicketHistoryPageState extends State<UserTicketHistoryPage> {
  final SupabaseService _service = SupabaseService();
  List<Map<String, dynamic>> _tickets = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadTickets();
  }

  Future<void> _loadTickets() async {
    final user = _service.getCurrentUser();
    if (user == null) {
      setState(() {
        _errorMessage = 'User not logged in';
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final tickets = await _service.getUserTicketsWithDetails(user.id);
      setState(() {
        _tickets = tickets;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading tickets: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  String _getTicketStatus(Map<String, dynamic> ticket) {
    final matchStatus = ticket['matches']?['status'] ?? 'open';
    if (matchStatus == 'open' || matchStatus == 'live') {
      return 'ဆောင်ရွက်ဆဲ';
    }
    final winner = ticket['winners'];
    if (winner != null && winner.isNotEmpty) {
      final prizePaid = winner[0]['prize_paid'] ?? false;
      return prizePaid ? 'အနိုင်ရ (ဆုရရှိ)' : 'အနိုင်ရ (ဆောင်ရွက်ဆဲ)';
    } else {
      return 'ရှုံးသည်';
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'ဆောင်ရွက်ဆဲ':
        return Colors.orangeAccent;
      case 'အနိုင်ရ (ဆုရရှိ)':
        return const Color(0xFF00E676);
      case 'အနိုင်ရ (ဆောင်ရွက်ဆဲ)':
        return Colors.lightGreenAccent;
      case 'ရှုံးသည်':
        return Colors.redAccent;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A12),
      appBar: AppBar(
        title: const Text(
          'ကျွန်ုပ်၏ လက်မှတ်များ',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        backgroundColor: const Color(0xFF161625),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white70),
            onPressed: _loadTickets,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF00E676)),
            )
          : _errorMessage != null
          ? _buildErrorWidget()
          : _tickets.isEmpty
          ? _buildEmptyWidget()
          : _buildTicketList(),
    );
  }

  Widget _buildTicketList() {
    return RefreshIndicator(
      onRefresh: _loadTickets,
      color: const Color(0xFF00E676),
      backgroundColor: const Color(0xFF161625),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        itemCount: _tickets.length,
        itemBuilder: (context, index) {
          final ticket = _tickets[index];
          final matchNumber = ticket['matches']?['match_number'] ?? 'N/A';
          final numbers = List<int>.from(ticket['numbers'] ?? []);
          final createdAt = DateTime.parse(ticket['created_at']).toLocal();
          final status = _getTicketStatus(ticket);
          final statusColor = _getStatusColor(status);
          final winner = ticket['winners'];
          final prizeAmount = (winner != null && winner.isNotEmpty)
              ? winner[0]['prize_amount']
              : null;

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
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
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Container(width: 6, color: statusColor),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.confirmation_number_rounded,
                                      color: Color(0xFF00E676),
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'ပွဲစဉ် #$matchNumber',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                _buildStatusBadge(status, statusColor),
                              ],
                            ),
                            const Divider(color: Colors.white10, height: 24),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: numbers
                                  .map((n) => _buildNumberBall(n))
                                  .toList(),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.access_time_rounded,
                                      size: 13,
                                      color: Colors.white38,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      DateFormat(
                                        'yyyy-MM-dd HH:mm',
                                      ).format(createdAt),
                                      style: const TextStyle(
                                        color: Colors.white38,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                                if (prizeAmount != null && prizeAmount > 0)
                                  Text(
                                    '+$prizeAmount MMK',
                                    style: const TextStyle(
                                      color: Color(0xFF00E676),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildNumberBall(int number) {
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF0A0A12),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF00E676).withOpacity(0.4)),
      ),
      child: Text(
        number.toString(),
        style: const TextStyle(
          color: Color(0xFF00E676),
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 60, color: Colors.redAccent),
          const SizedBox(height: 16),
          Text(_errorMessage!, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: _loadTickets,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00E676),
              foregroundColor: Colors.black,
            ),
            child: const Text('ပြန်ကြိုးစားမည်', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyWidget() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.confirmation_number_outlined,
            size: 80,
            color: Colors.white12,
          ),
          SizedBox(height: 16),
          Text(
            'လက်မှတ်များ မရှိသေးပါ',
            style: TextStyle(color: Colors.white38, fontSize: 15),
          ),
        ],
      ),
    );
  }
}