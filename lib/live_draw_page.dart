import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class LiveDrawPage extends StatefulWidget {
  final int matchId;
  final int matchNumber;

  const LiveDrawPage({
    super.key,
    required this.matchId,
    required this.matchNumber,
  });

  @override
  State<LiveDrawPage> createState() => _LiveDrawPageState();
}

class _LiveDrawPageState extends State<LiveDrawPage>
    with TickerProviderStateMixin {
  final SupabaseService _service = SupabaseService();

  bool _isLoading = true;
  bool _isDrawStarted = false;
  bool _isDrawCompleted = false;
  bool _isDrawInProgress = false;

  List<int> _drawnNumbers = [];
  int? _currentNumber;
  Map<String, dynamic>? _winnerTicket;
  
  List<Map<String, dynamic>> _userTickets = [];

  // 👈 Scrollbar Error မတက်စေရန် ScrollController ထည့်သွင်းခြင်း
  final ScrollController _scrollController = ScrollController();

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  Timer? _pollingTimer;
  StreamSubscription? _matchSubscription;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _loadInitialData();
    _startPollingDraws();
    _listenToMatch();
  }

  @override
  void dispose() {
    _scrollController.dispose(); // 👈 Controller ကို dispose လုပ်ရန်
    _pulseController.dispose();
    _pollingTimer?.cancel();
    _matchSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      final match = await _service.getMatch(widget.matchId);
      if (match != null) {
        setState(() {
          _isDrawStarted = match['draw_started'] ?? false;
          _isDrawCompleted = match['draw_completed'] ?? false;
          _isDrawInProgress = _isDrawStarted && !_isDrawCompleted;
        });
      }
      
      _drawnNumbers = await _service.getDrawnNumbers(widget.matchId);
      if (_drawnNumbers.isNotEmpty) {
        _currentNumber = _drawnNumbers.last;
      }

      if (_isDrawCompleted) {
        final winner = await _service.getWinnerByMatch(widget.matchId);
        setState(() => _winnerTicket = winner);
      }

      final currentUser = _service.getCurrentUser();
      if (currentUser != null) {
        final tickets = await _service.getUserTicketsForMatch(currentUser.id, widget.matchId);
        setState(() {
          _userTickets = tickets;
        });
      }
    } catch (e) {
      debugPrint('Error loading initial data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _startPollingDraws() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      try {
        final match = await _service.getMatch(widget.matchId);
        if (match != null) {
          final completed = match['draw_completed'] ?? false;
          final started = match['draw_started'] ?? false;
          
          if (mounted) {
            setState(() {
              _isDrawStarted = started;
              _isDrawCompleted = completed;
              _isDrawInProgress = started && !completed;
            });
          }

          if (completed) {
            await _loadWinner();
            timer.cancel();
            return;
          }
        }

        final numbers = await _service.getDrawnNumbers(widget.matchId);
        if (mounted && numbers.length != _drawnNumbers.length) {
          setState(() {
            _drawnNumbers = numbers;
            if (numbers.isNotEmpty) {
              _currentNumber = numbers.last;
            }
          });
        }
      } catch (e) {
        debugPrint('Polling error: $e');
      }
    });
  }

  void _listenToMatch() {
    _matchSubscription = _service.client
        .from('matches')
        .stream(primaryKey: ['id'])
        .eq('id', widget.matchId)
        .listen((matches) async {
          if (matches.isEmpty) return;
          final match = matches.first;
          final completed = match['draw_completed'] ?? false;
          final started = match['draw_started'] ?? false;

          if (mounted) {
            setState(() {
              _isDrawStarted = started;
              _isDrawCompleted = completed;
              _isDrawInProgress = started && !completed;
            });
          }

          if (completed) {
            await _loadWinner();
            _pollingTimer?.cancel();
          }
        });
  }

  Future<void> _loadWinner() async {
    final winner = await _service.getWinnerByMatch(widget.matchId);
    if (mounted) {
      setState(() => _winnerTicket = winner);
    }
  }

  List<int> _parseNumbers(dynamic numbersData) {
    try {
      if (numbersData == null) return [];
      if (numbersData is List) {
        return List<int>.from(numbersData);
      } else if (numbersData is String) {
        return List<int>.from(jsonDecode(numbersData));
      }
    } catch (e) {
      debugPrint('Error parsing numbers: $e');
    }
    return [];
  }

  String _getUserName() {
    if (_winnerTicket == null) return 'Unknown';
    if (_winnerTicket!.containsKey('profiles') &&
        _winnerTicket!['profiles'] != null) {
      return _winnerTicket!['profiles']['name'] ?? 'Unknown';
    } else if (_winnerTicket!.containsKey('user_name')) {
      return _winnerTicket!['user_name'] ?? 'Unknown';
    }
    return 'Unknown';
  }

  List<int> _getWinningNumbers() {
    if (_winnerTicket == null) return [];
    if (_winnerTicket!.containsKey('ticket_numbers')) {
      return _parseNumbers(_winnerTicket!['ticket_numbers']);
    } else if (_winnerTicket!.containsKey('numbers')) {
      return _parseNumbers(_winnerTicket!['numbers']);
    }
    return [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A12),
      appBar: AppBar(
        title: Text('Match #${widget.matchNumber} LIVE'),
        backgroundColor: const Color(0xFF161625),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF2575FC)),
            )
          : _isDrawCompleted && _winnerTicket != null
          ? _buildWinnerView()
          : _buildLiveView(),
    );
  }

  Widget _buildLiveView() {
    return Column(
      children: [
        if (_isDrawInProgress)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            color: Colors.redAccent.withOpacity(0.1),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'LIVE DRAWING (Background Running)',
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          )
        else if (!_isDrawStarted)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              '⏳ ပွဲစရန် စောင့်ဆိုင်းနေပါသည်...',
              style: TextStyle(color: Colors.white38),
            ),
          ),

        Expanded(
          flex: 3,
          child: Center(
            child: _currentNumber != null && _isDrawInProgress
                ? AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (context, child) => Transform.scale(
                      scale: _pulseAnimation.value,
                      child: Container(
                        width: 150,
                        height: 150,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const RadialGradient(
                            colors: [Color(0xFFF7971E), Color(0xFFFFD200)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.orange.withOpacity(0.4),
                              blurRadius: 40,
                              spreadRadius: 10,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            '$_currentNumber',
                            style: const TextStyle(
                              fontSize: 70,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF4A00E0),
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                : const Icon(
                    Icons.motion_photos_on_outlined,
                    size: 80,
                    color: Colors.white10,
                  ),
          ),
        ),

        // User's Tickets Section with Horizontal Scrollbar & Controller
        if (_userTickets.isNotEmpty)
          Container(
            height: 120,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '🎟️ your tickets (သင့်ရဲ့ လက်မှတ်များ)',
                  style: TextStyle(color: Colors.amberAccent, fontSize: 12, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Scrollbar(
                    controller: _scrollController, // 👈 Scrollbar Controller ချိတ်ခြင်း
                    thumbVisibility: true,
                    radius: const Radius.circular(8),
                    child: ListView.builder(
                      controller: _scrollController, // 👈 ListView Controller ချိတ်ခြင်း
                      scrollDirection: Axis.horizontal,
                      itemCount: _userTickets.length,
                      itemBuilder: (context, index) {
                        final ticket = _userTickets[index];
                        final ticketNumbers = _parseNumbers(ticket['numbers']);

                        return Container(
                          margin: const EdgeInsets.only(right: 10, bottom: 6),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E1E2C),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.amber.withOpacity(0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Ticket #${ticket['id'].toString().substring(0, 5)}',
                                style: const TextStyle(color: Colors.white70, fontSize: 10),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: ticketNumbers.map((num) {
                                  final isDrawn = _drawnNumbers.contains(num);
                                  return Container(
                                    margin: const EdgeInsets.symmetric(horizontal: 2),
                                    width: 26,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      color: isDrawn ? Colors.greenAccent : Colors.white10,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        '$num',
                                        style: TextStyle(
                                          color: isDrawn ? Colors.black : Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: 10),

        Expanded(
          flex: 4,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Color(0xFF161625),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(40),
                topRight: Radius.circular(40),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'ထွက်ပြီးသားနံပါတ်များ',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${_drawnNumbers.length}/50',
                      style: const TextStyle(color: Colors.white54),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                Expanded(
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                        ),
                    itemCount: _drawnNumbers.length,
                    itemBuilder: (context, index) {
                      final number = _drawnNumbers[index];
                      return Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF2575FC).withOpacity(0.2),
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF2575FC)),
                        ),
                        child: Center(
                          child: Text(
                            '$number',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWinnerView() {
    final winningNumbers = _getWinningNumbers();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 40),
          const Icon(Icons.auto_awesome, color: Colors.amber, size: 50),
          const Text(
            'CONGRATULATIONS!',
            style: TextStyle(
              color: Colors.amber,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 30),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF11998e), Color(0xFF38ef7d)],
              ),
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: Colors.green.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 45,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  child: Text(
                    _getUserName().isNotEmpty ? _getUserName()[0] : 'W',
                    style: const TextStyle(
                      fontSize: 40,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                Text(
                  _getUserName(),
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const Text(
                  'ယခုပွဲစဉ်၏ အနိုင်ရရှိသူ',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
          const Text(
            'WINNING COMBINATION',
            style: TextStyle(
              color: Colors.white54,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 15,
            runSpacing: 15,
            children: winningNumbers
                .map(
                  (n) => Container(
                    width: 65,
                    height: 65,
                    decoration: const BoxDecoration(
                      color: Color(0xFF1E1E2C),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: Colors.black26, blurRadius: 10),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        '$n',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.amber,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 40),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white10,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            child: const Text('ပြန်ထွက်မည်'),
          ),
        ],
      ),
    );
  }
}