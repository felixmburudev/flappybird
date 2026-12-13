import 'package:flame/components.dart';
import 'package:flame/collisions.dart';
import 'package:flutter/material.dart';

import '../flappy_game.dart';

class Bird extends SpriteComponent with CollisionCallbacks {
  Bird({required this.game})
      : super(
          size: Vector2(42.5, 30),
          anchor: Anchor.center,
          paint: Paint()..filterQuality = FilterQuality.none,
        );

  final FlappyGame game;
  double _verticalSpeed = 0;
  static const double _gravity = 850;
  static const double _flapVelocity = -310;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    sprite = Sprite(game.images.fromCache('bird.png'));
    position = Vector2(game.size.x * 0.32, game.size.y * 0.42);
    add(CircleHitbox(
      radius: FlappyGame.birdRadius,
      position: Vector2(
        size.x / 2 - FlappyGame.birdRadius,
        size.y / 2 - FlappyGame.birdRadius,
      ),
      collisionType: CollisionType.active,
    ));
  }

  void flap() {
    _verticalSpeed = _flapVelocity;
    game.playFlapSound();
  }

  void startCrashFall() {
    _verticalSpeed = 650;
    angle = 0.8;
  }

  void reset() {
    position = Vector2(game.size.x * 0.32, game.size.y * 0.42);
    _verticalSpeed = 0;
    angle = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (game.state == GameState.crashing) {
      _verticalSpeed = (_verticalSpeed + 1400 * dt).clamp(650, 1100).toDouble();
      final groundContactY =
          game.size.y - FlappyGame.groundHeight - FlappyGame.birdRadius;
      position.y = (position.y + _verticalSpeed * dt)
          .clamp(0, groundContactY)
          .toDouble();
      angle = 0.8;
      if (position.y >= groundContactY) game.finishCrash();
      return;
    }
    if (game.state != GameState.playing) return;
    // Substep movement so a long frame cannot tunnel through a narrow pipe.
    var remaining = dt;
    const maxStep = 1 / 120;
    while (remaining > 0 && game.state == GameState.playing) {
      final step = remaining.clamp(0.0, maxStep).toDouble();
      remaining -= step;
      _verticalSpeed += _gravity * step;
      position.y += _verticalSpeed * step;
      if (game.touchesObstacle(position, FlappyGame.birdRadius)) {
        game.hitObstacle();
      }
    }
    angle = (_verticalSpeed / 650).clamp(-0.45, 0.8).toDouble();
  }

  @override
  void onCollisionStart(
      Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    game.hitObstacle();
  }
}
