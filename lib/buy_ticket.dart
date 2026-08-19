import 'dart:math';
import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import 'live_draw_page.dart';

class BuyTicketPage extends StatefulWidget {
  final int matchId;
  final int matchNumber;
  final int maxTickets;

  const BuyTicketPage({
    super.key,
    required this.matchId,
    required this.matchNumber,
    required this.maxTickets,
  });

  @override
  State<BuyTicketPage> createState() => _BuyTicketPageState();
}

class _BuyTicketPageState extends State<BuyTicketPage>
    with SingleTickerProviderStateMixin {
  final SupabaseService service = SupabaseService();

  bool isLoading = true;
  int walletBalance = 0;
  int ticketPrice = 0;

  List<Map<String, dynamic>> matches = [];
  Map<String, dynamic>? selectedMatch;

  List<int> ticketNumbers = [];
  List<Map<String, dynamic>> userTickets = [];

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.forward();
    loadData();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> loadData() async {
    final user = service.getCurrentUser();
    if (user == null) return;

    setState(() => isLoading = true);

    try {
      final wallet = await service.getWallet(user.id);
      walletBalance = wallet?['balance'] ?? 0;

      matches = await service.getAvailableMatches();
      userTickets = await service.getUserTickets(user.id);

      try {
        selectedMatch = matches.firstWhere((m) => m['id'] == widget.matchId);
        ticketPrice = selectedMatch!['ticket_price'] ?? 1000;
      } catch (e) {
        selectedMatch = null;
      }

      _checkAndRedirectToLive();
    } catch (e) {
      debugPrint('Error loading data: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => isLoading = false);
    }
  }

  void _checkAndRedirectToLive() {
    if (selectedMatch != null && selectedMatch!['status'] == 'live') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => LiveDrawPage(
              matchId: selectedMatch!['id'],
              matchNumber: selectedMatch!['match_number'],
            ),
          ),
        );
      });
    }
  }

  void generateNumbers() {
    final rand = Random();
    final set = <int>{};

    while (set.length < 6) {
      set.add(rand.nextInt(40) + 1);
    }

    setState(() {
      ticketNumbers = set.toList()..sort();
    });
  }

  Future<void> buyTicket() async {
    final user = service.getCurrentUser();
    if (user == null) return;

    if (selectedMatch == null) {
      showMsg('Match ကိုရွေးပါ');
      return;
    }

    if (ticketNumbers.length != 6) {
      showMsg('နံပါတ် ၆ လုံး generate လုပ်ပါ');
      return;
    }

    setState(() => isLoading = true);

    try {
      final result = await service.buyTicketSafely(
        userId: user.id,
        matchId: widget.matchId,
        numbers: ticketNumbers,
        price: ticketPrice,
      );

      if (result['success'] == true) {
        showMsg('Ticket ဝယ်ပြီးပါပြီ ✅');
        await loadData();
        setState(() {
          ticketNumbers.clear();
        });
      } else {
        showMsg(result['message'] ?? 'ဝယ်ယူ၍မရပါ');
      }
    } catch (e) {
      showMsg('Error: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }

  void showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool soldOut =
        selectedMatch != null &&
        (selectedMatch!['tickets_sold'] ?? 0) >=
            (selectedMatch!['max_tickets'] ?? 0);

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      appBar: AppBar(
        title: Text(
          'Match #${widget.matchNumber}',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation(Color(0xFFFFB800)),
              ),
            )
          : FadeTransition(
              opacity: _fadeAnimation,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    // Wallet Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF2A2D3E), Color(0xFF1F1D2B)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withOpacity(0.08)),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFB800).withOpacity(0.15),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.account_balance_wallet,
                              color: Color(0xFFFFB800),
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Wallet Balance',
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$walletBalance MMK',
                                  style: const TextStyle(
                                    color: Color(0xFFFFB800),
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Match Selection Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E1E2C),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withOpacity(0.04)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Select Match',
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<Map<String, dynamic>>(
                            value: selectedMatch,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: const Color(0xFF2A2A3E),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                            dropdownColor: const Color(0xFF2A2A3E),
                            icon: const Icon(
                              Icons.arrow_drop_down,
                              color: Colors.white70,
                            ),
                            items: matches.map((m) {
                              final int sold = m['tickets_sold'] ?? 0;
                              final int max = m['max_tickets'] ?? 0;
                              final bool isSoldOut = sold >= max;

                              return DropdownMenuItem(
                                value: m,
                                enabled: !isSoldOut,
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Match #${m['match_number']}',
                                      style: TextStyle(
                                        color: isSoldOut
                                            ? Colors.redAccent
                                            : Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    if (isSoldOut)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.redAccent,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: const Text(
                                          'SOLD OUT',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      )
                                    else
                                      Text(
                                        '${max - sold} left',
                                        style: const TextStyle(
                                          color: Colors.greenAccent,
                                          fontSize: 12,
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setState(() {
                                selectedMatch = val;
                                ticketPrice = val?['ticket_price'] ?? 1000;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Price Info Card
                    if (selectedMatch != null && !soldOut)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E1E2C),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withOpacity(0.04)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Ticket Price',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              '$ticketPrice MMK',
                              style: const TextStyle(
                                color: Colors.greenAccent,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 20),

                    // Selected Numbers Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E1E2C),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withOpacity(0.04)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Your Numbers',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (ticketNumbers.isNotEmpty)
                                Text(
                                  '${ticketNumbers.length}/6',
                                  style: const TextStyle(
                                    color: Color(0xFFFFB800),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (ticketNumbers.isEmpty)
                            Center(
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.auto_awesome,
                                    size: 48,
                                    color: Colors.white24,
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Press Generate to get random numbers',
                                    style: TextStyle(
                                      color: Colors.white54,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: ticketNumbers.map((n) {
                                return Container(
                                  width: 50,
                                  height: 50,
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Color(0xFFFFB800),
                                        Color(0xFFFFA000),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black26,
                                        blurRadius: 6,
                                        offset: Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: Text(
                                      n.toString(),
                                      style: const TextStyle(
                                        color: Colors.black,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Action Buttons
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: generateNumbers,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2A2A3E),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                vertical: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            child: const Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: [
                                Icon(Icons.shuffle, size: 20, color: Color(0xFFFFB800)),
                                SizedBox(width: 8),
                                Text(
                                  'Generate',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: soldOut ? null : buyTicket,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: soldOut
                                  ? Colors.grey
                                  : const Color(0xFF4E65FF),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                vertical: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            child: Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: [
                                Icon(
                                  soldOut
                                      ? Icons.block
                                      : Icons.shopping_cart_outlined,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  soldOut ? 'SOLD OUT' : 'Buy Ticket',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}