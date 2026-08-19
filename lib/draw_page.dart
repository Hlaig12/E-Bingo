import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class DrawPage extends StatefulWidget {
  final int matchId;
  final int matchNumber;

  const DrawPage({super.key, required this.matchId, required this.matchNumber});

  @override
  State<DrawPage> createState() => _DrawPageState();
}

class _DrawPageState extends State<DrawPage> {
  final SupabaseService service = SupabaseService();

  bool isLoading = true;
  List<Map<String, dynamic>> userTickets = [];
  List<Map<String, dynamic>> otherTickets = [];

  @override
  void initState() {
    super.initState();
    loadTickets();
  }

  Future<void> loadTickets() async {
    setState(() => isLoading = true);
    final user = service.getCurrentUser();
    if (user == null) return;

    try {
      userTickets = await service.getUserTicketsByMatch(
        userId: user.id,
        matchId: widget.matchId,
      );

      otherTickets = await service.getOtherUsersTicketsByMatch(
        userId: user.id,
        matchId: widget.matchId,
      );
    } catch (e) {
      debugPrint(e.toString());
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Match #${widget.matchNumber} Tickets'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // User Tickets
                  const Text(
                    'Your Tickets',
                    style: TextStyle(color: Colors.amber, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (userTickets.isEmpty)
                    const Text('No tickets', style: TextStyle(color: Colors.white54))
                  else
                    ...userTickets.map((t) {
                      final nums = List<int>.from(t['numbers']);
                      return Card(
                        color: Colors.blueGrey[900],
                        child: ListTile(
                          title: Text(
                            'Match ${t['matches']['match_number']}',
                            style: const TextStyle(color: Colors.white),
                          ),
                          subtitle: Text(
                            nums.join(', '),
                            style: const TextStyle(color: Colors.amber),
                          ),
                        ),
                      );
                    }),

                  const SizedBox(height: 20),

                  // Other Users Tickets
                  const Text(
                    'Other Users Tickets',
                    style: TextStyle(color: Colors.orange, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (otherTickets.isEmpty)
                    const Text('No tickets yet', style: TextStyle(color: Colors.white54))
                  else
                    ...otherTickets.map((t) {
                      final nums = List<int>.from(t['numbers']);
                      return Card(
                        color: Colors.grey[800],
                        child: ListTile(
                          title: Text(
                            'Match ${t['matches']['match_number']}',
                            style: const TextStyle(color: Colors.white70),
                          ),
                          subtitle: Text(
                            nums.join(', '),
                            style: const TextStyle(color: Colors.amberAccent),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}
