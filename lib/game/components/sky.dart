import 'dart:ui';

import 'package:flame/components.dart';
import '../flappy_game.dart';

class Sky extends SpriteComponent {
  Sky({required this.game})
      : super(
            priority: -100, paint: Paint()..filterQuality = FilterQuality.none);

  final FlappyGame game;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final image = game.images.fromCache('bg.png');
    final imageWidth = image.width.toDouble();
    final imageHeight = image.height.toDouble();
    final viewportAspect = game.size.x / game.size.y;
    final imageAspect = imageWidth / imageHeight;
    var sourcePosition = Vector2.zero();
    var sourceSize = Vector2(imageWidth, imageHeight);

    // Cover the viewport by cropping the source image instead of stretching it.
    if (imageAspect > viewportAspect) {
      sourceSize.x = imageHeight * viewportAspect;
      sourcePosition.x = (imageWidth - sourceSize.x) / 2;
    } else {
      sourceSize.y = imageWidth / viewportAspect;
      sourcePosition.y = (imageHeight - sourceSize.y) / 2;
    }
    sprite = Sprite(image, srcPosition: sourcePosition, srcSize: sourceSize);
    size = game.size;
  }
}
