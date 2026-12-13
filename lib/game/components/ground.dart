import 'package:flame/components.dart';
import 'package:flame/collisions.dart';
import 'package:flutter/material.dart';

import '../flappy_game.dart';

class Ground extends PositionComponent with CollisionCallbacks {
  Ground({required this.game}) : super(priority: 10);

  final FlappyGame game;
  double _offset = 0;
  final Paint _grass = Paint()..color = const Color(0xFFB7E36A);
  final Paint _earth = Paint()..color = const Color(0xFFD9B56D);
  final Paint _stripe = Paint()..color = const Color(0xFFAD884B);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    size = Vector2(game.size.x, FlappyGame.groundHeight);
    position = Vector2(0, game.size.y - size.y);
    add(RectangleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (game.state == GameState.playing) _offset = (_offset + 100 * dt) % 32;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, 12), _grass);
    canvas.drawRect(Rect.fromLTWH(0, 12, size.x, size.y - 12), _earth);
    for (var x = -_offset; x < size.x + 32; x += 32) {
      canvas.drawRect(Rect.fromLTWH(x, 20, 16, 4), _stripe);
    }
  }

  @override
  void onCollisionStart(
      Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    if (identical(other, game.bird)) game.hitObstacle();
  }
}
