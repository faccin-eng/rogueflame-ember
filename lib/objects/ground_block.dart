import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../mundo/plano_mundo.dart';
import '../screens/ember_quest.dart';

/// Bloco de chão, parado no mundo. [coluna] é global
/// (`segmento * 10 + gridX`) e [linha] é o gridY (0 = chão).
class GroundBlock extends SpriteComponent with HasGameReference<EmberQuestGame> {
  final int coluna;
  final int linha;

  GroundBlock({
    required this.coluna,
    required this.linha,
  }) : super(size: Vector2.all(64), anchor: Anchor.bottomLeft);

  @override
  void onLoad() {
    sprite = Sprite(game.images.fromCache('ground.png'));
    position = Vector2(
      PlanoMundo.xDaColuna(coluna),
      game.size.y - linha * size.y,
    );
    add(RectangleHitbox(collisionType: CollisionType.passive));
  }
}
