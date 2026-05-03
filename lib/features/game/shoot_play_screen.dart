import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/audio/game_audio_manager.dart';
import '../../app/database/database_helper.dart';
import '../../app/database/player_progress.dart';
import '../../app/settings/app_settings.dart';
import '../../app/theme/app_colors.dart';

class ShootPlayScreen extends StatefulWidget {
  const ShootPlayScreen({super.key});

  @override
  State<ShootPlayScreen> createState() => _ShootPlayScreenState();
}

class _ShootEnemy {
  _ShootEnemy({required this.x, required this.y, required this.decimal, required this.toDecimal});

  double x;
  double y;
  final int decimal;
  final bool toDecimal;

  String get label => toDecimal ? decimal.toRadixString(2).padLeft(8, '0') : decimal.toString();
  String get answer => toDecimal ? decimal.toString() : decimal.toRadixString(2);
}

class _ShootBullet {
  _ShootBullet({required this.x, required this.y});

  double x;
  double y;
}

class _DecorationAsteroid {
  _DecorationAsteroid({required this.x, required this.y, required this.size, required this.value});

  double x;
  double y;
  final double size;
  final String value;
}

const double _targetSize = 60;

class _ShootPlayScreenState extends State<ShootPlayScreen> {
  static const int _maxLives = 3;
  static const double _bulletSpeed = 500;
  static const double _enemySpeedBase = 70;
  static const int _frameMs = 16;

  final _inputCtrl = TextEditingController();
  final _focusNode = FocusNode();
  final _random = Random();

  bool _audioStarted = false;
  AppSettings? _settings;

  Timer? _gameLoop;
  bool _isRunning = false;
  bool _gameOver = false;
  int _score = 0;
  int _lives = _maxLives;
  Color _feedbackColor = Colors.transparent;

  late _ShootEnemy _target;
  final List<_ShootBullet> _bullets = [];
  final List<_DecorationAsteroid> _decorators = [];

