import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class AdminUserManagementPage extends StatefulWidget {
  const AdminUserManagementPage({super.key});

  @override
  State<AdminUserManagementPage> createState() =>
      _AdminUserManagementPageState();
}

class _AdminUserManagementPageState extends State<AdminUserManagementPage> {
  final SupabaseService _service = SupabaseService();
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _filteredUsers = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';

  bool _isProcessingMoney = false;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final profilesResponse = await _service.client
          .from('profiles')
          .select()
          .order('created_at', ascending: false);

      List<Map<String, dynamic>> usersWithWallets = [];
      for (var profile in profilesResponse) {
        final wallet = await _service.client
            .from('wallets')
            .select()
            .eq('user_id', profile['id'])
            .maybeSingle();

        usersWithWallets.add({
          'id': profile['id'],
          'name': profile['name'] ?? 'No Name',
          'email': profile['email'] ?? '',
          'phone': profile['phone'] ?? '',
          'role': profile['role'] ?? 'user',
          'status': profile['status'] ?? 'active',
          'created_at': profile['created_at'],
          'wallets': wallet != null ? [wallet] : [],
        });
      }

      setState(() {
        _users = usersWithWallets;
        _filterUsers(_searchQuery);
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading users: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _filterUsers(String query) {
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _filteredUsers = _users;
      } else {
        _filteredUsers = _users.where((user) {
          final name = (user['name'] ?? '').toLowerCase();
          final email = (user['email'] ?? '').toLowerCase();
          final phone = (user['phone'] ?? '').toLowerCase();
          final searchLower = query.toLowerCase();
          return name.contains(searchLower) ||
              email.contains(searchLower) ||
              phone.contains(searchLower);
        }).toList();
      }
    });
  }

  Future<void> _toggleUserStatus(String userId, String currentStatus) async {
    final newStatus = currentStatus == 'active' ? 'blocked' : 'active';
    try {
      await _service.client
          .from('profiles')
          .update({'status': newStatus})
          .eq('id', userId);
      await _loadUsers();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('User status updated to $newStatus'),
            backgroundColor: const Color(0xFF00E676),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating status: $e'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _showMoneyDialog(
    Map<String, dynamic> user,
    Map<String, dynamic> wallet,
  ) async {
    final TextEditingController amountController = TextEditingController();
    String action = 'add';

    return showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: const Color(0xFF161625),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Manage Balance - ${user['name']}',
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Current Balance:',
                    style: TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                  Text(
                    '${wallet['balance'] ?? 0} MMK',
                    style: const TextStyle(
                      color: Color(0xFF00E676),
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Add Money'),
                      selected: action == 'add',
                      onSelected: (_) => setState(() => action = 'add'),
                      selectedColor: const Color(0xFF00E676),
                      backgroundColor: const Color(0xFF0A0A12),
                      labelStyle: TextStyle(
                        color: action == 'add' ? Colors.black : Colors.white70,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Deduct'),
                      selected: action == 'deduct',
                      onSelected: (_) => setState(() => action = 'deduct'),
                      selectedColor: Colors.redAccent,
                      backgroundColor: const Color(0xFF0A0A12),
                      labelStyle: TextStyle(
                        color: action == 'deduct' ? Colors.white : Colors.white70,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Amount (MMK)',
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
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.white54),
              ),
            ),
            ElevatedButton(
              onPressed: _isProcessingMoney
                  ? null
                  : () async {
                      final amount = int.tryParse(amountController.text.trim());
                      if (amount == null || amount <= 0) return;
                      Navigator.pop(context);
                      await _processMoneyTransaction(
                        user['id'],
                        amount,
                        action,
                      );
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: action == 'add' ? const Color(0xFF00E676) : Colors.redAccent,
                foregroundColor: action == 'add' ? Colors.black : Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: _isProcessingMoney
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(action == 'add' ? 'Add Money' : 'Deduct Money', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _processMoneyTransaction(
    String userId,
    int amount,
    String action,
  ) async {
    setState(() => _isProcessingMoney = true);
    try {
      final wallet = await _service.getWallet(userId);
      if (wallet == null) throw Exception('Wallet not found');

      int newBalance = action == 'add'
          ? (wallet['balance'] ?? 0) + amount
          : (wallet['balance'] ?? 0) - amount;
      await _service.client
          .from('wallets')
          .update({
            'balance': newBalance,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('user_id', userId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Successfully ${action == 'add' ? 'added' : 'deducted'} $amount MMK',
            ),
            backgroundColor: const Color(0xFF00E676),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      await _loadUsers();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.redAccent, behavior: SnackBarBehavior.floating),
        );
      }
    } finally {
      setState(() => _isProcessingMoney = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A12),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E676)))
          : _errorMessage != null
          ? Center(
              child: Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.redAccent),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    onChanged: _filterUsers,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Search users...',
                      hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Color(0xFF00E676),
                        size: 20,
                      ),
                      filled: true,
                      fillColor: const Color(0xFF161625),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _loadUsers,
                    color: const Color(0xFF00E676),
                    backgroundColor: const Color(0xFF161625),
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _filteredUsers.length,
                      itemBuilder: (context, index) {
                        final user = _filteredUsers[index];
                        final wallet =
                            user['wallets'] != null &&
                                user['wallets'].isNotEmpty
                            ? user['wallets'][0]
                            : null;

                        return AdminUserCard(
                          user: user,
                          wallet: wallet,
                          onToggleStatus: _toggleUserStatus,
                          onManageBalance: _showMoneyDialog,
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

// ------------------ AdminUserCard Widget ---------------------
class AdminUserCard extends StatefulWidget {
  final Map<String, dynamic> user;
  final Map<String, dynamic>? wallet;
  final Function(String userId, String currentStatus) onToggleStatus;
  final Function(Map<String, dynamic> user, Map<String, dynamic> wallet)
  onManageBalance;

  const AdminUserCard({
    super.key,
    required this.user,
    this.wallet,
    required this.onToggleStatus,
    required this.onManageBalance,
  });

  @override
  State<AdminUserCard> createState() => _AdminUserCardState();
}

class _AdminUserCardState extends State<AdminUserCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final status = widget.user['status'] ?? 'active';
    final balance = widget.wallet?['balance'] ?? 0;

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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: status == 'active'
                            ? const Color(0xFF00E676).withOpacity(0.15)
                            : Colors.redAccent.withOpacity(0.15),
                        child: Text(
                          (widget.user['name'] ?? 'U')[0].toUpperCase(),
                          style: TextStyle(
                            color: status == 'active' ? const Color(0xFF00E676) : Colors.redAccent,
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
                              widget.user['name'] ?? 'Unknown',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.user['email'] ?? '',
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: status == 'active'
                              ? const Color(0xFF00E676).withOpacity(0.12)
                              : Colors.redAccent.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: status == 'active'
                                ? const Color(0xFF00E676).withOpacity(0.3)
                                : Colors.redAccent.withOpacity(0.3),
                          ),
                        ),
                        child: Text(
                          status.toUpperCase(),
                          style: TextStyle(
                            color: status == 'active' ? const Color(0xFF00E676) : Colors.redAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_expanded) ...[
                    const SizedBox(height: 14),
                    const Divider(color: Colors.white10),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Balance:',
                          style: TextStyle(color: Colors.white54, fontSize: 13),
                        ),
                        Text(
                          '$balance MMK',
                          style: const TextStyle(
                            color: Color(0xFF00E676),
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () =>
                              widget.onToggleStatus(widget.user['id'], status),
                          icon: Icon(
                            status == 'active' ? Icons.block_rounded : Icons.check_circle_rounded,
                            size: 16,
                          ),
                          label: Text(
                            status == 'active' ? 'Block User' : 'Activate User',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: status == 'active'
                                ? Colors.redAccent.withOpacity(0.2)
                                : const Color(0xFF00E676).withOpacity(0.2),
                            foregroundColor: status == 'active' ? Colors.redAccent : const Color(0xFF00E676),
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => widget.onManageBalance(
                            widget.user,
                            widget.wallet ?? {},
                          ),
                          icon: const Icon(Icons.attach_money_rounded, size: 16),
                          label: const Text('Manage Balance', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2575FC).withOpacity(0.2),
                            foregroundColor: const Color(0xFF2575FC),
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
