import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const SnakeGameApp());
}

class SnakeGameApp extends StatelessWidget {
  const SnakeGameApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Snake Deluxe Multiplayer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF1E242B),
        fontFamily: 'Roboto',
      ),
      home: const SnakeGameScreen(),
    );
  }
}

enum Direction { up, down, left, right }
enum GameMode { solo, duo }
enum GameSpeed { lento, normal, rapido }
enum BoardSize { pequeno, medio, grande }

class SnakeGameScreen extends StatefulWidget {
  const SnakeGameScreen({super.key});

  @override
  State<SnakeGameScreen> createState() => _SnakeGameScreenState();
}

class _SnakeGameScreenState extends State<SnakeGameScreen> {
  // Configuração de Tamanho do Campo
  BoardSize selectedBoardSize = BoardSize.medio;

  int get rows {
    switch (selectedBoardSize) {
      case BoardSize.pequeno:
        return 16;
      case BoardSize.medio:
        return 24;
      case BoardSize.grande:
        return 32;
    }
  }

  int get cols => rows;

  // Jogador 1 (Azul Neônio / WASD)
  List<Point<int>> snake1 = [];
  Direction currentDir1 = Direction.right;
  Direction nextDir1 = Direction.right;
  int score1 = 0;
  int lives1 = 3;

  // Jogador 2 (Laranja Brilhante / Setas)
  List<Point<int>> snake2 = [];
  Direction currentDir2 = Direction.left;
  Direction nextDir2 = Direction.left;
  int score2 = 0;
  int lives2 = 3;

  // Comidas
  Point<int> apple = const Point(5, 5);
  Point<int>? goldenApple;
  Point<int>? rottenApple;
  int goldenTimer = 0;
  int rottenTimer = 0;

  // Controle de Jogo
  Timer? gameTimer;
  bool isPlaying = false;
  bool isPaused = false;
  bool isGameOver = false;
  bool isCountingDown = false;
  int countdownValue = 3;
  Timer? countdownTimer;
  String gameOverMessage = '';

  // Configurações
  GameMode gameMode = GameMode.solo;
  GameSpeed selectedSpeed = GameSpeed.normal;
  bool wallCollision = true;

  final FocusNode _focusNode = FocusNode();
  final Random _random = Random();

