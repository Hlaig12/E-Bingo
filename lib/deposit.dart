import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class DepositPage extends StatefulWidget {
  const DepositPage({super.key});

  @override
  State<DepositPage> createState() => _DepositPageState();
}

class _DepositPageState extends State<DepositPage> {
  final SupabaseService _supabaseService = SupabaseService();
  final _formKey = GlobalKey<FormState>();
  
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _transactionNoteController = TextEditingController();
  
  String _selectedPaymentMethod = 'KBZ Pay';
  final List<String> _paymentMethods = ['KBZ Pay', 'Wave Pay', 'CB Pay', 'AYA Pay'];

  bool _isLoading = false;

  Future<void> _submitDeposit() async {
    if (!_formKey.currentState!.validate()) return;

    final user = _supabaseService.getCurrentUser();
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login first!'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final int amount = int.parse(_amountController.text.trim());
      final String transactionNote = _transactionNoteController.text.trim();

      // Supabase ၏ deposit_requests table ထဲသို့ ထည့်သွင်းခြင်း
      await _supabaseService.client.from('deposit_requests').insert({
        'user_id': user.id,
        'amount': amount,
        'payment_method': _selectedPaymentMethod,
        'transaction_note': transactionNote,
        'status': 'pending',
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ငွေသွင်းတောင်းဆိုမှု အောင်မြင်ပါသည်။ Admin အတည်ပြုမှုကို စောင့်ဆိုင်းပါ။'),
            backgroundColor: Color(0xFF00E676),
          ),
        );
        Navigator.pop(context); // Deposit Page မှ Home သို့ ပြန်သွားရန်
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _transactionNoteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070913),
      appBar: AppBar(
        title: const Text(
          'ငွေသွင်းရန် (Deposit)',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0D1224),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Banner Instruction
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF131829),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF00E676).withOpacity(0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: Color(0xFF00E676), size: 28),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'ငွေလွှဲပြီးပါက မှန်ကန်သော ငွေပေးချေမှုအချက်အလက်များကို ဖြည့်သွင်းပေးပါ။',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),

              // Amount Input
              const Text(
                'ငွေသွင်းမည့် ပမာဏ (MMK)',
                style: TextStyle(color: Colors.white54, fontWeight: FontWeight.bold, fontSize: 12),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                decoration: InputDecoration(
                  hintText: 'ဥပမာ - 10000',
                  hintStyle: const TextStyle(color: Colors.white24),
                  prefixIcon: const Icon(Icons.payments_rounded, color: Color(0xFF00E676)),
                  filled: true,
                  fillColor: const Color(0xFF11172A),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFF00E676)),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'ကျေးဇူးပြု၍ ငွေပမာဏ ထည့်သွင်းပါ။';
                  }
                  if (int.tryParse(value) == null || int.parse(value) <= 0) {
                    return 'ကျေးဇူးပြု၍ မှန်ကန်သော ပမာဏကို ထည့်ပါ။';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Payment Method Dropdown
              const Text(
                'ငွေပေးချေမှုစနစ် ရွေးချယ်ပါ',
                style: TextStyle(color: Colors.white54, fontWeight: FontWeight.bold, fontSize: 12),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF11172A),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedPaymentMethod,
                    dropdownColor: const Color(0xFF11172A),
                    icon: const Icon(Icons.arrow_drop_down_rounded, color: Color(0xFF00E676)),
                    isExpanded: true,
                    style: const TextStyle(color: Colors.white, fontSize: 15),
                    items: _paymentMethods.map((String method) {
                      return DropdownMenuItem<String>(
                        value: method,
                        child: Text(method),
                      );
                    }).toList(),
                    onChanged: (String? newValue) {
                      setState(() {
                        _selectedPaymentMethod = newValue!;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Transaction Note / Phone / ID Input
              const Text(
                'မှတ်ချက် (Transaction ID သို့မဟုတ် ဖုန်းနံပါတ် နောက်ဆုံး ၆ လုံး)',
                style: TextStyle(color: Colors.white54, fontWeight: FontWeight.bold, fontSize: 12),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _transactionNoteController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'ဥပမာ - 123456',
                  hintStyle: const TextStyle(color: Colors.white24),
                  prefixIcon: const Icon(Icons.receipt_long_rounded, color: Color(0xFF00E676)),
                  filled: true,
                  fillColor: const Color(0xFF11172A),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFF00E676)),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'ကျေးဇူးပြု၍ Transaction Note ထည့်သွင်းပါ။';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 40),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submitDeposit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E676),
                    foregroundColor: const Color(0xFF070913),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 5,
                    shadowColor: const Color(0xFF00E676).withOpacity(0.4),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Color(0xFF070913))
                      : const Text(
                          'ငွေသွင်းမှု အတည်ပြုရန်',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}