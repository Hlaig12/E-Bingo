import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class AdminDrawPage extends StatefulWidget {
  final int matchId;
  final int matchNumber;

  const AdminDrawPage({
    super.key,
    required this.matchId,
    required this.matchNumber,
  });

  @override
  State<AdminDrawPage> createState() => _AdminDrawPageState();
}

class _AdminDrawPageState extends State<AdminDrawPage>
    with TickerProviderStateMixin {
  final SupabaseService _service = SupabaseService();

  bool _isLoading = true;
  bool _isDrawStarted = false;
  bool _isDrawCompleted = false;

  List<Map<String, dynamic>> _allTickets = [];
  List<int> _drawnNumbers = [];
  int? _currentNumber;
  Map<String, dynamic>? _winnerTicket;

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
        });
      }

      _allTickets = await _service.getAllTicketsWithUser(widget.matchId);

      _drawnNumbers = await _service.getDrawnNumbers(widget.matchId);
      if (_drawnNumbers.isNotEmpty) {
        _currentNumber = _drawnNumbers.last;
      }

      if (_isDrawCompleted) {
        final winner = await _service.getWinnerByMatch(widget.matchId);
        setState(() => _winnerTicket = winner);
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
          if (completed && !_isDrawCompleted) {
            setState(() {
              _isDrawCompleted = true;
              _isDrawStarted = false;
            });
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

          if (mounted) {
            setState(() {
              _isDrawStarted = match['draw_started'] ?? false;
              _isDrawCompleted = completed;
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

  Future<void> _startDraw() async {
    if (_isDrawStarted) return;

    setState(() {
      _isDrawStarted = true;
      _isDrawCompleted = false;
      _drawnNumbers.clear();
      _winnerTicket = null;
    });

    try {
      await _service.startDraw(widget.matchId);
      await _service.client.functions.invoke('auto-draw', body: {'matchId': widget.matchId});

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Draw started! The system will continue drawing in the background.',
            ),
            backgroundColor: Color(0xFF00E676),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error starting auto draw: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error starting draw: $e'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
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
    if (_winnerTicket!.containsKey('users') && _winnerTicket!['users'] != null) {
      return _winnerTicket!['users']['name'] ?? 'Unknown';
    } else if (_winnerTicket!.containsKey('profiles') && _winnerTicket!['profiles'] != null) {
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
        title: Text(
          'Match #${widget.matchNumber} - Live Draw',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        backgroundColor: const Color(0xFF161625),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (!_isDrawStarted && !_isDrawCompleted)
            Container(
              margin: const EdgeInsets.only(right: 16),
              child: ElevatedButton.icon(
                onPressed: _startDraw,
                icon: const Icon(Icons.play_arrow_rounded, size: 16),
                label: const Text(
                  'Start Draw',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00E676),
                  foregroundColor: Colors.black,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          if (_isDrawCompleted)
            Container(
              margin: const EdgeInsets.only(right: 16),
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.visibility_rounded, size: 16),
                label: const Text(
                  'View Result',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2575FC),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF00E676)),
            )
          : _isDrawCompleted && _winnerTicket != null
              ? _buildWinnerView()
              : _buildDrawView(),
    );
  }

  Widget _buildDrawView() {
    return Column(
      children: [
        if (_isDrawStarted && !_isDrawCompleted)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: Colors.redAccent.withOpacity(0.15),
              border: Border(bottom: BorderSide(color: Colors.redAccent.withOpacity(0.3))),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.bolt, color: Colors.redAccent, size: 16),
                SizedBox(width: 6),
                Text(
                  'BACKGROUND LIVE DRAW IN PROGRESS',
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        
        Expanded(
          flex: 3,
          child: Center(
            child: _currentNumber != null && !_isDrawCompleted
                ? AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (context, child) => Transform.scale(
                      scale: _pulseAnimation.value,
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const RadialGradient(
                            colors: [Color(0xFFF7971E), Color(0xFFFFD200)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.orange.withOpacity(0.3),
                              blurRadius: 30,
                              spreadRadius: 8,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            '$_currentNumber',
                            style: const TextStyle(
                              fontSize: 60,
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

        Expanded(
          flex: 4,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Color(0xFF161625),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(32),
                topRight: Radius.circular(32),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black45,
                  blurRadius: 15,
                  offset: Offset(0, -5),
                ),
              ],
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
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '${_drawnNumbers.length}/50',
                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                Expanded(
                  child: GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                    ),
                    itemCount: _drawnNumbers.length,
                    itemBuilder: (context, index) {
                      final number = _drawnNumbers[index];
                      return Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF00E676).withOpacity(0.12),
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF00E676).withOpacity(0.4)),
                        ),
                        child: Center(
                          child: Text(
                            '$number',
                            style: const TextStyle(
                              color: Color(0xFF00E676),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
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
          const SizedBox(height: 20),
          const Icon(Icons.auto_awesome, color: Color(0xFF00E676), size: 48),
          const SizedBox(height: 10),
          const Text(
            'CONGRATULATIONS!',
            style: TextStyle(
              color: Color(0xFF00E676),
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 25),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF161625),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFF00E676).withOpacity(0.3)),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 15,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: const Color(0xFF00E676).withOpacity(0.15),
                  child: Text(
                    (_getUserName().isNotEmpty ? _getUserName()[0] : 'W').toUpperCase(),
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF00E676),
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                Text(
                  _getUserName(),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'ယခုပွဲစဉ်၏ အနိုင်ရရှိသူ',
                  style: TextStyle(color: Colors.white54, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          const Text(
            'WINNING COMBINATION',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: winningNumbers.map((n) {
              return Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFF161625),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF00E676), width: 1.5),
                ),
                child: Center(
                  child: Text(
                    '$n',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF00E676),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 35),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF161625),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: Colors.white.withOpacity(0.1)),
                ),
              ),
              child: const Text('ပြန်ထွက်မည်', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
