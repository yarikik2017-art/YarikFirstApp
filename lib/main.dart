import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const ElytraArcadeApp());
}

class ElytraArcadeApp extends StatelessWidget {
  const ElytraArcadeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Elytra Rush',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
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
  // Состояние игры: 0 - меню, 1 - игра, 2 - проигрыш
  int _gameState = 0;

  // Физика игрока (координаты от -1.0 до 1.0)
  double _playerY = 0.0;
  double _velocity = 0.0;
  final double _gravity = 0.0028;
  final double _jumpForce = -0.052;

  // Счёт и рекорды
  int _score = 0;
  int _bestScore = 0;

  // Выбор цвета скина
  int _selectedSkin = 0;
  final _skins = [
    {'name': 'Неон', 'color': const Color(0xFF00E5FF)},
    {'name': 'Огонь', 'color': const Color(0xFFFF6D00)},
    {'name': 'Лайм', 'color': const Color(0xFF76FF03)},
    {'name': 'Ультра', 'color': const Color(0xFFD500F9)},
  ];

  // Препятствия: x (позиция по горизонтали), gapY (центр проёма), passed (пройдено ли), hasGem (есть ли кристалл)
  var _obstacles = [
    {'x': 1.2, 'gapY': 0.0, 'passed': false, 'hasGem': true},
    {'x': 2.3, 'gapY': -0.25, 'passed': false, 'hasGem': false},
  ];

  // Звёзды на фоне
  var _stars = [
    {'x': -0.7, 'y': -0.6, 'size': 3.0},
    {'x': 0.2, 'y': -0.8, 'size': 2.0},
    {'x': 0.8, 'y': -0.3, 'size': 4.0},
    {'x': -0.4, 'y': 0.2, 'size': 2.5},
    {'x': 0.5, 'y': 0.5, 'size': 3.5},
    {'x': -0.8, 'y': 0.7, 'size': 2.0},
    {'x': 0.1, 'y': 0.85, 'size': 3.0},
  ];

  Timer? _gameLoop;
  final Random _random = Random();

  void _startGame() {
    HapticFeedback.mediumImpact();
    setState(() {
      _gameState = 1;
      _playerY = 0.0;
      _velocity = 0.0;
      _score = 0;
      _obstacles = [
        {'x': 1.2, 'gapY': 0.0, 'passed': false, 'hasGem': true},
        {'x': 2.3, 'gapY': -0.2, 'passed': false, 'hasGem': true},
      ];
    });

    _gameLoop?.cancel();
    _gameLoop = Timer.periodic(const Duration(milliseconds: 16), (_) {
      _updatePhysics();
    });
  }

  void _flap() {
    if (_gameState == 0) {
      _startGame();
      return;
    }
    if (_gameState == 2) return;

    HapticFeedback.lightImpact();
    setState(() {
      _velocity = _jumpForce;
    });
  }

  void _updatePhysics() {
    if (_gameState != 1) return;

    // Плавное ускорение игры с ростом очков
    final speed = 0.014 + (_score * 0.00025).clamp(0.0, 0.012);

    setState(() {
      // Движение игрока
      _velocity += _gravity;
      _playerY += _velocity;

      // Движение звёзд на фоне
      for (int i = 0; i < _stars.length; i++) {
        var starX = (_stars[i]['x'] as double) - speed * 0.25;
        if (starX < -1.1) {
          starX = 1.1;
        }
        _stars[i]['x'] = starX;
      }

      // Проверка вылета за верхнюю или нижнюю границу экрана
      if (_playerY > 0.92 || _playerY < -0.92) {
        _triggerGameOver();
        return;
      }

      // Движение препятствий и проверка столкновений
      const double gapHeight = 0.46; // Размер проёма
      const double obstacleWidth = 0.16;
      const double playerX = -0.55;
      const double playerRadius = 0.055;

      for (int i = 0; i < _obstacles.length; i++) {
        var obsX = (_obstacles[i]['x'] as double) - speed;
        final gapY = _obstacles[i]['gapY'] as double;
        final passed = _obstacles[i]['passed'] as bool;
        final hasGem = _obstacles[i]['hasGem'] as bool;

        // Если препятствие ушло за левый край — переставляем вправо
        if (obsX < -1.3) {
          obsX = 1.3;
          _obstacles[i]['gapY'] = (_random.nextDouble() * 0.9) - 0.45;
          _obstacles[i]['passed'] = false;
          _obstacles[i]['hasGem'] = _random.nextBool();
        }

        _obstacles[i]['x'] = obsX;

        // Подбор кристалла в центре проёма
        if (hasGem &&
            (obsX - playerX).abs() < 0.09 &&
            (_playerY - gapY).abs() < 0.09) {
          _obstacles[i]['hasGem'] = false;
          _score += 3;
          HapticFeedback.selectionClick();
        }

        // Начисление очка за пролёт
        if (!passed && obsX < playerX) {
          _obstacles[i]['passed'] = true;
          _score += 1;
        }

        // Проверка столкновения с верхней или нижней колонной
        final inHorizontalBounds =
            (obsX - obstacleWidth / 2) < (playerX + playerRadius) &&
                (obsX + obstacleWidth / 2) > (playerX - playerRadius);

        if (inHorizontalBounds) {
          final hitTop = (_playerY - playerRadius) < (gapY - gapHeight / 2);
          final hitBottom = (_playerY + playerRadius) > (gapY + gapHeight / 2);
          if (hitTop || hitBottom) {
            _triggerGameOver();
            return;
          }
        }
      }
    });
  }

