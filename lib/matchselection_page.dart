import 'dart:async';
import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import 'buy_ticket.dart';
import 'live_draw_page.dart';

class MatchSelectionPage extends StatefulWidget {
  const MatchSelectionPage({super.key});

  @override
  State<MatchSelectionPage> createState() => _MatchSelectionPageState();
}

class _MatchSelectionPageState extends State<MatchSelectionPage> {
  final SupabaseService _service = SupabaseService();
  late Future<List<Map<String, dynamic>>> _matchesFuture;

  Map<String, dynamic>? _winnerInfo;

  @override
  void initState() {
    super.initState();
    _loadMatches();
    _subscribeToMatches();
  }

  void _loadMatches() {
    setState(() {
      _matchesFuture = _service.getAllMatchesAdminFull();
    });
  }

  void _subscribeToMatches() {
    _service.client.from('matches').stream(primaryKey: ['id']).listen((
      matches,
    ) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _loadWinnerInfo(int matchId) async {
    try {
      final winner = await _service.getWinnerByMatch(matchId);
      setState(() {
        _winnerInfo = winner;
      });
    } catch (e) {
      debugPrint('Error loading winner: $e');
    }
  }

  void _showWinnerDialog(Map<String, dynamic> winner) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.emoji_events, color: Color(0xFFFFB800)),
            SizedBox(width: 10),
            Text('အနိုင်ရရှိသူ', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Divider(color: Colors.white24),
              const SizedBox(height: 10),
              _buildDetailRow('ပွဲစဉ်', '#${winner['match_number']}'),
              _buildDetailRow('အမည်', winner['user_name'] ?? 'Unknown'),
              _buildDetailRow(
                'လက်မှတ်နံပါတ်',
                winner['ticket_id'].toString().length > 8
                    ? '${winner['ticket_id'].toString().substring(0, 8)}...'
                    : winner['ticket_id'].toString(),
              ),
              _buildDetailRow(
                'ရွေးချယ်ထားသောနံပါတ်များ',
                (winner['ticket_numbers'] as List).join(', '),
              ),
              if (winner['prize_amount'] != null && winner['prize_amount'] > 0)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFB800).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: _buildDetailRow(
                    'ဆုကြေးငွေ',
                    '${winner['prize_amount']} MMK',
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'ပိတ်မည်',
              style: TextStyle(
                color: Color(0xFFFFB800),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getStatusText(
    String status,
    bool drawStarted,
    bool drawCompleted,
    int sold,
    int max,
  ) {
    if (drawCompleted) return 'ပိတ်သွားပြီ';
    if (drawStarted || sold >= max) return 'LIVE';
    if (status == 'open') return 'ဖွင့်ထားသည်';
    return status;
  }

  Color _getStatusColor(
    String status,
    bool drawStarted,
    bool drawCompleted,
    int sold,
    int max,
  ) {
    if (drawCompleted) return Colors.grey;
    if (drawStarted || sold >= max) return Colors.redAccent;
    if (status == 'open') return Colors.greenAccent;
    return Colors.blueAccent;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      appBar: AppBar(
        title: const Text(
          'ပွဲစဉ်ရွေးချယ်ပါ',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
            onPressed: _loadMatches,
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _matchesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFFFFB800)));
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.white70)));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('ပွဲစဉ်များ မရှိပါ', style: TextStyle(color: Colors.white54)));
          }
          final matches = snapshot.data!;
          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            itemCount: matches.length,
            itemBuilder: (context, index) {
              final match = matches[index];
              final int sold = match['tickets_sold'] ?? 0;
              final int max = match['max_tickets'] ?? 0;
              final String status = match['status'] ?? 'open';
              final bool drawStarted = match['draw_started'] ?? false;
              final bool drawCompleted = match['draw_completed'] ?? false;
              final bool isSoldOut = sold >= max;
              final Color statusColor = _getStatusColor(
                status,
                drawStarted,
                drawCompleted,
                sold,
                max,
              );

              return Container(
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E2C),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white.withOpacity(0.04)),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 10,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'ပွဲစဉ် #${match['match_number']}',
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    if (match['ticket_price'] != null)
                                      Text(
                                        '${match['ticket_price']} MMK',
                                        style: const TextStyle(
                                          color: Color(0xFFFFB800),
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(15),
                                    border: Border.all(
                                      color: statusColor.withOpacity(0.5),
                                    ),
                                  ),
                                  child: Text(
                                    _getStatusText(
                                      status,
                                      drawStarted,
                                      drawCompleted,
                                      sold,
                                      max,
                                    ),
                                    style: TextStyle(
                                      color: statusColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'ရောင်းပြီးလက်မှတ်',
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  '$sold / $max',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: sold / max,
                                minHeight: 8,
                                backgroundColor: Colors.white10,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  isSoldOut
                                      ? Colors.redAccent
                                      : const Color(0xFFFFB800),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Action Section
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 15,
                        ),
                        color: Colors.white.withOpacity(0.02),
                        child: Column(
                          children: [
                            if (status == 'open' && !isSoldOut)
                              _buildBuyButton(match),
                            if ((isSoldOut || drawStarted) && !drawCompleted)
                              _buildLiveButton(match),
                            if (drawCompleted) _buildClosedInfo(match),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildBuyButton(Map<String, dynamic> match) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BuyTicketPage(
                matchId: match['id'],
                matchNumber: match['match_number'],
                maxTickets: match['max_tickets'],
              ),
            ),
          );
          _loadMatches();
        },
        icon: const Icon(Icons.shopping_bag_outlined),
        label: const Text(
          'လက်မှတ်ဝယ်မည်',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF4E65FF),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }

  Widget _buildLiveButton(Map<String, dynamic> match) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => LiveDrawPage(
                matchId: match['id'],
                matchNumber: match['match_number'],
              ),
            ),
          );
        },
        icon: const Icon(Icons.sensors_rounded),
        label: const Text(
          'LIVE DRAW ကြည့်မည်',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.redAccent,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }

  Widget _buildClosedInfo(Map<String, dynamic> match) {
    return InkWell(
      onTap: () async {
        await _loadWinnerInfo(match['id']);
        if (_winnerInfo != null && mounted) {
          _showWinnerDialog(_winnerInfo!);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Winner information not found')),
          );
        }
      },
      borderRadius: BorderRadius.circular(15),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white12),
          borderRadius: BorderRadius.circular(15),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.emoji_events_outlined, color: Color(0xFFFFB800), size: 20),
            SizedBox(width: 8),
            Text(
              'အနိုင်ရသူကြည့်ရန် နှိပ်ပါ',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}