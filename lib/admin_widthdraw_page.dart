import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class AdminWithdrawPage extends StatefulWidget {
  const AdminWithdrawPage({super.key});

  @override
  State<AdminWithdrawPage> createState() => _AdminWithdrawPageState();
}

class _AdminWithdrawPageState extends State<AdminWithdrawPage>
    with SingleTickerProviderStateMixin {
  final SupabaseService _service = SupabaseService();
  List<Map<String, dynamic>> _pendingRequests = [];
  List<Map<String, dynamic>> _historyRequests = [];
  bool _isLoading = true;
  String? _errorMessage;

  late TabController _tabController;
  int _selectedTab = 0;

  bool _isProcessing = false;
  String? _processingId;

  final Map<String, Map<String, dynamic>> _userCache = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _selectedTab = _tabController.index;
      });
    });
    _loadData();
    _subscribeToWithdraws();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final pending = await _service.client
          .from('withdraw_requests')
          .select()
          .eq('status', 'pending')
          .order('created_at', ascending: false);

      final history = await _service.client
          .from('withdraw_requests')
          .select()
          .inFilter('status', ['approved', 'rejected'])
          .order('created_at', ascending: false)
          .limit(50);

      final allRequests = [...pending, ...history];
      final userIds = allRequests
          .map((req) => req['user_id'] as String)
          .toSet()
          .toList();

      for (var userId in userIds) {
        if (!_userCache.containsKey(userId)) {
          final profile = await _service.getProfile(userId);
          if (profile != null) {
            _userCache[userId] = profile;
          }
        }
      }

      setState(() {
        _pendingRequests = List<Map<String, dynamic>>.from(pending);
        _historyRequests = List<Map<String, dynamic>>.from(history);
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'ဒေတာယူ၍မရပါ: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _subscribeToWithdraws() {
    _service.client.from('withdraw_requests').stream(primaryKey: ['id']).listen(
      (data) {
        _loadData();
      },
    );
  }

  Map<String, dynamic>? _getUserProfile(String userId) {
    return _userCache[userId];
  }

  Future<void> _approveWithdraw(
    Map<String, dynamic> request,
    int? customAmount,
  ) async {
    setState(() {
      _isProcessing = true;
      _processingId = request['id'];
    });

    try {
      final requestId = request['id'];

      await _service.client
          .from('withdraw_requests')
          .update({
            'status': 'approved',
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', requestId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ငွေထုတ်တောင်းဆိုချက်ကို အတည်ပြုပြီးပါပြီ'),
            backgroundColor: Color(0xFF00E676),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      await _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('အတည်ပြုရာတွင် အမှားရှိနေသည်: ${e.toString()}'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _processingId = null;
        });
      }
    }
  }

  Future<void> _rejectWithdraw(Map<String, dynamic> request) async {
    setState(() {
      _isProcessing = true;
      _processingId = request['id'];
    });

    try {
      final userId = request['user_id'];
      final requestId = request['id'];
      final amount = request['amount'] as int;

      await _service.client
          .from('withdraw_requests')
          .update({
            'status': 'rejected',
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', requestId);

      final wallet = await _service.getWallet(userId);
      if (wallet != null) {
        final currentBalance = wallet['balance'] as int? ?? 0;
        await _service.client
            .from('wallets')
            .update({'balance': currentBalance + amount})
            .eq('user_id', userId);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'ငွေထုတ်တောင်းဆိုချက်ကို ပယ်ဖျက်ပြီး ငွေပြန်ထည့်ပေးလိုက်ပါသည်။',
            ),
            backgroundColor: Colors.orangeAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      await _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ပယ်ဖျက်ရာတွင် အမှားရှိနေသည်: ${e.toString()}'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _processingId = null;
        });
      }
    }
  }

  void _showApproveDialog(Map<String, dynamic> request) {
    final TextEditingController amountController = TextEditingController();
    amountController.text = request['amount'].toString();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF161625),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'ငွေထုတ်တောင်းဆိုချက် အတည်ပြုရန်',
          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'အသုံးပြုသူ: ${_getUserProfile(request['user_id'])?['name'] ?? 'Unknown'}',
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              'ငွေပမာဏ: ${request['amount']} MMK',
              style: const TextStyle(
                color: Color(0xFF00E676),
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'ငွေပမာဏ (MMK) - ပြင်နိုင်',
                labelStyle: const TextStyle(color: Colors.white54, fontSize: 13),
                filled: true,
                fillColor: const Color(0xFF0A0A12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('မလုပ်တော့ပါ', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () {
              final amountText = amountController.text.trim();
              final amount = int.tryParse(amountText);
              if (amount == null || amount <= 0) return;
              Navigator.pop(context);
              _approveWithdraw(request, amount);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00E676),
              foregroundColor: Colors.black,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('အတည်ပြုမည်', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog(Map<String, dynamic> request) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF161625),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'ငွေထုတ်တောင်းဆိုချက် ပယ်ဖျက်ရန်',
          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'အသုံးပြုသူ: ${_getUserProfile(request['user_id'])?['name'] ?? 'Unknown'}',
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              'ငွေပမာဏ: ${request['amount']} MMK',
              style: const TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('မလုပ်တော့ပါ', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _rejectWithdraw(request);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('ပယ်ဖျက်မည်', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A12),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          'ငွေထုတ်တောင်းဆိုချက်များ စီမံရန်',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF161625),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF00E676),
          indicatorWeight: 3,
          labelColor: const Color(0xFF00E676),
          unselectedLabelColor: Colors.white54,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(icon: Icon(Icons.pending_actions_rounded), text: 'ဆောင်ရွက်ရန်'),
            Tab(icon: Icon(Icons.history_rounded), text: 'မှတ်တမ်း'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E676)))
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
                    onPressed: _loadData,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00E676),
                      foregroundColor: Colors.black,
                    ),
                    child: const Text('ပြန်ကြိုးစားမည်', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                RefreshIndicator(
                  color: const Color(0xFF00E676),
                  backgroundColor: const Color(0xFF161625),
                  onRefresh: _loadData,
                  child: _pendingRequests.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 200),
                            Center(
                              child: Text(
                                'ဆောင်ရွက်ရန်တောင်းဆိုချက်မရှိပါ',
                                style: TextStyle(color: Colors.white38),
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          itemCount: _pendingRequests.length,
                          itemBuilder: (context, index) {
                            final req = _pendingRequests[index];
                            final isProcessing =
                                _isProcessing && _processingId == req['id'];
                            return _buildRequestCard(
                              req,
                              isProcessing,
                              isPending: true,
                            );
                          },
                        ),
                ),
                RefreshIndicator(
                  color: const Color(0xFF00E676),
                  backgroundColor: const Color(0xFF161625),
                  onRefresh: _loadData,
                  child: _historyRequests.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 200),
                            Center(
                              child: Text(
                                'မှတ်တမ်းမရှိသေးပါ',
                                style: TextStyle(color: Colors.white38),
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          itemCount: _historyRequests.length,
                          itemBuilder: (context, index) {
                            final req = _historyRequests[index];
                            return _buildRequestCard(
                              req,
                              false,
                              isPending: false,
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildRequestCard(
    Map<String, dynamic> request,
    bool isProcessing, {
    required bool isPending,
  }) {
    final status = request['status'];
    Color statusColor;
    IconData statusIcon;
    final profile = _getUserProfile(request['user_id']);
    final userName = profile?['name'] ?? 'Unknown User';
    final userPhone = profile?['phone'] ?? 'N/A';

    switch (status) {
      case 'approved':
        statusColor = const Color(0xFF00E676);
        statusIcon = Icons.check_circle_rounded;
        break;
      case 'rejected':
        statusColor = Colors.redAccent;
        statusIcon = Icons.cancel_rounded;
        break;
      default:
        statusColor = Colors.orangeAccent;
        statusIcon = Icons.pending_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${request['amount']} MMK',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF00E676),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: statusColor.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 14, color: statusColor),
                      const SizedBox(width: 4),
                      Text(
                        status == 'approved'
                            ? 'အတည်ပြုပြီး'
                            : status == 'rejected'
                            ? 'ပယ်ဖျက်ထား'
                            : 'ဆောင်ရွက်ရန်',
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(color: Colors.white10, height: 20),
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xFF00E676).withOpacity(0.15),
                  child: Text(
                    userName.isNotEmpty ? userName[0].toUpperCase() : '?',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF00E676)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        userPhone,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildInfoRow('ငွေထုတ်နည်း', request['payment_method'] ?? 'N/A'),
            _buildInfoRow('အကောင့်အချက်အလက်', request['account_info'] ?? 'N/A'),
            if (request['transaction_note'] != null &&
                request['transaction_note'].toString().isNotEmpty)
              _buildInfoRow('မှတ်ချက်', request['transaction_note']),
            _buildInfoRow(
              'တောင်းဆိုချိန်',
              DateTime.parse(
                request['created_at'],
              ).toLocal().toString().substring(0, 16),
            ),
            if (!isPending && request['updated_at'] != null)
              _buildInfoRow(
                'ဆောင်ရွက်ချိန်',
                DateTime.parse(
                  request['updated_at'],
                ).toLocal().toString().substring(0, 16),
              ),
            if (isPending) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: isProcessing
                          ? null
                          : () => _showApproveDialog(request),
                      icon: const Icon(Icons.check, size: 16),
                      label: isProcessing && _processingId == request['id']
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                color: Colors.black,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text('အတည်ပြုမည်', style: TextStyle(fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00E676),
                        foregroundColor: Colors.black,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: isProcessing
                          ? null
                          : () => _showRejectDialog(request),
                      icon: const Icon(Icons.close, size: 16),
                      label: const Text('ပယ်ဖျက်မည်', style: TextStyle(fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent.withOpacity(0.2),
                        foregroundColor: Colors.redAccent,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              '$label:',
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