  void _triggerGameOver() {
    _gameLoop?.cancel();
    HapticFeedback.heavyImpact();
    setState(() {
      _gameState = 2;
      if (_score > _bestScore) {
        _bestScore = _score;
      }
    });
  }

  @override
  void dispose() {
    _gameLoop?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = _skins[_selectedSkin]['color'] as Color;

    return GestureDetector(
      onTapDown: (_) => _flap(),
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0E1A),
        body: Stack(
          children: [
            // 1. Звёздное небо
            ..._stars.map((star) {
              return Align(
                alignment: Alignment(
                  star['x'] as double,
                  star['y'] as double,
                ),
                child: Container(
                  width: star['size'] as double,
                  height: star['size'] as double,
                  decoration: const BoxDecoration(
                    color: Colors.white38,
                    shape: BoxShape.circle,
                  ),
                ),
              );
            }),

            // 2. Препятствия и энерго-кристаллы
            ..._obstacles.map((obs) {
              final obsX = obs['x'] as double;
              final gapY = obs['gapY'] as double;
              final hasGem = obs['hasGem'] as bool;
              const double gapHeight = 0.46;

              return Stack(
                children: [
                  // Верхняя колонна
                  Align(
                    alignment: Alignment(obsX, -1.0),
                    child: FractionallySizedBox(
                      heightFactor: ((gapY - gapHeight / 2 + 1.0) / 2).clamp(0.05, 0.9),
                      child: Container(
                        width: 56,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.deepPurple.shade900,
                              activeColor.withOpacity(0.8),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(14),
                          ),
                          border: Border.all(color: activeColor, width: 2),
                        ),
                      ),
                    ),
                  ),
                  // Нижняя колонна
                  Align(
                    alignment: Alignment(obsX, 1.0),
                    child: FractionallySizedBox(
                      heightFactor: ((1.0 - (gapY + gapHeight / 2)) / 2).clamp(0.05, 0.9),
                      child: Container(
                        width: 56,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              activeColor.withOpacity(0.8),
                              Colors.deepPurple.shade900,
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(14),
                          ),
                          border: Border.all(color: activeColor, width: 2),
                        ),
                      ),
                    ),
                  ),
                  // Бонусный кристалл в центре проёма
                  if (hasGem)
                    Align(
                      alignment: Alignment(obsX, gapY),
                      child: Transform.rotate(
                        angle: pi / 4,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: Colors.amber,
                            borderRadius: BorderRadius.circular(4),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.amberAccent,
                                blurRadius: 12,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            }),

            // 3. Игрок (Элитры / Корабль)
            Align(
              alignment: Alignment(-0.55, _playerY),
              child: Transform.rotate(
                angle: (_velocity * 7).clamp(-0.6, 0.7),
                child: Container(
                  width: 44,
                  height: 30,
                  decoration: BoxDecoration(
                    color: activeColor,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(8),
                      right: Radius.circular(20),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: activeColor.withOpacity(0.8),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.double_arrow_rounded,
                    color: Colors.black,
                    size: 24,
                  ),
                ),
              ),
            ),

            // 4. Верхняя панель счёта
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'СЧЁТ: $_score',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'РЕКОРД: $_bestScore',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.amber,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 5. Стартовое меню
            if (_gameState == 0)
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF13192B).withOpacity(0.92),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: activeColor, width: 2),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.rocket_launch, size: 56, color: activeColor),
                      const SizedBox(height: 12),
                      const Text(
                        'ELYTRA RUSH',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Жми на экран, чтобы взлететь.\nСобирай кристаллы (+3 очка)!',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Выбери цвет элитр:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_skins.length, (index) {
                          final skinColor = _skins[index]['color'] as Color;
                          final isSelected = _selectedSkin == index;
                          return GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _selectedSkin = index;
                              });
                            },
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: skinColor,
                                shape: BoxShape.circle,
                                border: isSelected
                                    ? Border.all(color: Colors.white, width: 3)
                                    : null,
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _startGame,
                          style: FilledButton.styleFrom(
                            backgroundColor: activeColor,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text(
                            'ПОЛЕТЕЛИ!',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // 6. Экран проигрыша
            if (_gameState == 2)
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 28),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A0E17).withOpacity(0.95),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.redAccent, width: 2),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'КРУШЕНИЕ!',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: Colors.redAccent,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Набрано очков: $_score',
                        style: const TextStyle(fontSize: 20),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Лучший рекорд: $_bestScore',
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.amber,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _startGame,
                          style: FilledButton.styleFrom(
                            backgroundColor: activeColor,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: const Icon(Icons.refresh),
                          label: const Text(
                            'ЕЩЁ РАЗ',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
