import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/supabase_service.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  final SupabaseService _service = SupabaseService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _notifications = [];

  @override
  void initState() {
    super.initState();
    _loadAndMarkAllAsRead(); // Page ဝင်တာနဲ့ Data ဆွဲထုတ်ပြီး အကုန် Read လုပ်မည်
    _subscribeToNotifications();
  }

  // ၁။ Data ဆွဲထုတ်မည် ပြီးလျှင် မဖတ်ရသေးသမျှကို အကုန် is_read: true ပြောင်းမည်
  Future<void> _loadAndMarkAllAsRead() async {
    final user = _service.getCurrentUser();
    if (user == null) return;

    try {
      final res = await _service.client
          .from('notifications')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _notifications = List<Map<String, dynamic>>.from(res);
          _isLoading = false;
        });

        // ဝင်လိုက်တာနဲ့ unread (is_read == false) ရှိမရှိ စစ်ပြီး Database မှာ အကုန် Read လုပ်မည်
        bool hasUnread = _notifications.any((item) => item['is_read'] == false);
        if (hasUnread) {
          await _markAllAsReadInDatabase(user.id);
        }
      }
    } catch (e) {
      debugPrint('Error loading notifications: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Database ထဲတွင် User ရဲ့ unread များကို အကုန် true ပြောင်းရန်
  Future<void> _markAllAsReadInDatabase(String userId) async {
    try {
      await _service.client
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', userId)
          .eq('is_read', false);

      // Local State ကိုပါ တစ်ခါတည်း အကုန် true ပြောင်းပေးမည် (Home Page က badge ချက်ချင်းပျောက်ရန်)
      if (mounted) {
        setState(() {
          for (var item in _notifications) {
            item['is_read'] = true;
          }
        });
      }
    } catch (e) {
      debugPrint('Error marking all as read: $e');
    }
  }

  void _subscribeToNotifications() {
    final user = _service.getCurrentUser();
    if (user == null) return;

    _service.client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', user.id)
        .listen((data) {
          if (mounted) {
            setState(() {
              _notifications = List<Map<String, dynamic>>.from(data);
              _notifications.sort((a, b) => DateTime.parse(b['created_at'])
                  .compareTo(DateTime.parse(a['created_at'])));
            });
          }
        });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070913),
      appBar: AppBar(
        title: const Text('Notifications', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0D1224),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E676)))
          : _notifications.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _notifications.length,
                  itemBuilder: (context, index) {
                    final item = _notifications[index];
                    
                    // Page ဝင်လိုက်တာနဲ့ အကုန် true ဖြစ်သွားပြီဖြစ်လို့ အားလုံးကို ဖတ်ပြီးသားပုံစံ (Read) နဲ့ပဲ ပြပါမယ်
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF11172A),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.notifications_none,
                            color: Colors.white54,
                          ),
                        ),
                        title: Text(
                          item['title'] ?? 'Notice',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.normal,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(item['message'] ?? '', style: const TextStyle(color: Colors.white70)),
                            const SizedBox(height: 6),
                            Text(
                              DateFormat('MMM dd, HH:mm').format(DateTime.parse(item['created_at']).toLocal()),
                              style: const TextStyle(color: Colors.white30, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_off_rounded, size: 64, color: Colors.white12),
          SizedBox(height: 16),
          Text('No notifications yet', style: TextStyle(color: Colors.white30)),
        ],
      ),
    );
  }
}