  @override
  void dispose() {
    gameTimer?.cancel();
    countdownTimer?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  int get _tickDuration {
    switch (selectedSpeed) {
      case GameSpeed.lento:
        return 190;
      case GameSpeed.normal:
        return 130;
      case GameSpeed.rapido:
        return 85;
    }
  }

  void _startCountdown() {
    gameTimer?.cancel();
    countdownTimer?.cancel();

    setState(() {
      isCountingDown = true;
      isPlaying = false;
      isPaused = false;
      isGameOver = false;
      countdownValue = 3;

      // Posicionamento Inicial bem separado
      final int midY = rows ~/ 2;
      
      // P1 começa na esquerda indo para a direita
      snake1 = [Point(4, midY), Point(3, midY), Point(2, midY)];
      currentDir1 = Direction.right;
      nextDir1 = Direction.right;
      score1 = 0;
      lives1 = 3;

      if (gameMode == GameMode.duo) {
        // P2 começa na direita indo para a esquerda (bem separado)
        snake2 = [Point(cols - 5, midY), Point(cols - 4, midY), Point(cols - 3, midY)];
        currentDir2 = Direction.left;
        nextDir2 = Direction.left;
        score2 = 0;
        lives2 = 3;
      } else {
        snake2 = [];
      }

      goldenApple = null;
      rottenApple = null;
      _spawnItems();
    });

    _focusNode.requestFocus();

    // Iniciar contagem regressiva de 1 em 1 segundo
    countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (countdownValue > 1) {
          countdownValue--;
        } else {
          timer.cancel();
          isCountingDown = false;
          isPlaying = true;
          _startTimer();
        }
      });
    });
  }

  void _startTimer() {
    gameTimer?.cancel();
    gameTimer = Timer.periodic(Duration(milliseconds: _tickDuration), (timer) {
      if (!isPaused && isPlaying && !isCountingDown) {
        _updateGame();
      }
    });
  }

  void _togglePause() {
    if (!isPlaying || isGameOver || isCountingDown) return;
    setState(() {
      isPaused = !isPaused;
    });
    if (!isPaused) _focusNode.requestFocus();
  }

  void _spawnItems() {
    while (true) {
      final newApple = Point(_random.nextInt(cols), _random.nextInt(rows));
      if (!snake1.contains(newApple) && !snake2.contains(newApple) && newApple != goldenApple && newApple != rottenApple) {
        apple = newApple;
        break;
      }
    }

    if (goldenApple == null && _random.nextDouble() < 0.20) {
      while (true) {
        final newG = Point(_random.nextInt(cols), _random.nextInt(rows));
        if (!snake1.contains(newG) && !snake2.contains(newG) && newG != apple && newG != rottenApple) {
          goldenApple = newG;
          goldenTimer = 45;
          break;
        }
      }
    }

    if (rottenApple == null && _random.nextDouble() < 0.25) {
      while (true) {
        final newR = Point(_random.nextInt(cols), _random.nextInt(rows));
        if (!snake1.contains(newR) && !snake2.contains(newR) && newR != apple && newR != goldenApple) {
          rottenApple = newR;
          rottenTimer = 40;
          break;
        }
      }
    }
  }

  Point<int> _moveHead(Point<int> head, Direction dir) {
    switch (dir) {
      case Direction.up:
        return Point(head.x, head.y - 1);
      case Direction.down:
        return Point(head.x, head.y + 1);
      case Direction.left:
        return Point(head.x - 1, head.y);
      case Direction.right:
        return Point(head.x + 1, head.y);
    }
  }

  void _updateGame() {
    setState(() {
      currentDir1 = nextDir1;
      if (gameMode == GameMode.duo) currentDir2 = nextDir2;

      Point<int> head1 = _moveHead(snake1.first, currentDir1);
      head1 = _handleWall(head1);

      Point<int>? head2;
      if (gameMode == GameMode.duo && snake2.isNotEmpty) {
        head2 = _moveHead(snake2.first, currentDir2);
        head2 = _handleWall(head2);
      }

      bool p1Grew = false;
      bool p2Grew = false;
      final int midY = rows ~/ 2;

      // Colisões P1
      if (_checkSelfCollision(head1, snake1) ||
          (wallCollision && _isOutOfBounds(head1)) ||
          snake1.contains(head2) ||
          (gameMode == GameMode.duo && snake2.contains(head1) && head1 == snake2.first)) {
        lives1--;
        HapticFeedback.heavyImpact();
        if (lives1 <= 0) {
          _triggerGameOver(gameMode == GameMode.duo ? 'JOGADOR 2 VENCEU!' : 'FIM DE JOGO!');
          return;
        } else {
          snake1 = [Point(4, midY), Point(3, midY), Point(2, midY)];
          currentDir1 = Direction.right;
          nextDir1 = Direction.right;
          return;
        }
      }

      // Colisões P2
      if (gameMode == GameMode.duo && head2 != null) {
        if (_checkSelfCollision(head2, snake2) ||
            (wallCollision && _isOutOfBounds(head2)) ||
            snake2.contains(head1)) {
          lives2--;
          HapticFeedback.heavyImpact();
          if (lives2 <= 0) {
            _triggerGameOver('JOGADOR 1 VENCEU!');
            return;
          } else {
            snake2 = [Point(cols - 5, midY), Point(cols - 4, midY), Point(cols - 3, midY)];
            currentDir2 = Direction.left;
            nextDir2 = Direction.left;
            return;
          }
        }
      }

      snake1.insert(0, head1);
      if (head2 != null) snake2.insert(0, head2);

      // Comidas P1
      if (head1 == apple) {
        score1 += 1;
        p1Grew = true;
        _spawnItems();
        HapticFeedback.lightImpact();
      } else if (goldenApple != null && head1 == goldenApple) {
        score1 += 5;
        p1Grew = true;
        goldenApple = null;
        _spawnItems();
        HapticFeedback.mediumImpact();
      } else if (rottenApple != null && head1 == rottenApple) {
        score1 = max(0, score1 - 2);
        lives1--;
        rottenApple = null;
        HapticFeedback.heavyImpact();
        if (lives1 <= 0) {
          _triggerGameOver(gameMode == GameMode.duo ? 'JOGADOR 2 VENCEU!' : 'FIM DE JOGO!');
          return;
        }
      }

      // Comidas P2
      if (gameMode == GameMode.duo && head2 != null) {
        if (head2 == apple) {
          score2 += 1;
          p2Grew = true;
          _spawnItems();
          HapticFeedback.lightImpact();
        } else if (goldenApple != null && head2 == goldenApple) {
          score2 += 5;
          p2Grew = true;
          goldenApple = null;
          _spawnItems();
          HapticFeedback.mediumImpact();
        } else if (rottenApple != null && head2 == rottenApple) {
          score2 = max(0, score2 - 2);
          lives2--;
          rottenApple = null;
          HapticFeedback.heavyImpact();
          if (lives2 <= 0) {
            _triggerGameOver('JOGADOR 1 VENCEU!');
            return;
          }
        }
      }

      if (!p1Grew) snake1.removeLast();
      if (head2 != null && !p2Grew) snake2.removeLast();

      if (goldenApple != null) {
        goldenTimer--;
        if (goldenTimer <= 0) goldenApple = null;
      }
      if (rottenApple != null) {
        rottenTimer--;
        if (rottenTimer <= 0) rottenApple = null;
      }
    });
  }

  bool _isOutOfBounds(Point<int> p) {
    return p.x < 0 || p.x >= cols || p.y < 0 || p.y >= rows;
  }

  Point<int> _handleWall(Point<int> p) {
    if (!wallCollision) {
      return Point((p.x + cols) % cols, (p.y + rows) % rows);
    }
    return p;
  }

  bool _checkSelfCollision(Point<int> head, List<Point<int>> snake) {
    for (int i = 1; i < snake.length; i++) {
      if (snake[i] == head) return true;
    }
    return false;
  }

  void _triggerGameOver(String message) {
    gameTimer?.cancel();
    setState(() {
      isGameOver = true;
      isPlaying = false;
      isCountingDown = false;
      gameOverMessage = message;
    });
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent) {
      final key = event.logicalKey;

      if (key == LogicalKeyboardKey.keyW && currentDir1 != Direction.down) nextDir1 = Direction.up;
      if (key == LogicalKeyboardKey.keyS && currentDir1 != Direction.up) nextDir1 = Direction.down;
      if (key == LogicalKeyboardKey.keyA && currentDir1 != Direction.right) nextDir1 = Direction.left;
      if (key == LogicalKeyboardKey.keyD && currentDir1 != Direction.left) nextDir1 = Direction.right;

      if (gameMode == GameMode.duo) {
        if (key == LogicalKeyboardKey.arrowUp && currentDir2 != Direction.down) nextDir2 = Direction.up;
        if (key == LogicalKeyboardKey.arrowDown && currentDir2 != Direction.up) nextDir2 = Direction.down;
        if (key == LogicalKeyboardKey.arrowLeft && currentDir2 != Direction.right) nextDir2 = Direction.left;
        if (key == LogicalKeyboardKey.arrowRight && currentDir2 != Direction.left) nextDir2 = Direction.right;
      }

      if (key == LogicalKeyboardKey.space) {
        if ((!isPlaying && !isCountingDown) || isGameOver) _startCountdown();
        else _togglePause();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: KeyboardListener(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                children: [
                  _buildHeader(),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFF3B444B), width: 4),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.6), blurRadius: 20, offset: const Offset(0, 10)),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Stack(
                              children: [
                                CustomPaint(
                                  size: Size.infinite,
                                  painter: DeluxeBoardPainter(
                                    rows: rows,
                                    cols: cols,
                                    snake1: snake1,
                                    snake2: snake2,
                                    apple: apple,
                                    goldenApple: goldenApple,
                                    rottenApple: rottenApple,
                                    goldenProgress: goldenTimer / 45,
                                    rottenProgress: rottenTimer / 40,
                                    dir1: currentDir1,
                                    dir2: currentDir2,
                                    isDuo: gameMode == GameMode.duo,
                                  ),
                                ),
                                if (isCountingDown) _buildCountdownOverlay(),
                                if ((!isPlaying && !isCountingDown) || isPaused) _buildOverlayMenu(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  _buildFooterInfo(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCountdownOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.5),
      child: Center(
        child: Text(
          '$countdownValue',
          style: const TextStyle(
            fontSize: 80,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            shadows: [
              Shadow(color: Colors.blueAccent, blurRadius: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        color: Color(0xFF14191F),
        border: Border(bottom: BorderSide(color: Color(0xFF2A3441), width: 2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: const Color(0xFF1E3A8A), borderRadius: BorderRadius.circular(8)),
                child: const Text('P1', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent)),
              ),
              const SizedBox(width: 8),
              Text('$score1', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(width: 12),
              Row(children: List.generate(3, (i) => Icon(Icons.favorite, size: 18, color: i < lives1 ? Colors.redAccent : Colors.white24))),
            ],
          ),
          if (gameMode == GameMode.duo)
            Row(
              children: [
                Row(children: List.generate(3, (i) => Icon(Icons.favorite, size: 18, color: i < lives2 ? Colors.redAccent : Colors.white24))),
                const SizedBox(width: 12),
                Text('$score2', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: const Color(0xFF7C2D12), borderRadius: BorderRadius.circular(8)),
                  child: const Text('P2', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orangeAccent)),
                ),
              ],
            ),
          IconButton(
            onPressed: isPlaying && !isCountingDown ? _togglePause : null,
            icon: Icon(isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded, color: Colors.white70),
            style: IconButton.styleFrom(backgroundColor: const Color(0xFF2A3441)),
          ),
        ],
      ),
    );
  }

  Widget _buildOverlayMenu() {
    return Container(
      color: Colors.black.withOpacity(0.8),
      child: Center(
        child: SingleChildScrollView(
          child: Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF1A2129),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF3B82F6), width: 2),
              boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.2), blurRadius: 20)],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isGameOver ? gameOverMessage : (isPaused ? 'JOGO PAUSADO' : 'SNAKE ARCADE'),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 1.5),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                if (!isPaused) ...[
                  SegmentedButton<GameMode>(
                    segments: const [
                      ButtonSegment(value: GameMode.solo, label: Text('1 Jogador')),
                      ButtonSegment(value: GameMode.duo, label: Text('2 Jogadores')),
                    ],
                    selected: {gameMode},
                    onSelectionChanged: (val) => setState(() => gameMode = val.first),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<BoardSize>(
                    segments: const [
                      ButtonSegment(value: BoardSize.pequeno, label: Text('Pequeno')),
                      ButtonSegment(value: BoardSize.medio, label: Text('Médio')),
                      ButtonSegment(value: BoardSize.grande, label: Text('Grande')),
                    ],
                    selected: {selectedBoardSize},
                    onSelectionChanged: (val) => setState(() => selectedBoardSize = val.first),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<GameSpeed>(
                    segments: const [
                      ButtonSegment(value: GameSpeed.lento, label: Text('Lento')),
                      ButtonSegment(value: GameSpeed.normal, label: Text('Normal')),
                      ButtonSegment(value: GameSpeed.rapido, label: Text('Rápido')),
                    ],
                    selected: {selectedSpeed},
                    onSelectionChanged: (val) => setState(() => selectedSpeed = val.first),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Atravessar Paredes', style: TextStyle(color: Colors.white70)),
                      const SizedBox(width: 8),
                      Switch(
                        value: !wallCollision,
                        activeColor: Colors.blueAccent,
                        onChanged: (val) => setState(() => wallCollision = !val),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: isPaused ? _togglePause : _startCountdown,
                  icon: Icon(isPaused ? Icons.play_arrow : Icons.sports_esports),
                  label: Text(isPaused ? 'Continuar' : 'Jogar Agora', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3B82F6),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooterInfo() {
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Text(
        gameMode == GameMode.duo
            ? '🔵 P1: W A S D  |  🟠 P2: SETAS'
            : 'CONTROLES: TECLAS W A S D OU SETAS',
        style: const TextStyle(color: Colors.white54, fontSize: 12, letterSpacing: 1),
      ),
    );
  }
}

class DeluxeBoardPainter extends CustomPainter {
  final int rows;
  final int cols;
  final List<Point<int>> snake1;
  final List<Point<int>> snake2;
  final Point<int> apple;
  final Point<int>? goldenApple;
  final Point<int>? rottenApple;
  final double goldenProgress;
  final double rottenProgress;
  final Direction dir1;
  final Direction dir2;
  final bool isDuo;

  DeluxeBoardPainter({
    required this.rows,
    required this.cols,
    required this.snake1,
    required this.snake2,
    required this.apple,
    this.goldenApple,
    this.rottenApple,
    required this.goldenProgress,
    required this.rottenProgress,
    required this.dir1,
    required this.dir2,
    required this.isDuo,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = size.width / cols;
    final cellH = size.height / rows;

    final tile1 = Paint()..color = const Color(0xFF161B22);
    final tile2 = Paint()..color = const Color(0xFF1C2128);

    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        canvas.drawRect(Rect.fromLTWH(c * cellW, r * cellH, cellW, cellH), (r + c) % 2 == 0 ? tile1 : tile2);
      }
    }

    _drawApple(canvas, apple, cellW, cellH, const Color(0xFFEF4444));
    if (goldenApple != null) _drawSpecialApple(canvas, goldenApple!, cellW, cellH, const Color(0xFFF59E0B), goldenProgress);
    if (rottenApple != null) _drawSpecialApple(canvas, rottenApple!, cellW, cellH, const Color(0xFF8B5CF6), rottenProgress);

    _drawSnake(canvas, snake1, const Color(0xFF60A5FA), const Color(0xFF2563EB), cellW, cellH, dir1);
    if (isDuo && snake2.isNotEmpty) {
      _drawSnake(canvas, snake2, const Color(0xFFFB923C), const Color(0xFFEA580C), cellW, cellH, dir2);
    }
  }

  void _drawApple(Canvas canvas, Point<int> pos, double w, double h, Color color) {
    final center = Offset(pos.x * w + w / 2, pos.y * h + h / 2);
    final radius = min(w, h) * 0.38;

    canvas.drawCircle(center.translate(0, 2), radius, Paint()..color = Colors.black.withOpacity(0.4));
    canvas.drawCircle(center, radius, Paint()..color = color);
    canvas.drawCircle(center.translate(-radius * 0.3, -radius * 0.3), radius * 0.25, Paint()..color = Colors.white.withOpacity(0.4));
  }

  void _drawSpecialApple(Canvas canvas, Point<int> pos, double w, double h, Color color, double progress) {
    _drawApple(canvas, pos, w, h, color);
    final center = Offset(pos.x * w + w / 2, pos.y * h + h / 2);
    final radius = min(w, h) * 0.45;

    final ringPaint = Paint()
      ..color = color.withOpacity(0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      2 * pi * progress,
      false,
      ringPaint,
    );
  }

  void _drawSnake(Canvas canvas, List<Point<int>> snake, Color headColor, Color tailColor, double w, double h, Direction dir) {
    for (int i = snake.length - 1; i >= 0; i--) {
      final seg = snake[i];
      final isHead = i == 0;
      final t = i / max(1, snake.length);
      final color = Color.lerp(headColor, tailColor, t)!;

      final rect = Rect.fromLTWH(seg.x * w + 1, seg.y * h + 1, w - 2, h - 2);
      final rrect = RRect.fromRectAndRadius(rect, Radius.circular(isHead ? w * 0.45 : w * 0.3));

      canvas.drawRRect(rrect, Paint()..color = color);

      if (isHead) {
        _drawEyes(canvas, rect, w, dir);
      }
    }
  }

  void _drawEyes(Canvas canvas, Rect headRect, double cellWidth, Direction direction) {
    if (cellWidth < 8) return;

    final whitePaint = Paint()..color = Colors.white;
    final pupilPaint = Paint()..color = Colors.black;

    final eyeRadius = cellWidth * 0.13;
    final pupilRadius = cellWidth * 0.06;

    Offset leftEye;
    Offset rightEye;
    Offset pupilOffset;

    switch (direction) {
      case Direction.up:
        leftEye = Offset(headRect.left + headRect.width * 0.28, headRect.top + headRect.height * 0.3);
        rightEye = Offset(headRect.right - headRect.width * 0.28, headRect.top + headRect.height * 0.3);
        pupilOffset = const Offset(0, -1);
        break;
      case Direction.down:
        leftEye = Offset(headRect.left + headRect.width * 0.28, headRect.bottom - headRect.height * 0.3);
        rightEye = Offset(headRect.right - headRect.width * 0.28, headRect.bottom - headRect.height * 0.3);
        pupilOffset = const Offset(0, 1);
        break;
      case Direction.left:
        leftEye = Offset(headRect.left + headRect.width * 0.3, headRect.top + headRect.height * 0.28);
        rightEye = Offset(headRect.left + headRect.width * 0.3, headRect.bottom - headRect.height * 0.28);
        pupilOffset = const Offset(-1, 0);
        break;
      case Direction.right:
        leftEye = Offset(headRect.right - headRect.width * 0.3, headRect.top + headRect.height * 0.28);
        rightEye = Offset(headRect.right - headRect.width * 0.3, headRect.bottom - headRect.height * 0.28);
        pupilOffset = const Offset(1, 0);
        break;
    }

    canvas.drawCircle(leftEye, eyeRadius, whitePaint);
    canvas.drawCircle(rightEye, eyeRadius, whitePaint);
    canvas.drawCircle(leftEye + pupilOffset, pupilRadius, pupilPaint);
    canvas.drawCircle(rightEye + pupilOffset, pupilRadius, pupilPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}