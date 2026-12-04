import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../screens/ember_quest.dart';

class Star extends SpriteAnimationComponent with HasGameReference<EmberQuestGame> {
  final Vector2 gridPosition;
  final double xOffset;


  Star({
    required this.gridPosition,
    required this.xOffset,
  }) : super(size: Vector2.all(64), anchor: Anchor.center);

  @override
  void onLoad(){
   animation = SpriteAnimation.fromFrameData(
    game.images.fromCache('star.png'),
    SpriteAnimationData.sequenced(
      amount: 4,
      stepTime: 0.70, 
      textureSize: Vector2.all(16),
      ),
      );
    // sprite = Sprite(starImage);
    position = Vector2(
      (gridPosition.x * size.x) + xOffset +(size.x / 2), game.size.y - (gridPosition.y * size.y) - (size.y / 2),
    );
    add(CircleHitbox(collisionType: CollisionType.passive));
 
  }


}