// ignore_for_file: non_constant_identifier_names

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  final SupabaseClient client = Supabase.instance.client;

  // ================= AUTH =================

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    Map<String, dynamic>? extraData,
  }) async {
    return await client.auth.signUp(
      email: email,
      password: password,
      data: extraData,
    );
  }

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await client.auth.signOut();
  }

  User? getCurrentUser() => client.auth.currentUser;

  // ================= PROFILE =================

  Future<void> insertProfile(String userId, String name, String phone) async {
    await client.from('profiles').insert({
      'id': userId,
      'name': name,
      'phone': phone,
    });
  }

  Future<Map<String, dynamic>?> getProfile(String userId) async {
    return await client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
  }

  Future<void> updateProfile(String userId, String name, String phone) async {
    await client
        .from('profiles')
        .update({'name': name, 'phone': phone})
        .eq('id', userId);
  }

  Future<void> updatePassword(String newPassword) async {
    await client.auth.updateUser(
      UserAttributes(password: newPassword),
    );
  }

  Future<List<Map<String, dynamic>>> getAllProfiles() async {
    final response = await client
        .from('profiles')
        .select()
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  // ================= WALLET =================

  Future<void> createWallet(String userId) async {
    await client.from('wallets').insert({
      'user_id': userId,
      'balance': 0,
      'total_deposit': 0,
      'total_played': 0,
    });
  }

  Future<Map<String, dynamic>?> getWallet(String userId) async {
    return await client
        .from('wallets')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
  }

  // ================= DEPOSIT =================

  Future<void> createDepositRequest({
    required String userId,
    required int amount,
    required String paymentMethod,
    required String note,
    String status = 'pending',
  }) async {
    await client.from('deposit_requests').insert({
      'user_id': userId,
      'amount': amount,
      'payment_method': paymentMethod,
      'transaction_note': note,
      'status': status,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getDepositHistory(String userId) async {
    final res = await client
        .from('deposit_requests')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(res);
  }

  // ================= WITHDRAW =================

  Future<void> withdrawRequest({
    required String userId,
    required int amount,
    required String method,
    required String account,
    required int currentBalance,
  }) async {
    if (amount > currentBalance) {
      throw Exception("Balance not enough");
    }

    await client.from('wallets').update({
      'balance': currentBalance - amount,
    }).eq('user_id', userId);

    await client.from('withdraw_requests').insert({
      'user_id': userId,
      'amount': amount,
      'payment_method': method,
      'account_info': account,
      'status': 'pending',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getWithdrawHistory(String userId) async {
    final res = await client
        .from('withdraw_requests')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(res);
  }

  // ================= MATCHES & TICKETS =================

  Future<List<Map<String, dynamic>>> getAvailableMatches() async {
    final res = await client
        .from('matches')
        .select('id, match_number, max_tickets, tickets_sold, status, ticket_price')
        .eq('status', 'open')
        .order('match_number');

    return List<Map<String, dynamic>>.from(res);
  }

  Future<List<Map<String, dynamic>>> getAllMatchesAdmin() async {
    final res = await client
        .from('matches')
        .select()
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(res);
  }

  Future<List<Map<String, dynamic>>> getAllMatchesAdminFull() async {
    return await getAllMatchesAdmin();
  }

  Future<void> updateMatchStatus(int matchId, String status) async {
    await client
        .from('matches')
        .update({'status': status})
        .eq('id', matchId);
  }

  Future<void> createMatch({
    required int matchNumber,
    required int maxTickets,
    required int ticketPrice,
    required String adminId,
  }) async {
    await client.from('matches').insert({
      'match_number': matchNumber,
      'max_tickets': maxTickets,
      'ticket_price': ticketPrice,
      'tickets_sold': 0,
      'status': 'open',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<Map<String, dynamic>> buyTicketSafely({
    required String userId,
    required int matchId,
    required List<int> numbers,
    required int price,
  }) async {
    try {
      final response = await client.rpc('buy_ticket_safely', params: {
        'p_user_id': userId,
        'p_match_id': matchId,
        'p_numbers': numbers,
        'p_price': price,
      });

      return Map<String, dynamic>.from(response);
    } catch (e) {
      return {
        'success': false,
        'message': 'Transaction failed: $e',
      };
    }
  }

  Future<List<Map<String, dynamic>>> getUserTickets(String userId) async {
    final res = await client
        .from('tickets')
        .select('id, numbers, created_at, matches(match_number)')
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(res);
  }

  Future<List<Map<String, dynamic>>> getUserTicketsByMatch({
    required String userId,
    required int matchId,
  }) async {
    final res = await client
        .from('tickets')
        .select('*, matches(*)')
        .eq('user_id', userId)
        .eq('match_id', matchId);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<List<Map<String, dynamic>>> getOtherUsersTicketsByMatch({
    required String userId,
    required int matchId,
  }) async {
    final res = await client
        .from('tickets')
        .select('*, matches(*)')
        .neq('user_id', userId)
        .eq('match_id', matchId);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<List<Map<String, dynamic>>> getAllTicketsWithUser(int matchId) async {
    try {
      final response = await client
          .from('tickets')
          .select('''
            *,
            users:profiles!tickets_user_id_fkey (
              name,
              phone
            )
          ''')
          .eq('match_id', matchId);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      return [];
    }
  }

  // ================= DRAW & WINNERS =================

  Future<void> startAutoDraw(int matchId) async {
    await client.functions.invoke(
      'auto-draw',
      body: {'matchId': matchId},
      method: HttpMethod.post,
    );
  }

  Future<void> startDraw(int matchId) async {
    await client
        .from('matches')
        .update({'draw_started': true, 'status': 'live'})
        .eq('id', matchId);
  }

  Future<void> saveDrawnNumber(int matchId, int number) async {
    await client.from('draws').insert({
      'match_id': matchId,
      'number': number,
    });
  }

  Future<List<int>> getDrawnNumbers(int matchId) async {
    final response = await client
        .from('draws')
        .select('number')
        .eq('match_id', matchId)
        .order('created_at', ascending: true);
    return List<int>.from(response.map((e) => e['number']));
  }

  Future<Map<String, dynamic>?> getMatch(int matchId) async {
    return await client
        .from('matches')
        .select()
        .eq('id', matchId)
        .maybeSingle();
  }

  Future<void> closeMatchWithWinner({
    required int matchId,
    required String ticketId,
    required List<int> drawnNumbers,
  }) async {
    final ticket = await client
        .from('tickets')
        .select('user_id, numbers')
        .eq('id', ticketId)
        .single();

    final match = await client
        .from('matches')
        .select('match_number')
        .eq('id', matchId)
        .single();

    final profile = await client
        .from('profiles')
        .select('name, phone')
        .eq('id', ticket['user_id'])
        .single();

    await client.from('winners').insert({
      'match_id': matchId,
      'match_number': match['match_number'],
      'ticket_id': ticketId,
      'user_id': ticket['user_id'],
      'user_name': profile['name'] ?? 'Unknown',
      'ticket_numbers': ticket['numbers'],
      'drawn_numbers': drawnNumbers,
      'prize_amount': 0,
      'prize_paid': false,
      'created_at': DateTime.now().toIso8601String(),
    });

    await client.from('matches').update({
      'status': 'closed',
      'draw_completed': true,
      'completed_at': DateTime.now().toIso8601String(),
    }).eq('id', matchId);
  }

  Future<Map<String, dynamic>?> getWinnerByMatch(int matchId) async {
    return await client
        .from('winners')
        .select()
        .eq('match_id', matchId)
        .maybeSingle();
  }

  Future<List<Map<String, dynamic>>> getUserTicketsWithDetails(String userId) async {
    final response = await client
        .from('tickets')
        .select('''
          *,
          matches!inner (
            match_number,
            status
          ),
          winners!left (
            prize_amount,
            prize_paid,
            paid_at
          )
        ''')
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }



  // User ရဲ့ notifications များကို ယူရန်
Future<List<Map<String, dynamic>>> getUserNotifications(String userId) async {
  final res = await client
      .from('notifications')
      .select()
      .eq('user_id', userId)
      .order('created_at', ascending: false);
  return List<Map<String, dynamic>>.from(res);
}

// Notification ကို ဖတ်ပြီးပြီ (Read) ဟု အမှတ်အသားပြုရန်
Future<void> markNotificationAsRead(String notificationId) async {
  await client
      .from('notifications')
      .update({'is_read': true})
      .eq('id', notificationId);
}


// 🎟️ User တစ်ဦးချင်းစီ၏ သက်ဆိုင်ရာ Match အတွက် ဝယ်ထားသော Tickets များကို ဆွဲထုတ်ရန်
Future<List<Map<String, dynamic>>> getUserTicketsForMatch(String userId, int matchId) async {
  try {
    final response = await client
        .from('tickets')
        .select('*')
        .eq('user_id', userId)
        .eq('match_id', matchId);
    
    return List<Map<String, dynamic>>.from(response);
  } catch (e) {
    debugPrint('Error fetching user tickets for match: $e');
    return [];
  }
}


Future<void> callDrawNextNumber(int matchId) async {
  try {
    await client.rpc('draw_next_number', params: {'p_match_id': matchId});
  } catch (e) {
    debugPrint('Draw error: $e');
  }
}

}