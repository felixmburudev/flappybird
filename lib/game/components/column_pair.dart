import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/collisions.dart';
import 'dart:ui';

import '../flappy_game.dart';

class ColumnPair extends PositionComponent {
  ColumnPair({
    required this.game,
    required Vector2 position,
    required this.gapTop,
    required this.gapHeight,
  }) : super(position: position);

  final FlappyGame game;
  double gapTop;
  double gapHeight;
  bool _scored = false;
  static const double speed = FlappyGame.pipeSpeed;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _rebuildColumns();
  }

  void _rebuildColumns() {
    removeAll(children.whereType<PipeColumn>());
    final bottomY = gapTop + gapHeight;
    final bottomHeight =
        max(0.0, game.size.y - FlappyGame.groundHeight - bottomY).toDouble();
    add(PipeColumn(
      game: game,
      height: gapTop,
      isTop: true,
    ));
    add(PipeColumn(
      game: game,
      position: Vector2(0, bottomY),
      height: bottomHeight,
      isTop: false,
    ));
  }

  void resetAt(double x, {double? gapTop, double? gapHeight}) {
    position.x = x;
    _scored = false;
    if (gapTop != null) this.gapTop = gapTop;
    if (gapHeight != null) this.gapHeight = gapHeight;
    _rebuildColumns();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (game.state != GameState.playing) return;
    var remaining = dt;
    const maxStep = 1 / 120;
    while (remaining > 0 && game.state == GameState.playing) {
      final step = remaining.clamp(0.0, maxStep).toDouble();
      remaining -= step;
      position.x -= speed * step;
      if (game.touchesObstacle(
        game.bird.position,
        FlappyGame.birdRadius,
      )) {
        game.hitObstacle();
      }
    }
    if (!_scored && position.x + FlappyGame.pipeWidth < game.bird.position.x) {
      _scored = true;
      game.scorePipe();
    }
    game.onPipePassed(this);
  }
}

class PipeColumn extends SpriteComponent with CollisionCallbacks {
  PipeColumn({
    required this.game,
    required double height,
    required this.isTop,
    Vector2? position,
  }) : super(
          position: position ?? Vector2.zero(),
          size: Vector2(FlappyGame.pipeWidth, height),
          paint: Paint()..filterQuality = FilterQuality.none,
        );

  final FlappyGame game;
  final bool isTop;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    sprite = Sprite(game.images.fromCache(
      isTop ? 'top_piller.png' : 'bottom_piller.png',
    ));
    add(RectangleHitbox());
  }
}
