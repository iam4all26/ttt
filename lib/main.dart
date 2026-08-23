import 'dart:math';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const TicTacToeApp());
}

class TicTacToeApp extends StatelessWidget {
  const TicTacToeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AppLifecycleReactor(
      child: MaterialApp(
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
      ),
    );
  }
}

/// Watches the app lifecycle (backgrounded / resumed / closed) and tells
/// the SoundService to pause, resume, or fully stop the background music
/// accordingly. Wrapping the whole MaterialApp keeps this alive across
/// every screen, regardless of navigation.
class AppLifecycleReactor extends StatefulWidget {
  final Widget child;
  const AppLifecycleReactor({super.key, required this.child});

  @override
  State<AppLifecycleReactor> createState() => _AppLifecycleReactorState();
}

class _AppLifecycleReactorState extends State<AppLifecycleReactor>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final sound = SoundService.instance;
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        sound.pauseMusicForBackground();
        break;
      case AppLifecycleState.resumed:
        sound.resumeMusicIfNeeded();
        break;
      case AppLifecycleState.detached:
        sound.stopMusicCompletely();
        break;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Singleton sound service: handles SFX + looping background music,
/// with mute state persisted across app restarts.
class SoundService {
  SoundService._internal();
  static final SoundService instance = SoundService._internal();

  final AudioPlayer _sfxPlayer = AudioPlayer();
  final AudioPlayer _musicPlayer = AudioPlayer();

  bool sfxEnabled = true;
  bool musicEnabled = true;
  bool _initialized = false;
  bool _musicStarted = false;

  Future<void> init() async {
    if (_initialized) return;
    final prefs = await SharedPreferences.getInstance();
    sfxEnabled = prefs.getBool('sfxEnabled') ?? true;
    musicEnabled = prefs.getBool('musicEnabled') ?? true;

    await _musicPlayer.setReleaseMode(ReleaseMode.loop);
    await _musicPlayer.setVolume(0.4);

    // Music holds normal audio focus (it's the "main" audio in the app).
    await _musicPlayer.setAudioContext(const AudioContext(
      android: AudioContextAndroid(
        isSpeakerphoneOn: false,
        stayAwake: false,
        contentType: AndroidContentType.music,
        usageType: AndroidUsageType.media,
        audioFocus: AndroidAudioFocus.gain,
      ),
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.playback,
        options: {AVAudioSessionOptions.mixWithOthers},
      ),
    ));

    // SFX must NOT request audio focus, or every tap/win sound will
    // silently pause the music at the OS level.
    await _sfxPlayer.setAudioContext(const AudioContext(
      android: AudioContextAndroid(
        isSpeakerphoneOn: false,
        stayAwake: false,
        contentType: AndroidContentType.sonification,
        usageType: AndroidUsageType.assistanceSonification,
        audioFocus: AndroidAudioFocus.none,
      ),
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.ambient,
        options: {AVAudioSessionOptions.mixWithOthers},
      ),
    ));

    _initialized = true;
  }

  Future<void> startMusicIfNeeded() async {
    if (_musicStarted) return;
    _musicStarted = true;
    if (musicEnabled) {
      await _musicPlayer.play(AssetSource('sounds/background_music.ogg'));
    }
  }

  Future<void> pauseMusicForBackground() async {
    if (_musicStarted) {
      await _musicPlayer.pause();
    }
  }

  Future<void> resumeMusicIfNeeded() async {
    if (musicEnabled && _musicStarted) {
      await _musicPlayer.resume();
    }
  }

  Future<void> stopMusicCompletely() async {
    await _musicPlayer.stop();
    _musicStarted = false;
  }

  Future<void> _playSfx(String fileName) async {
    if (!sfxEnabled) return;
    await _sfxPlayer.stop();
    await _sfxPlayer.play(AssetSource('sounds/$fileName'));
  }

  Future<void> playTap() => _playSfx('tap.wav');
  Future<void> playWin() => _playSfx('win.wav');
  Future<void> playDraw() => _playSfx('draw.wav');
  Future<void> playLose() => _playSfx('lose.wav');

  Future<void> setSfxEnabled(bool value) async {
    sfxEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sfxEnabled', value);
  }

  Future<void> setMusicEnabled(bool value) async {
    musicEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('musicEnabled', value);
    if (value) {
      if (!_musicStarted) {
        await startMusicIfNeeded();
      } else {
        await _musicPlayer.resume();
      }
    } else {
      await _musicPlayer.pause();
    }
  }
}

void showSettingsSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => const _SettingsSheet(),
  );
}

class _SettingsSheet extends StatefulWidget {
  const _SettingsSheet();

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  final sound = SoundService.instance;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Settings',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF7351FF),
            ),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text('Sound Effects'),
            value: sound.sfxEnabled,
            activeColor: const Color(0xFF7351FF),
            onChanged: (value) {
              setState(() => sound.sfxEnabled = value);
              sound.setSfxEnabled(value);
            },
          ),
          SwitchListTile(
            title: const Text('Background Music'),
            value: sound.musicEnabled,
            activeColor: const Color(0xFF7351FF),
            onChanged: (value) {
              setState(() => sound.musicEnabled = value);
              sound.setMusicEnabled(value);
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

enum GameMode { twoPlayer, vsAi }

enum Difficulty { easy, medium, hard, expert, unbeatable }

extension DifficultyInfo on Difficulty {
  String get label {
    switch (this) {
      case Difficulty.easy:
        return 'Easy';
      case Difficulty.medium:
        return 'Medium';
      case Difficulty.hard:
        return 'Hard';
      case Difficulty.expert:
        return 'Expert';
      case Difficulty.unbeatable:
        return 'Unbeatable';
    }
  }

  String get subtitle {
    switch (this) {
      case Difficulty.easy:
        return 'Mostly random moves';
      case Difficulty.medium:
        return 'Makes some mistakes';
      case Difficulty.hard:
        return 'Rarely slips up';
      case Difficulty.expert:
        return 'Very sharp play';
      case Difficulty.unbeatable:
        return 'Perfect play — can\'t lose';
    }
  }

  // Probability the AI picks a random move instead of the optimal one.
  double get randomMoveChance {
    switch (this) {
      case Difficulty.easy:
        return 0.75;
      case Difficulty.medium:
        return 0.5;
      case Difficulty.hard:
        return 0.25;
      case Difficulty.expert:
        return 0.1;
      case Difficulty.unbeatable:
        return 0.0;
    }
  }
}

class ModeSelectScreen extends StatefulWidget {
  const ModeSelectScreen({super.key});

  @override
  State<ModeSelectScreen> createState() => _ModeSelectScreenState();
}

class _ModeSelectScreenState extends State<ModeSelectScreen> {
  @override
  void initState() {
    super.initState();
    SoundService.instance.init().then((_) {
      SoundService.instance.startMusicIfNeeded();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F0FF),
      body: SafeArea(
        child: Stack(
          children: [
            Center(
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
                            builder: (_) => const GameScreen(
                              mode: GameMode.twoPlayer,
                            ),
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
                            builder: (_) => const DifficultySelectScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                onPressed: () => showSettingsSheet(context),
                icon: const Icon(Icons.settings, color: Color(0xFF7351FF)),
              ),
            ),
          ],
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

class DifficultySelectScreen extends StatelessWidget {
  const DifficultySelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F0FF),
      appBar: AppBar(
        title: const Text('Choose Difficulty'),
        backgroundColor: const Color(0xFF7351FF),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: Difficulty.values.map((d) {
            return Card(
              margin: const EdgeInsets.symmetric(vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 12),
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFF7351FF),
                  child: Text(
                    '${d.index + 1}',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
                title: Text(
                  d.label,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
                subtitle: Text(d.subtitle),
                trailing: const Icon(Icons.chevron_right,
                    color: Color(0xFF7351FF)),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => GameScreen(
                        mode: GameMode.vsAi,
                        difficulty: d,
                      ),
                    ),
                  );
                },
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class GameScreen extends StatefulWidget {
  final GameMode mode;
  final Difficulty? difficulty;

  const GameScreen({super.key, required this.mode, this.difficulty});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  List<String> board = List.filled(9, '');
  bool xTurn = true;
  String winner = '';
  List<int> winningLine = [];
  int scoreX = 0;
  int scoreO = 0;
  int scoreDraw = 0;
  bool aiThinking = false;
  final Random _random = Random();

  late final AnimationController _pulseController;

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

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _handleTap(int index) {
    if (board[index] != '' || winner != '' || aiThinking) return;
    if (isVsAi && !xTurn) return;

    SoundService.instance.playTap();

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
        final move = _chooseAiMove();
        if (move != -1) {
          board[move] = 'O';
          SoundService.instance.playTap();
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
      SoundService.instance.playWin();
    } else if (winner == 'O') {
      scoreO++;
      if (isVsAi) {
        SoundService.instance.playLose();
      } else {
        SoundService.instance.playWin();
      }
    } else {
      scoreDraw++;
      SoundService.instance.playDraw();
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

  int _chooseAiMove() {
    final difficulty = widget.difficulty ?? Difficulty.unbeatable;
    final availableMoves = [
      for (int i = 0; i < 9; i++)
        if (board[i] == '') i
    ];
    if (availableMoves.isEmpty) return -1;

    if (_random.nextDouble() < difficulty.randomMoveChance) {
      return availableMoves[_random.nextInt(availableMoves.length)];
    }
    return _bestMove();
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
        title: Text(
          isVsAi
              ? 'Tic Tac Toe - vs AI (${widget.difficulty?.label ?? ""})'
              : 'Tic Tac Toe',
        ),
        backgroundColor: const Color(0xFF7351FF),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () => showSettingsSheet(context),
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
          ),
          IconButton(
            onPressed: _resetAll,
            icon: const Icon(Icons.refresh),
            tooltip: 'Reset scores',
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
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
                            final isWinningCell = winningLine.contains(index);
                            return GestureDetector(
                              onTap: () => _handleTap(index),
                              child: AnimatedBuilder(
                                animation: _pulseController,
                                builder: (context, child) {
                                  final glow = isWinningCell
                                      ? _pulseController.value
                                      : 0.0;
                                  return Container(
                                    decoration: BoxDecoration(
                                      color: isWinningCell
                                          ? Color.lerp(
                                              const Color(0xFFF6C101)
                                                  .withValues(alpha: 0.3),
                                              const Color(0xFFF6C101)
                                                  .withValues(alpha: 0.75),
                                              glow,
                                            )
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(0xFF7351FF),
                                        width: 2,
                                      ),
                                      boxShadow: isWinningCell
                                          ? [
                                              BoxShadow(
                                                color: const Color(0xFFF6C101)
                                                    .withValues(
                                                        alpha: 0.5 * glow),
                                                blurRadius: 12 * glow,
                                                spreadRadius: 2 * glow,
                                              ),
                                            ]
                                          : [],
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
                                  );
                                },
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
                        child: const Text('New Round',
                            style: TextStyle(fontSize: 16)),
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
            if (winner != '')
              Positioned(
                top: 100,
                left: 0,
                right: 0,
                child: Center(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.elasticOut,
                    builder: (context, value, child) {
                      return Transform.scale(
                        scale: value,
                        child: Opacity(
                          opacity: value.clamp(0.0, 1.0),
                          child: child,
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 28, vertical: 14),
                      decoration: BoxDecoration(
                        color: winner == 'Draw'
                            ? Colors.grey.shade700
                            : const Color(0xFF7351FF),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            winner == 'Draw'
                                ? Icons.handshake
                                : Icons.emoji_events,
                            color: const Color(0xFFF6C101),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            _statusText(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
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
