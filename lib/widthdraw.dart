import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class WithdrawPage extends StatefulWidget {
  const WithdrawPage({super.key});

  @override
  State<WithdrawPage> createState() => _WithdrawPageState();
}

class _WithdrawPageState extends State<WithdrawPage> {
  final SupabaseService supabase = SupabaseService();
  final _formKey = GlobalKey<FormState>();

  final amountCtrl = TextEditingController();
  final accountCtrl = TextEditingController();

  String method = 'KPay';
  bool isLoading = false;
  int balance = 0;

  @override
  void initState() {
    super.initState();
    loadBalance();
  }

  @override
  void dispose() {
    amountCtrl.dispose();
    accountCtrl.dispose();
    super.dispose();
  }

  Future<void> loadBalance() async {
    final user = supabase.getCurrentUser();
    if (user == null) return;

    final wallet = await supabase.getWallet(user.id);
    if (mounted) {
      setState(() {
        balance = wallet?['balance'] ?? 0;
      });
    }
  }

  Future<void> submitWithdraw() async {
    if (!_formKey.currentState!.validate()) return;

    final user = supabase.getCurrentUser();
    if (user == null) return;

    final amount = int.parse(amountCtrl.text.trim());

    if (amount > balance) {
      showMsg("လက်ကျန်ငွေ မလုံလောက်ပါ");
      return;
    }

    setState(() => isLoading = true);

    try {
      await supabase.withdrawRequest(
        userId: user.id,
        amount: amount,
        method: method,
        account: accountCtrl.text.trim(),
        currentBalance: balance,
      );

      showMsg("ထုတ်ယူမှု တောင်းဆိုချက် အောင်မြင်ပါသည်");
      if (mounted) Navigator.pop(context);
    } catch (e) {
      showMsg(e.toString());
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF161625),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A12),
      appBar: AppBar(
        title: const Text(
          "ငွေထုတ်ယူရန်",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF161625),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildBalanceHeader(),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Container(
                padding: const EdgeInsets.all(24),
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
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "ထုတ်ယူမည့် အချက်အလက်များ",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 25),
                      _buildAmountField(),
                      const SizedBox(height: 20),
                      _buildDropdown(),
                      const SizedBox(height: 20),
                      _buildAccountField(),
                      const SizedBox(height: 35),
                      _buildSubmitButton(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 25, 20, 35),
      decoration: const BoxDecoration(
        color: Color(0xFF161625),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 15,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            "လက်ရှိလက်ကျန်ငွေ",
            style: TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            "$balance MMK",
            style: const TextStyle(
              color: Color(0xFF00E676),
              fontSize: 30,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountField() {
    return TextFormField(
      controller: amountCtrl,
      keyboardType: TextInputType.number,
      style: const TextStyle(color: Colors.white),
      validator: (val) {
        if (val == null || val.trim().isEmpty) return "ပမာဏ ဖြည့်သွင်းပါ";
        final parsed = int.tryParse(val.trim());
        if (parsed == null || parsed <= 0) return "ပမာဏ မှားယွင်းနေပါသည်";
        return null;
      },
      decoration: InputDecoration(
        labelText: "ထုတ်ယူမည့် ပမာဏ (MMK)",
        labelStyle: const TextStyle(color: Colors.white54),
        prefixIcon: const Icon(Icons.account_balance_wallet, color: Color(0xFF00E676)),
        filled: true,
        fillColor: const Color(0xFF0A0A12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildAccountField() {
    return TextFormField(
      controller: accountCtrl,
      style: const TextStyle(color: Colors.white),
      validator: (val) => (val == null || val.trim().isEmpty) ? "အကောင့်နံပါတ် ဖြည့်သွင်းပါ" : null,
      decoration: InputDecoration(
        labelText: "အကောင့် / ဖုန်းနံပါတ်",
        labelStyle: const TextStyle(color: Colors.white54),
        prefixIcon: const Icon(Icons.phone_android, color: Color(0xFF00E676)),
        filled: true,
        fillColor: const Color(0xFF0A0A12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildDropdown() {
    return DropdownButtonFormField<String>(
      value: method,
      dropdownColor: const Color(0xFF161625),
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: "ငွေပေးချေမှုစနစ်",
        labelStyle: const TextStyle(color: Colors.white54),
        filled: true,
        fillColor: const Color(0xFF0A0A12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
      items: ['KPay', 'WavePay', 'CBPay']
          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
          .toList(),
      onChanged: (v) => setState(() => method = v!),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: isLoading ? null : submitWithdraw,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF00E676),
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2),
              )
            : const Text(
                "ငွေထုတ်ယူခြင်းကို အတည်ပြုမည်",
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
      ),
    );
  }
}