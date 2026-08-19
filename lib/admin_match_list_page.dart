import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import 'admin_draw_page.dart';

class AdminMatchListPage extends StatefulWidget {
  const AdminMatchListPage({super.key});

  @override
  State<AdminMatchListPage> createState() => _AdminMatchListPageState();
}

class _AdminMatchListPageState extends State<AdminMatchListPage> {
  final SupabaseService supabase = SupabaseService();

  bool isLoading = true;
  List<Map<String, dynamic>> matches = [];

  @override
  void initState() {
    super.initState();
    loadMatches();
  }

  Future<void> loadMatches() async {
    setState(() => isLoading = true);
    try {
      final res = await supabase.getAllMatchesAdminFull();
      setState(() {
        matches = res;
      });
    } catch (e) {
      debugPrint(e.toString());
      showMsg("Failed to load matches");
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> changeStatus(int matchId, String newStatus) async {
    try {
      await supabase.updateMatchStatus(matchId, newStatus);
      showMsg("Status updated to $newStatus");
      await loadMatches();
    } catch (e) {
      debugPrint(e.toString());
      showMsg("Status update failed");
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

  Color statusColor(String status) {
    switch (status) {
      case 'open':
        return const Color(0xFF00E676);
      case 'locked':
      case 'live':
        return Colors.orangeAccent;
      case 'closed':
        return Colors.redAccent;
      default:
        return Colors.grey;
    }
  }

  String getStatusText(String status, bool drawStarted, bool drawCompleted) {
    if (drawCompleted) return 'COMPLETED';
    if (drawStarted) return 'LIVE';
    return status.toUpperCase();
  }

  Future<bool> _onWillPop() async {
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0A12),
        body: isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF00E676)),
              )
            : matches.isEmpty
                ? const Center(
                    child: Text(
                      "No matches found",
                      style: TextStyle(color: Colors.white38, fontSize: 14),
                    ),
                  )
                : RefreshIndicator(
                    color: const Color(0xFF00E676),
                    backgroundColor: const Color(0xFF161625),
                    onRefresh: loadMatches,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      itemCount: matches.length,
                      itemBuilder: (context, index) {
                        final m = matches[index];
                        final status = m['status'] ?? 'open';
                        final int sold = m['tickets_sold'] ?? 0;
                        final int max = m['max_tickets'] ?? 0;
                        final bool isFull = sold >= max;
                        final bool drawStarted = m['draw_started'] ?? false;
                        final bool drawCompleted = m['draw_completed'] ?? false;
                        final currentStatusColor = statusColor(status);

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
                                // Header
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "Match #${m['match_number']}",
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: currentStatusColor.withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(color: currentStatusColor.withOpacity(0.3)),
                                      ),
                                      child: Text(
                                        getStatusText(status, drawStarted, drawCompleted),
                                        style: TextStyle(
                                          color: currentStatusColor,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const Divider(color: Colors.white10, height: 20),

                                // Info
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "Tickets Sold : $sold / $max",
                                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                                    ),
                                    if (m['ticket_price'] != null)
                                      Text(
                                        "Price : ${m['ticket_price']} MMK",
                                        style: const TextStyle(color: Color(0xFF00E676), fontWeight: FontWeight.bold, fontSize: 13),
                                      ),
                                  ],
                                ),

                                const SizedBox(height: 16),

                                // Actions
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    if (isFull && !drawStarted && !drawCompleted)
                                      ElevatedButton(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => AdminDrawPage(
                                                matchId: m['id'],
                                                matchNumber: m['match_number'],
                                              ),
                                            ),
                                          ).then((_) => loadMatches());
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF00E676),
                                          foregroundColor: Colors.black,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                        ),
                                        child: const Text("START DRAW", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                      ),
                                    if (drawStarted)
                                      ElevatedButton(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => AdminDrawPage(
                                                matchId: m['id'],
                                                matchNumber: m['match_number'],
                                              ),
                                            ),
                                          ).then((_) => loadMatches());
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.orangeAccent,
                                          foregroundColor: Colors.black,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                        ),
                                        child: Text(
                                          drawCompleted ? "VIEW RESULT" : "VIEW DRAW",
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                        ),
                                      ),
                                    if (status == 'open' && !isFull && !drawStarted)
                                      ElevatedButton(
                                        onPressed: () => changeStatus(m['id'], 'locked'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.orangeAccent.withOpacity(0.2),
                                          foregroundColor: Colors.orangeAccent,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                        ),
                                        child: const Text("LOCK", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                      ),
                                    if (status == 'locked' && !drawStarted)
                                      ElevatedButton(
                                        onPressed: () => changeStatus(m['id'], 'open'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF00E676).withOpacity(0.2),
                                          foregroundColor: const Color(0xFF00E676),
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                        ),
                                        child: const Text("UNLOCK", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                      ),
                                    if (status != 'closed' && !drawStarted && !drawCompleted)
                                      ElevatedButton(
                                        onPressed: () => changeStatus(m['id'], 'closed'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.redAccent.withOpacity(0.2),
                                          foregroundColor: Colors.redAccent,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                        ),
                                        child: const Text("CLOSE", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
      ),
    );
  }
}
