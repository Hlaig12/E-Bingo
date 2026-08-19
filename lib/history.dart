import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage>
    with SingleTickerProviderStateMixin {
  final supabase = SupabaseService();

  bool isLoading = true;
  List<Map<String, dynamic>> depositHistory = [];
  List<Map<String, dynamic>> withdrawHistory = [];

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    loadHistory();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> loadHistory() async {
    final user = supabase.getCurrentUser();
    if (user == null) return;

    setState(() => isLoading = true);

    try {
      depositHistory = await supabase.getDepositHistory(user.id);
      withdrawHistory = await supabase.getWithdrawHistory(user.id);
    } catch (e) {
      debugPrint("History error: $e");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Color statusColor(String status) {
    switch (status) {
      case 'approved':
        return const Color(0xFF00E676);
      case 'rejected':
        return const Color(0xFFFF5252);
      default:
        return const Color(0xFFFFAB40);
    }
  }

  String statusText(String status) {
    switch (status) {
      case 'approved':
        return 'အတည်ပြုပြီး';
      case 'rejected':
        return 'ငြင်းပယ်ထား';
      default:
        return 'ဆောင်ရွက်ဆဲ';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      appBar: AppBar(
        title: const Text(
          "လုပ်ငန်းမှတ်တမ်းများ",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFFFB800),
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold),
          labelColor: const Color(0xFFFFB800),
          unselectedLabelColor: Colors.white54,
          tabs: const [
            Tab(
              text: 'ငွေသွင်း',
              icon: Icon(Icons.account_balance_wallet_outlined, size: 20),
            ),
            Tab(text: 'ငွေထုတ်', icon: Icon(Icons.payments_outlined, size: 20)),
          ],
        ),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFFFB800)),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                _buildHistoryList(depositHistory, isDeposit: true),
                _buildHistoryList(withdrawHistory, isDeposit: false),
              ],
            ),
    );
  }

  Widget _buildHistoryList(
    List<Map<String, dynamic>> data, {
    required bool isDeposit,
  }) {
    return RefreshIndicator(
      onRefresh: loadHistory,
      color: const Color(0xFFFFB800),
      backgroundColor: const Color(0xFF1E1E2C),
      child: data.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(height: MediaQuery.of(context).size.height * 0.25),
                Column(
                  children: [
                    Icon(
                      isDeposit
                          ? Icons.cloud_off_outlined
                          : Icons.history_outlined,
                      size: 80,
                      color: Colors.white12,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isDeposit
                          ? 'ငွေသွင်းမှတ်တမ်း မရှိသေးပါ'
                          : 'ငွေထုတ်မှတ်တမ်း မရှိသေးပါ',
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ],
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              itemCount: data.length,
              itemBuilder: (context, index) {
                final item = data[index];
                final status = item['status'] ?? 'pending';
                final color = statusColor(status);

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E2C),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.04)),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: IntrinsicHeight(
                      child: Row(
                        children: [
                          Container(width: 6, color: color),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        "${item['amount']} MMK",
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: isDeposit
                                              ? Colors.greenAccent
                                              : Colors.orangeAccent,
                                        ),
                                      ),
                                      _buildStatusBadge(status),
                                    ],
                                  ),
                                  const Divider(
                                    color: Colors.white10,
                                    height: 20,
                                  ),
                                  _buildInfoRow(
                                    isDeposit
                                        ? 'သွင်းသည့်နည်း'
                                        : 'ထုတ်သည့်နည်း',
                                    item['payment_method'] ?? 'N/A',
                                  ),
                                  if (!isDeposit)
                                    _buildInfoRow(
                                      'အကောင့်',
                                      item['account_info'] ?? 'N/A',
                                    ),
                                  if (item['transaction_note'] != null &&
                                      item['transaction_note']
                                          .toString()
                                          .isNotEmpty)
                                    _buildInfoRow(
                                      'မှတ်ချက်',
                                      item['transaction_note'],
                                    ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.access_time,
                                        size: 12,
                                        color: Colors.white38,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        DateTime.parse(
                                          item['created_at'],
                                        ).toLocal().toString().substring(0, 16),
                                        style: const TextStyle(
                                          color: Colors.white38,
                                          fontSize: 11,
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

  Widget _buildStatusBadge(String status) {
    final color = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        statusText(status),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: const TextStyle(color: Colors.white54, fontSize: 13),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}