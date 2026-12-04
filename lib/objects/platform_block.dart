import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../mundo/plano_mundo.dart';
import '../screens/ember_quest.dart';

/// Bloco de plataforma, parado no mundo. [coluna] é global
/// (`segmento * 10 + gridX`) e [linha] é o gridY.
class PlatformBlock extends SpriteComponent with HasGameReference<EmberQuestGame> {
  final int coluna;
  final int linha;

  PlatformBlock({
    required this.coluna,
    required this.linha,
  }) : super(size: Vector2.all(64), anchor: Anchor.bottomLeft);

  @override
  void onLoad(){
    sprite = Sprite(game.images.fromCache('block.png'));
    position = Vector2(
      PlanoMundo.xDaColuna(coluna),
      game.size.y - linha * size.y,
    );
    add(RectangleHitbox(collisionType: CollisionType.passive));
  }
}
