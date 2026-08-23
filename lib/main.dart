import 'package:flutter/material.dart';

void main() {
  runApp(const TicTacToeApp());
}

class TicTacToeApp extends StatelessWidget {
  const TicTacToeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tic Tac Toe',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7351FF),
          primary: const Color(0xFF7351FF),
          secondary: const Color(0xFFF6C101),
        ),
        useMaterial3: true,
      ),
      home: const GameScreen(),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  List<String> board = List.filled(9, '');
  bool xTurn = true;
  String winner = '';
  List<int> winningLine = [];
  int scoreX = 0;
  int scoreO = 0;
  int scoreDraw = 0;

  static const List<List<int>> winPatterns = [
    [0, 1, 2],
    [3, 4, 5],
    [6, 7, 8],
    [0, 3, 6],
    [1, 4, 7],
    [2, 5, 8],
    [0, 4, 8],
    [2, 4, 6],
  ];

  void _handleTap(int index) {
    if (board[index] != '' || winner != '') return;

    setState(() {
      board[index] = xTurn ? 'X' : 'O';
      final result = _checkWinner();
      if (result != null) {
        winner = result;
        if (winner == 'X') {
          scoreX++;
        } else if (winner == 'O') {
          scoreO++;
        } else {
          scoreDraw++;
        }
      } else {
        xTurn = !xTurn;
      }
    });
  }

  String? _checkWinner() {
    for (final pattern in winPatterns) {
      final a = board[pattern[0]];
      final b = board[pattern[1]];
      final c = board[pattern[2]];
      if (a != '' && a == b && b == c) {
        winningLine = pattern;
        return a;
      }
    }
    if (!board.contains('')) {
      return 'Draw';
    }
    return null;
  }

  void _resetBoard() {
    setState(() {
      board = List.filled(9, '');
      winner = '';
      winningLine = [];
      xTurn = true;
    });
  }

  void _resetAll() {
    setState(() {
      board = List.filled(9, '');
      winner = '';
      winningLine = [];
      xTurn = true;
      scoreX = 0;
      scoreO = 0;
      scoreDraw = 0;
    });
  }

  Color _cellColor(int index) {
    if (winningLine.contains(index)) {
      return const Color(0xFFF6C101).withValues(alpha: 0.35);
    }
    return Colors.white;
  }

  String _statusText() {
    if (winner == 'Draw') return "It's a draw!";
    if (winner != '') return '$winner wins!';
    return "${xTurn ? 'X' : 'O'}'s turn";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F0FF),
      appBar: AppBar(
        title: const Text('Tic Tac Toe'),
        backgroundColor: const Color(0xFF7351FF),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _resetAll,
            icon: const Icon(Icons.refresh),
            tooltip: 'Reset scores',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 16),
            _ScoreBoard(scoreX: scoreX, scoreO: scoreO, scoreDraw: scoreDraw),
            const SizedBox(height: 16),
            Text(
              _statusText(),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF7351FF),
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: 9,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemBuilder: (context, index) {
                        return GestureDetector(
                          onTap: () => _handleTap(index),
                          child: Container(
                            decoration: BoxDecoration(
                              color: _cellColor(index),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFF7351FF),
                                width: 2,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                board[index],
                                style: TextStyle(
                                  fontSize: 48,
                                  fontWeight: FontWeight.bold,
                                  color: board[index] == 'X'
                                      ? const Color(0xFF7351FF)
                                      : const Color(0xFFB8860B),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 24.0),
              child: ElevatedButton(
                onPressed: _resetBoard,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7351FF),
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('New Round', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreBoard extends StatelessWidget {
  final int scoreX;
  final int scoreO;
  final int scoreDraw;

  const _ScoreBoard({
    required this.scoreX,
    required this.scoreO,
    required this.scoreDraw,
  });

  Widget _scoreCard(String label, int value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            '$value',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _scoreCard('X', scoreX, const Color(0xFF7351FF)),
        _scoreCard('Draw', scoreDraw, Colors.grey),
        _scoreCard('O', scoreO, const Color(0xFFF6C101)),
      ],
    );
  }
}
