import 'dart:async';
import 'dart:math';

import 'package:flame_audio/flame_audio.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'components/bird.dart';
import 'components/column_pair.dart';
import 'components/ground.dart';
import 'components/sky.dart';

enum GameState { menu, ready, playing, paused, countdown, crashing, gameOver }

class FlappyGame extends FlameGame with HasCollisionDetection, TapCallbacks {
  FlappyGame({this.onStateChanged});

  final Random _random = Random();
  final ValueChanged<GameState>? onStateChanged;
  late Bird bird;
  late Ground ground;
  final List<ColumnPair> _pipes = [];
  GameState _state = GameState.menu;
  int score = 0;
  int bestScore = 0;
  double soundVolume = 0.7;
  bool soundEnabled = true;
  double _resumeSeconds = 0;
  int _lastResumeCount = 3;
  late AudioPool _flapSounds;
  late AudioPool _pointSounds;
  late AudioPool _gameOverSounds;
  final Set<StopFunction> _activeSoundStops = {};

  GameState get state => _state;
  int get resumeCountdown => _resumeSeconds.ceil().clamp(1, 3).toInt();

  static const double groundHeight = 56;
  static const double pipeWidth = 74;
  static const double pipeSpacing = 255;
  static const double birdRadius = 16;
  static const double pipeSpeed = 135;