  double _screenWidth = 0;
  double _screenHeight = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_audioStarted) {
      _audioStarted = true;
      _settings = AppSettingsScope.of(context);
      _settings?.addListener(_onSettingsChanged);
      GameAudioManager.instance.play(_settings?.volume ?? 0);
    }
  }

  void _onSettingsChanged() {
    if (_settings == null) return;
    if (_settings!.musicEnabled && _settings!.volume > 0) {
      GameAudioManager.instance.play(_settings!.volume);
    } else {
      GameAudioManager.instance.stop();
    }
  }

  @override
  void initState() {
    super.initState();
    _generateTarget();
  }

  @override
  void dispose() {
    _settings?.removeListener(_onSettingsChanged);
    GameAudioManager.instance.stop();
    _gameLoop?.cancel();
    _inputCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _startGameLoop() {
    if (_isRunning || _gameOver) return;
    _isRunning = true;
    _gameLoop = Timer.periodic(const Duration(milliseconds: _frameMs), (_) {
      if (!mounted) return;
      _updateObjects();
    });
  }

  void _initializeField(Size size) {
    if (_screenWidth > 0 || _screenHeight > 0) return;
    _screenWidth = size.width;
    _screenHeight = size.height;
    _resetDecorators();
    _target.x = _random.nextDouble() * (_screenWidth - _targetSize - 40) + 20;
    _target.y = 40;
    _startGameLoop();
  }

  void _resetDecorators() {
    _decorators.clear();
    for (var i = 0; i < 6; i++) {
      _decorators.add(_createDecoration());
    }
  }

  _DecorationAsteroid _createDecoration() {
    final x = _random.nextDouble() * (_screenWidth - 50);
    final y = _random.nextDouble() * _screenHeight - _screenHeight;
    final size = 36 + _random.nextDouble() * 24;
    final value = _random.nextBool()
        ? _random.nextInt(256).toRadixString(2).padLeft(8, '0')
        : _random.nextInt(256).toString();
    return _DecorationAsteroid(x: x, y: y, size: size, value: value);
  }

  void _generateTarget() {
    final decimal = _random.nextInt(256);
    final toDecimal = _random.nextBool();
    _target = _ShootEnemy(x: 0, y: 40, decimal: decimal, toDecimal: toDecimal);
  }

  void _updateObjects() {
    final dt = _frameMs / 1000;
    final speed = _enemySpeedBase + _wave * 25;

    for (final bullet in List.of(_bullets)) {
      bullet.y -= _bulletSpeed * dt;
      if (bullet.y < -16) {
        _bullets.remove(bullet);
      }
    }

    for (final decorator in _decorators) {
      decorator.y += 35 * dt;
      if (decorator.y > _screenHeight) {
        decorator.x = _random.nextDouble() * (_screenWidth - decorator.size);
        decorator.y = -decorator.size;
      }
    }

    _target.y += speed * dt;
    if (_target.y > _screenHeight - 180) {
      _loseLife();
      _spawnNextTarget();
    }

    if (mounted) setState(() {});
  }

  int get _wave => (_score ~/ 100).clamp(0, 3) + 1;

  void _spawnNextTarget() {
    _generateTarget();
    _target.x = _random.nextDouble() * (_screenWidth - _targetSize - 40) + 20;
    _target.y = 40;
  }

  void _loseLife() {
    if (_lives <= 0) return;
    _lives -= 1;
    _feedbackColor = const Color(0x38FF3333);
    if (_lives == 0) {
      _endGame();
    }
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _feedbackColor = Colors.transparent);
    });
  }

  void _resetGame() {
    _gameLoop?.cancel();
    setState(() {
      _gameOver = false;
      _isRunning = false;
      _score = 0;
      _lives = _maxLives;
      _feedbackColor = Colors.transparent;
      _bullets.clear();
      _generateTarget();
      _target.x = _screenWidth > 0 ? _random.nextDouble() * (_screenWidth - _targetSize - 40) + 20 : 0;
      _target.y = 40;
      _inputCtrl.clear();
      _resetDecorators();
      _startGameLoop();
    });
  }

  void _endGame() {
    _gameLoop?.cancel();
    _gameOver = true;
    _focusNode.unfocus();
    _saveProgress();
    _showGameOverDialog();
  }

  void _onChanged(String value) {
    if (_gameOver) return;
    if (!_isRunning) _startGameLoop();
    if (value.trim() == _target.answer) {
      _submitAnswer(value.trim(), correct: true);
    }
  }

  void _onSubmitted(String value) {
    if (_gameOver) return;
    _submitAnswer(value.trim(), correct: value.trim() == _target.answer);
  }

  void _submitAnswer(String value, {required bool correct}) {
    if (_gameOver || value.isEmpty) {
      _inputCtrl.clear();
      return;
    }

    if (correct) {
      HapticFeedback.lightImpact();
      _score += 20 + _wave * 5;
      _feedbackColor = const Color(0x3300FF41);
      _bullets.add(_ShootBullet(x: _target.x + _targetSize / 2 - 3, y: _screenHeight - 160));
      _spawnNextTarget();
    } else {
      HapticFeedback.mediumImpact();
      _feedbackColor = const Color(0x4DFF3333);
      _loseLife();
    }

    Future.delayed(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _feedbackColor = Colors.transparent);
    });
    _inputCtrl.clear();
  }

  Future<void> _saveProgress() async {
    if (_score == 0) return;
    final existing = await DatabaseHelper.instance.getProgress('shoot_mode');
    if (existing == null || _score > existing.score) {
      await DatabaseHelper.instance.insertOrUpdateProgress(
        PlayerProgress(
          lessonId: 'shoot_mode',
          score: _score,
          isCompleted: true,
          updatedAt: DateTime.now(),
        ),
      );
    }
  }

  void _showGameOverDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: AppColors.darkSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _lives == 0 ? 'GAME OVER' : 'PAUSED',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppColors.white,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _DialogStat(label: 'Score', value: '$_score', color: AppColors.white),
                  _DialogStat(label: 'Wave', value: '$_wave', color: AppColors.yellow),
                  _DialogStat(label: 'Lives', value: '$_lives', color: const Color(0xFFFF3333)),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        Navigator.of(context).pop();
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: AppColors.white50),
                        ),
                      ),
                      child: const Text('BACK', style: TextStyle(color: AppColors.white)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        _resetGame();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.yellow,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('RETRY', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onBackPressed() {
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            _initializeField(Size(constraints.maxWidth, constraints.maxHeight));
            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _StarFieldPainter(),
                  ),
                ),
                ..._decorators.map((asteroid) => Positioned(
                      left: asteroid.x,
                      top: asteroid.y,
                      child: _AsteroidWidget(size: asteroid.size, label: asteroid.value),
                    )),
                Positioned(
                  left: _target.x,
                  top: _target.y,
                  child: _TargetWidget(label: _target.label),
                ),
                ..._bullets.map((bullet) => Positioned(
                      left: bullet.x,
                      top: bullet.y,
                      child: Container(
                        width: 6,
                        height: 16,
                        decoration: BoxDecoration(
                          color: AppColors.yellow,
                          borderRadius: BorderRadius.circular(3),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xCCF5DA7E),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                    )),
                Positioned(
                  left: _screenWidth / 2 - 34,
                  top: _screenHeight - 130,
                  child: const _ShipWidget(),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  top: 16,
                  child: _ShootHUD(
                    score: _score,
                    wave: _wave,
                    lives: _lives,
                    onBack: _onBackPressed,
                    onReset: _resetGame,
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      color: _feedbackColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: AppColors.darkSurface,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Target: ${_target.toDecimal ? 'BINARY → DECIMAL' : 'DECIMAL → BINARY'}',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: AppColors.white50,
                                        letterSpacing: 1.2,
                                      )),
                              const SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: Text(
                                      _target.label,
                                      style: const TextStyle(
                                        color: AppColors.white,
                                        fontSize: 24,
                                        fontFamily: 'monospace',
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    _target.toDecimal ? 'TYPE DECIMAL' : 'TYPE BINARY',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: AppColors.white50,
                                        ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _inputCtrl,
                                focusNode: _focusNode,
                                autocorrect: false,
                                enableSuggestions: false,
                                keyboardType: _target.toDecimal ? TextInputType.number : TextInputType.text,
                                inputFormatters: _target.toDecimal
                                    ? [FilteringTextInputFormatter.digitsOnly]
                                    : [FilteringTextInputFormatter.allow(RegExp('[01]'))],
                                onChanged: _onChanged,
                                onSubmitted: _onSubmitted,
                                style: const TextStyle(
                                  color: AppColors.white,
                                  fontSize: 18,
                                  fontFamily: 'monospace',
                                  letterSpacing: 1.6,
                                ),
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: Colors.white10,
                                  hintText: _target.toDecimal ? 'Enter decimal' : 'Enter binary',
                                  hintStyle: const TextStyle(color: Color(0x66FFFFFF)),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: const BorderSide(color: Colors.white24),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: const BorderSide(color: Colors.white12),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(color: AppColors.yellow),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Type the answer to shoot the rock. Wrong answers cost a life.',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppColors.white50,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ShootHUD extends StatelessWidget {
  const _ShootHUD({
    required this.score,
    required this.wave,
    required this.lives,
    required this.onBack,
    required this.onReset,
  });

  final int score;
  final int wave;
  final int lives;
  final VoidCallback onBack;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back, color: AppColors.white, size: 22),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _HudItem(label: 'SCORE', value: '$score'),
                _HudItem(label: 'WAVE', value: '$wave'),
                _HudItem(label: 'LIVES', value: '$lives'),
              ],
            ),
          ),
          IconButton(
            onPressed: onReset,
            icon: const Icon(Icons.refresh, color: AppColors.white, size: 22),
          ),
        ],
      ),
    );
  }
}

