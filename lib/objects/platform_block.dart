import 'package:flame/components.dart';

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
    // Mesma célula que a física usa (game.mapa), sem hitbox: a colisão
    // com blocos é toda pela grade.
    final celula = game.mapa.caixaDaCelula(coluna, linha);
    position = Vector2(celula.x, celula.base);
  }
}
