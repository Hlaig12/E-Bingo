import 'dart:async';
import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class AdminWinnerPage extends StatefulWidget {
  const AdminWinnerPage({super.key});

  @override
  State<AdminWinnerPage> createState() => _AdminWinnerPageState();
}

class _AdminWinnerPageState extends State<AdminWinnerPage> {
  final SupabaseService _service = SupabaseService();
  List<Map<String, dynamic>> _winners = [];
  bool _isLoading = true;
  String? _errorMessage;

  // ဆုကြေးငွေထည့်ရန် controller
  final TextEditingController _prizeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadWinners();
    _subscribeToWinners();
  }

  @override
  void dispose() {
    _prizeController.dispose();
    super.dispose();
  }

  Future<void> _loadWinners() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _service.client
          .from('winners')
          .select(
            '*, matches!inner(match_number, status), profiles!inner(name, phone)',
          )
          .order('created_at', ascending: false);

      setState(() {
        _winners = List<Map<String, dynamic>>.from(response);
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading winners: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _subscribeToWinners() {
    _service.client.from('winners').stream(primaryKey: ['id']).listen((data) {
      _loadWinners();
    });
  }

  // ဆုကြေးငွေပေးအပ်ရန် function
  Future<void> _awardPrize(Map<String, dynamic> winner) async {
    final prizeText = _prizeController.text.trim();
    if (prizeText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ဆုကြေးငွေထည့်ပါ'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final prizeAmount = int.tryParse(prizeText);
    if (prizeAmount == null || prizeAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ငွေပမာဏမှန်ကန်စွာထည့်ပါ'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      final userId = winner['user_id'];
      final matchNumber = winner['match_number'];

      // 1. user ရဲ့ wallet ကို update လုပ်မယ်
      final wallet = await _service.getWallet(userId);

      if (wallet == null) {
        await _service.createWallet(userId);
        await _service.client
            .from('wallets')
            .update({'balance': prizeAmount, 'total_deposit': prizeAmount})
            .eq('user_id', userId);
      } else {
        final currentBalance = wallet['balance'] as int? ?? 0;
        final currentTotalDeposit = wallet['total_deposit'] as int? ?? 0;

        await _service.client
            .from('wallets')
            .update({
              'balance': currentBalance + prizeAmount,
              'total_deposit': currentTotalDeposit + prizeAmount,
            })
            .eq('user_id', userId);
      }

      // 2. deposit request ကို ရှာပြီး approved ပြောင်းမယ်
      final pendingDeposits = await _service.client
          .from('deposit_requests')
          .select()
          .eq('user_id', userId)
          .eq('payment_method', 'Prize')
          .eq('status', 'pending')
          .order('created_at', ascending: false)
          .limit(1);

      if (pendingDeposits.isNotEmpty) {
        final depositId = pendingDeposits.first['id'];
        await _service.client
            .from('deposit_requests')
            .update({
              'status': 'approved',
              'amount': prizeAmount,
              'transaction_note': 'ဆုကြေးငွေ - Match #$matchNumber',
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', depositId);
      } else {
        await _service.createDepositRequest(
          userId: userId,
          amount: prizeAmount,
          paymentMethod: 'Prize',
          note: 'ဆုကြေးငွေ - Match #$matchNumber',
          status: 'approved',
        );
      }

      // 3. winners table ကို update လုပ်မယ်
      await _service.client
          .from('winners')
          .update({
            'prize_amount': prizeAmount,
            'prize_paid': true,
            'paid_at': DateTime.now().toIso8601String(),
          })
          .eq('id', winner['id']);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ဆုကြေးငွေ $prizeAmount MMK ပေးအပ်ပြီးပါပြီ'),
            backgroundColor: Colors.green,
          ),
        );
      }

      // dialog ပိတ်ပြီး refresh လုပ်မယ်
      Navigator.pop(context);
      _prizeController.clear();
      await _loadWinners();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showAwardDialog(Map<String, dynamic> winner) {
    _prizeController.clear();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2C),
        title: const Text(
          'ဆုကြေးငွေပေးအပ်ရန်',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ပွဲစဉ် #${winner['match_number']}',
              style: const TextStyle(color: Colors.white70),
            ),
            Text(
              'အနိုင်ရသူ: ${winner['profiles']['name']}',
              style: const TextStyle(color: Colors.white70),
            ),
            Text(
              'ဖုန်း: ${winner['profiles']['phone']}',
              style: const TextStyle(color: Colors.white70),
            ),
            Text(
              'ရွေးချယ်ထားသောနံပါတ်များ: ${(winner['ticket_numbers'] as List).join(', ')}',
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _prizeController,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'ဆုကြေးငွေ (MMK)',
                labelStyle: const TextStyle(color: Colors.white70),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.white24),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.green),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'မလုပ်တော့ပါ',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          ElevatedButton(
            onPressed: () => _awardPrize(winner),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('ပေးအပ်မည်'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loadWinners,
                    child: const Text('ပြန်ကြိုးစားမည်'),
                  ),
                ],
              ),
            )
          : _winners.isEmpty
          ? const Center(
              child: Text(
                'အနိုင်ရသူများ မရှိသေးပါ',
                style: TextStyle(color: Colors.white70),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadWinners,
              color: Colors.green,
              backgroundColor: const Color(0xFF1E1E2C),
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _winners.length,
                itemBuilder: (context, index) {
                  final winner = _winners[index];
                  final bool prizePaid = winner['prize_paid'] ?? false;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    color: const Color(0xFF1E1E2C),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Winner Info & Prize Button
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'ပွဲစဉ် #${winner['match_number']}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: prizePaid
                                      ? Colors.green
                                      : Colors.orange,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  prizePaid ? 'ပေးပြီးပြီ' : 'မပေးရသေး',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: Colors.amber,
                                child: Text(
                                  winner['profiles']['name'][0].toUpperCase(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      winner['profiles']['name'],
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    Text(
                                      winner['profiles']['phone'],
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.deepPurple.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'ရွေးချယ်ထားသောနံပါတ်များ',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  children: (winner['ticket_numbers'] as List)
                                      .map(
                                        (n) => Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.green,
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          child: Text(
                                            n.toString(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'ဆုကြေးငွေ',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    prizePaid
                                        ? '${winner['prize_amount']} MMK'
                                        : 'မသတ်မှတ်ရသေး',
                                    style: TextStyle(
                                      color: prizePaid
                                          ? Colors.green
                                          : Colors.orange,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              if (prizePaid && winner['paid_at'] != null)
                                Text(
                                  DateTime.parse(
                                    winner['paid_at'],
                                  ).toLocal().toString().substring(0, 16),
                                  style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (!prizePaid)
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () => _showAwardDialog(winner),
                                icon: const Icon(Icons.card_giftcard),
                                label: const Text('ဆုကြေးငွေပေးအပ်ရန်'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
