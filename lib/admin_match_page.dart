import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class AdminCreateMatchPage extends StatefulWidget {
  const AdminCreateMatchPage({super.key});

  @override
  State<AdminCreateMatchPage> createState() => _AdminCreateMatchPageState();
}

class _AdminCreateMatchPageState extends State<AdminCreateMatchPage> {
  final SupabaseService supabase = SupabaseService();

  final TextEditingController matchNumberCtrl = TextEditingController();
  final TextEditingController maxTicketsCtrl = TextEditingController();
  final TextEditingController ticketPriceCtrl = TextEditingController();

  bool isLoading = false;

  @override
  void dispose() {
    matchNumberCtrl.dispose();
    maxTicketsCtrl.dispose();
    ticketPriceCtrl.dispose();
    super.dispose();
  }

  Future<void> createMatch() async {
    final matchNumber = int.tryParse(matchNumberCtrl.text);
    final maxTickets = int.tryParse(maxTicketsCtrl.text);
    final ticketPrice = int.tryParse(ticketPriceCtrl.text);

    if (matchNumber == null || maxTickets == null || ticketPrice == null) {
      showMsg("အချက်အလက်အားလုံးမှန်အောင်ထည့်ပါ");
      return;
    }

    if (maxTickets <= 0) {
      showMsg("Tickets အရေအတွက်မှန်ရပါမယ်");
      return;
    }

    if (ticketPrice <= 0) {
      showMsg("လက်မှတ်စျေးနှုန်းမှန်ကန်စွာထည့်ပါ");
      return;
    }

    setState(() => isLoading = true);

    try {
      final admin = supabase.getCurrentUser();
      if (admin == null) {
        showMsg("Admin အကောင့်ဝင်ထားခြင်းမရှိပါ");
        return;
      }

      await supabase.createMatch(
        matchNumber: matchNumber,
        maxTickets: maxTickets,
        ticketPrice: ticketPrice,
        adminId: admin.id,
      );

      showMsg("Match create လုပ်ပြီးပါပြီ ✅");

      matchNumberCtrl.clear();
      maxTicketsCtrl.clear();
      ticketPriceCtrl.clear();
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      debugPrint(e.toString());
      showMsg("Match create မအောင်မြင်ပါ ❌");
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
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
          "Admin - Create Match",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF161625),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Create New Match",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 25),

              // Match Number
              _buildTextField(matchNumberCtrl, "Match Number", Icons.sports_soccer_rounded),

              const SizedBox(height: 16),

              // Max Tickets
              _buildTextField(maxTicketsCtrl, "Max Tickets", Icons.confirmation_number_rounded),

              const SizedBox(height: 16),

              // Ticket Price
              _buildTextField(ticketPriceCtrl, "Ticket Price (MMK)", Icons.attach_money_rounded, hint: "ဥပမာ: 1000"),

              const SizedBox(height: 35),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: isLoading ? null : createMatch,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E676),
                    foregroundColor: Colors.black,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2),
                        )
                      : const Text(
                          "Create Match",
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    String? hint,
  }) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white54, fontSize: 13),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white24, fontSize: 13),
        prefixIcon: Icon(icon, color: const Color(0xFF00E676), size: 20),
        filled: true,
        fillColor: const Color(0xFF0A0A12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
