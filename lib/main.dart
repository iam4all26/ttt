import 'dart:math';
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
      home: const ModeSelectScreen(),
    );
  }
}

enum GameMode { twoPlayer, vsAi }

class ModeSelectScreen extends StatelessWidget {
  const ModeSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F0FF),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.grid_3x3,
                  size: 96,
                  color: Color(0xFF7351FF),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Tic Tac Toe',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF7351FF),
                  ),
                ),
                const SizedBox(height: 48),
                _ModeButton(
                  label: '2 Players',
                  icon: Icons.people_alt,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const GameScreen(mode: GameMode.twoPlayer),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                _ModeButton(
                  label: 'vs AI',
                  icon: Icons.smart_toy,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const GameScreen(mode: GameMode.vsAi),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _ModeButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon),
        label: Text(label, style: const TextStyle(fontSize: 18)),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF7351FF),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

class GameScreen extends StatefulWidget {
  final GameMode mode;

  const GameScreen({super.key, required this.mode});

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
  bool aiThinking = false;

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

  bool get isVsAi => widget.mode == GameMode.vsAi;

  void _handleTap(int index) {
    if (board[index] != '' || winner != '' || aiThinking) return;
    if (isVsAi && !xTurn) return;

    setState(() {
      board[index] = xTurn ? 'X' : 'O';
      final result = _checkWinner();
      if (result != null) {
        _applyResult(result);
      } else {
        xTurn = !xTurn;
        if (isVsAi && !xTurn) {
          _triggerAiMove();
        }
      }
    });
  }

  void _triggerAiMove() {
    aiThinking = true;
    Future.delayed(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      setState(() {
        final move = _bestMove();
        if (move != -1) {
          board[move] = 'O';
          final result = _checkWinner();
          if (result != null) {
            _applyResult(result);
          } else {
            xTurn = true;
          }
        }
        aiThinking = false;
      });
    });
  }

  void _applyResult(String result) {
    winner = result;
    if (winner == 'X') {
      scoreX++;
    } else if (winner == 'O') {
      scoreO++;
    } else {
      scoreDraw++;
    }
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

  // Minimax with alpha-beta pruning: AI is 'O' (maximizing), player is 'X' (minimizing).
  int _bestMove() {
    int bestScore = -1000;
    int move = -1;
    for (int i = 0; i < 9; i++) {
      if (board[i] == '') {
        board[i] = 'O';
        final score = _minimax(board, 0, false, -1000, 1000);
        board[i] = '';
        if (score > bestScore) {
          bestScore = score;
          move = i;
        }
      }
    }
    return move;
  }

  int _minimax(
    List<String> b,
    int depth,
    bool isMaximizing,
    int alpha,
    int beta,
  ) {
    final result = _evaluate(b);
    if (result != null) {
      if (result == 'O') return 10 - depth;
      if (result == 'X') return depth - 10;
      return 0;
    }

    if (isMaximizing) {
      int best = -1000;
      for (int i = 0; i < 9; i++) {
        if (b[i] == '') {
          b[i] = 'O';
          best = max(best, _minimax(b, depth + 1, false, alpha, beta));
          b[i] = '';
          alpha = max(alpha, best);
          if (beta <= alpha) break;
        }
      }
      return best;
    } else {
      int best = 1000;
      for (int i = 0; i < 9; i++) {
        if (b[i] == '') {
          b[i] = 'X';
          best = min(best, _minimax(b, depth + 1, true, alpha, beta));
          b[i] = '';
          beta = min(beta, best);
          if (beta <= alpha) break;
        }
      }
      return best;
    }
  }

  String? _evaluate(List<String> b) {
    for (final pattern in winPatterns) {
      final a = b[pattern[0]];
      final b1 = b[pattern[1]];
      final c = b[pattern[2]];
      if (a != '' && a == b1 && b1 == c) {
        return a;
      }
    }
    if (!b.contains('')) return 'Draw';
    return null;
  }

  void _resetBoard() {
    setState(() {
      board = List.filled(9, '');
      winner = '';
      winningLine = [];
      xTurn = true;
      aiThinking = false;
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
      aiThinking = false;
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
    if (winner != '') {
      if (isVsAi) {
        return winner == 'X' ? 'You win!' : 'AI wins!';
      }
      return '$winner wins!';
    }
    if (aiThinking) return 'AI is thinking...';
    if (isVsAi) return xTurn ? 'Your turn' : "AI's turn";
    return "${xTurn ? 'X' : 'O'}'s turn";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F0FF),
      appBar: AppBar(
        title: Text(isVsAi ? 'Tic Tac Toe - vs AI' : 'Tic Tac Toe'),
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
            _ScoreBoard(
              scoreX: scoreX,
              scoreO: scoreO,
              scoreDraw: scoreDraw,
              xLabel: isVsAi ? 'You' : 'X',
              oLabel: isVsAi ? 'AI' : 'O',
            ),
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
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: _resetBoard,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7351FF),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child:
                        const Text('New Round', style: TextStyle(fontSize: 16)),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF7351FF),
                      side: const BorderSide(color: Color(0xFF7351FF)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Change Mode',
                        style: TextStyle(fontSize: 16)),
                  ),
                ],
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
  final String xLabel;
  final String oLabel;

  const _ScoreBoard({
    required this.scoreX,
    required this.scoreO,
    required this.scoreDraw,
    required this.xLabel,
    required this.oLabel,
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
        _scoreCard(xLabel, scoreX, const Color(0xFF7351FF)),
        _scoreCard('Draw', scoreDraw, Colors.grey),
        _scoreCard(oLabel, scoreO, const Color(0xFFF6C101)),
      ],
    );
  }
}