class _HudItem extends StatelessWidget {
  const _HudItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.white50, letterSpacing: 1.4)),
        const SizedBox(height: 2),
        Text(value, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.white, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

class _AsteroidWidget extends StatelessWidget {
  const _AsteroidWidget({required this.size, required this.label});

  final double size;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(size / 2),
        border: Border.all(color: Colors.white12, width: 1),
      ),
      padding: const EdgeInsets.all(6),
      child: Center(
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 9,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );
  }
}

class _TargetWidget extends StatelessWidget {
  const _TargetWidget({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _targetSize,
      height: _targetSize,
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(_targetSize / 2),
        border: Border.all(color: AppColors.yellow, width: 2),
        boxShadow: [
          const BoxShadow(color: Color(0x33F5DA7E), blurRadius: 14, spreadRadius: 2),
        ],
      ),
      child: Center(
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.white,
            fontSize: 12,
            fontFamily: 'monospace',
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class _ShipWidget extends StatelessWidget {
  const _ShipWidget();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 68,
      height: 80,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            bottom: 0,
            child: Container(
              width: 46,
              height: 20,
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          Positioned(
            bottom: 18,
            child: Container(
              width: 34,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.yellow,
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          Positioned(
            bottom: 40,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: AppColors.white,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: 6,
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: AppColors.darkSurface,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StarFieldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white10;
    final random = Random(42);
    for (var i = 0; i < 80; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final radius = random.nextDouble() * 2 + 1;
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DialogStat extends StatelessWidget {
  const _DialogStat({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: AppColors.white50, fontSize: 11)),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
        ),
      ],
    );
  }
}