  static final AudioContext _effectsContext = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.none,
    ),
  );

  @override
  Color backgroundColor() => const Color(0xFF78D5F5);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await images.loadAll([
      'bg.png',
      'bird.png',
      'bottom_piller.png',
      'top_piller.png',
    ]);
    await FlameAudio.audioCache.loadAll([
      'flappy-bird-wings_flapp_sound.mp3',
      'sfx_point.mp3',
      'game_over.mp3',
    ]);
    _flapSounds = await _createSoundPool(
      'flappy-bird-wings_flapp_sound.mp3',
      minPlayers: 6,
      maxPlayers: 12,
    );
    _pointSounds = await _createSoundPool(
      'sfx_point.mp3',
      minPlayers: 2,
      maxPlayers: 4,
    );
    _gameOverSounds = await _createSoundPool('game_over.mp3', maxPlayers: 1);
    add(Sky(game: this));
    ground = Ground(game: this);
    add(ground);
    bird = Bird(game: this);
    add(bird);
    _createPipes();
  }

  void _createPipes() {
    _pipes.clear();
    for (var i = 0; i < 3; i++) {
      final pipe = _newPipe(size.x + 100 + i * pipeSpacing);
      _pipes.add(pipe);
      add(pipe);
    }
  }

  ColumnPair _newPipe(double x) {
    final available = size.y - groundHeight;
    final maxGap = min(220.0, available * 0.38).toDouble();
    final minGap = min(180.0, maxGap).toDouble();
    final gap = minGap + _random.nextDouble() * (maxGap - minGap);
    final minCenter = gap / 2 + 45;
    final maxCenter = max(minCenter, available - gap / 2 - 45).toDouble();
    final center = minCenter + _random.nextDouble() * (maxCenter - minCenter);
    return ColumnPair(
      game: this,
      position: Vector2(x, 0),
      gapTop: center - gap / 2,
      gapHeight: gap,
    );
  }

  void onPipePassed(ColumnPair pipe) {
    if (state != GameState.playing || pipe.position.x >= -pipeWidth) return;
    final rightmost = _pipes.map((item) => item.position.x).reduce(max);
    final replacement = _newPipe(rightmost + pipeSpacing);
    pipe.resetAt(
      replacement.position.x,
      gapTop: replacement.gapTop,
      gapHeight: replacement.gapHeight,
    );
  }

  void scorePipe() {
    if (state != GameState.playing) return;
    score += 1;
    if (score > bestScore) bestScore = score;
    _playPool(_pointSounds);
    onStateChanged?.call(_state);
  }

  void playFlapSound() {
    // This is called from the same tap handler that applies the flap impulse.
    // Do not debounce: every accepted tap gets a sound, even during rapid input.
    _playPool(_flapSounds);
  }

  Future<AudioPool> _createSoundPool(
    String assetName, {
    int minPlayers = 1,
    required int maxPlayers,
  }) {
    return AudioPool.create(
      source: AssetSource(assetName),
      audioCache: FlameAudio.audioCache,
      audioContext: _effectsContext,
      minPlayers: minPlayers,
      maxPlayers: maxPlayers,
      playerMode: PlayerMode.lowLatency,
    );
  }

  void _playPool(AudioPool pool) {
    if (!soundEnabled || soundVolume <= 0) return;
    unawaited(_safePoolStart(pool));
  }

  Future<void> _safePoolStart(AudioPool pool) async {
    try {
      final stop = await pool.start(volume: soundVolume);
      final isGameOverCue = identical(pool, _gameOverSounds);
      if (!soundEnabled ||
          soundVolume <= 0 ||
          (!isGameOverCue &&
              (state == GameState.crashing ||
                  state == GameState.paused ||
                  state == GameState.countdown ||
                  state == GameState.gameOver ||
                  state == GameState.menu))) {
        await stop();
        return;
      }
      _activeSoundStops.add(stop);
      final duration = await pool.getDuration();
      await Future<void>.delayed(duration ?? const Duration(seconds: 2));
      // Low-latency AudioPool players do not auto-return on completion.
      // Releasing each voice keeps rapid flap bursts from exhausting the pool.
      await stop();
      _activeSoundStops.remove(stop);
    } catch (_) {
      // Audio should never interrupt the game loop if a platform audio backend
      // is unavailable.
    }
  }

  Future<void> _safeStopCue(StopFunction stop) async {
    try {
      await stop();
    } catch (_) {
      // Ignore audio backend shutdown errors.
    }
  }

  void _stopAllSounds() {
    for (final stop in _activeSoundStops.toList()) {
      unawaited(_safeStopCue(stop));
    }
    _activeSoundStops.clear();
  }

  void setSoundEnabled(bool enabled) {
    soundEnabled = enabled;
    if (!enabled) _stopAllSounds();
  }

  void _playGameOverSound() {
    if (!soundEnabled || soundVolume <= 0) return;
    _stopAllSounds();
    _playPool(_gameOverSounds);
  }

  @override
  void update(double dt) {
    if (state == GameState.paused) return;
    if (state == GameState.countdown) {
      _resumeSeconds = max(0, _resumeSeconds - dt);
      final nextCount = _resumeSeconds.ceil();
      if (nextCount > 0 && nextCount != _lastResumeCount) {
        _lastResumeCount = nextCount;
        onStateChanged?.call(state);
      }
      if (_resumeSeconds <= 0) _setState(GameState.playing);
      return;
    }
    super.update(dt);
  }

  void pauseGame() {
    if (state != GameState.playing) return;
    _stopAllSounds();
    _setState(GameState.paused);
  }

  void resumeGame() {
    if (state != GameState.paused) return;
    _resumeSeconds = 3;
    _lastResumeCount = 3;
    _setState(GameState.countdown);
  }

  void openGame() {
    score = 0;
    bird.reset();
    _resetPipes();
    _setState(GameState.ready);
  }

  void returnToMenu() {
    bird.reset();
    _resetPipes();
    _setState(GameState.menu);
  }

  void startPlaying() {
    _setState(GameState.playing);
    bird.flap();
  }

  @override
  void onTapDown(TapDownEvent event) {
    switch (state) {
      case GameState.menu:
        break;
      case GameState.ready:
        startPlaying();
        break;
      case GameState.playing:
        bird.flap();
        break;
      case GameState.gameOver:
        break;
      case GameState.paused:
      case GameState.countdown:
      case GameState.crashing:
        break;
    }
  }

  void hitObstacle() {
    if (state == GameState.playing) {
      bird.startCrashFall();
      _setState(GameState.crashing);
      _playGameOverSound();
    }
  }

  void finishCrash() {
    if (state == GameState.crashing) _setState(GameState.gameOver);
  }

  void retry() {
    score = 0;
    bird.reset();
    _resetPipes();
    startPlaying();
  }

  void _resetPipes() {
    for (var i = 0; i < _pipes.length; i++) {
      final replacement = _newPipe(size.x + 100 + i * pipeSpacing);
      _pipes[i].resetAt(replacement.position.x,
          gapTop: replacement.gapTop, gapHeight: replacement.gapHeight);
    }
  }

  bool touchesObstacle(Vector2 center, double radius) {
    final groundTop = size.y - groundHeight;
    if (center.y + radius >= groundTop) return true;

    for (final pipe in _pipes) {
      // The visible pipe lip extends five pixels on each side of the body.
      final left = pipe.position.x;
      final right = pipe.position.x + pipeWidth;
      if (_circleTouchesRect(center, radius, left, 0, right, pipe.gapTop) ||
          _circleTouchesRect(
            center,
            radius,
            left,
            pipe.gapTop + pipe.gapHeight,
            right,
            groundTop,
          )) {
        return true;
      }
    }
    return false;
  }

  bool _circleTouchesRect(
    Vector2 center,
    double radius,
    double left,
    double top,
    double right,
    double bottom,
  ) {
    if (right <= left || bottom <= top) return false;
    final nearestX = center.x.clamp(left, right).toDouble();
    final nearestY = center.y.clamp(top, bottom).toDouble();
    final dx = center.x - nearestX;
    final dy = center.y - nearestY;
    return dx * dx + dy * dy <= radius * radius;
  }

  void _setState(GameState next) {
    if (_state == next) return;
    _state = next;
    onStateChanged?.call(next);
  }
}
