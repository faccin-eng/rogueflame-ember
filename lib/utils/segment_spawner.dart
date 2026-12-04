import 'dart:math';

import 'package:flame/components.dart' hide Block;

import '../actors/ember.dart';
import '../actors/frog_boss.dart';
import '../actors/water_enemy.dart';
import '../mundo/plano_mundo.dart';
import '../objects/ground_block.dart';
import '../objects/platform_block.dart';
import '../objects/river.dart';
import '../objects/star.dart';
import '../objects/sword.dart';
import '../overlays/boss_health_bar.dart';
import '../screens/ember_quest.dart';
import 'segment_manager.dart';

final Random _sorteio = Random();

/// Único lugar que cria e remove os objetos do mundo estático.
extension SpawnDeSegmentos on EmberQuestGame {
  /// Coloca os primeiros segmentos em ordem (0, 1, 2…) e completa o que
  /// faltar para cobrir a tela.
  void carregarSegmentosIniciais() {
    final iniciais = PlanoMundo.segmentosIniciais(size.x, segments.length);
    for (var i = 0; i < iniciais; i++) {
      colocarSegmento(segments[i]);
    }
    garantirSegmentos();
  }

  /// Coloca segmentos até cobrir a borda direita visível mais um segmento.
  void garantirSegmentos() {
    while (PlanoMundo.precisaDeSegmento(bordaDireitaVisivel, proximoSegmento)) {
      final conteudo = PlanoMundo.escolherConteudo(
        segmentosCarregados: segmentsLoaded,
        chefeCarregado: bossSegmentLoaded,
        quantidade: segments.length,
        sorteio: _sorteio,
      );
      if (conteudo == PlanoMundo.arenaDoChefe) {
        bossSegmentLoaded = true;
        colocarSegmento(segmentBoss, contaSegmento: false);
      } else {
        colocarSegmento(segments[conteudo]);
      }
    }
  }

  /// Coloca [blocos] na posição [proximoSegmento] e avança o contador.
  void colocarSegmento(List<Block> blocos, {bool contaSegmento = true}) {
    final indice = proximoSegmento;
    proximoSegmento++;
    if (contaSegmento) segmentsLoaded++;
    for (final block in blocos) {
      _adicionarObjeto(block, indice);
    }
  }

  void _adicionarObjeto(Block block, int indice) {
    final grid = block.gridPosition;
    final xOffset = PlanoMundo.inicioSegmento(indice);
    switch (block.blockType) {
      case GroundBlock:
      case PlatformBlock:
        _adicionarBloco(
          block.blockType,
          PlanoMundo.coluna(indice, grid.x.toInt()),
          grid.y.toInt(),
        );
      case River:
        world.add(River(gridPosition: grid, xOffset: xOffset));
      case Star:
        world.add(Star(gridPosition: grid, xOffset: xOffset));
      case Sword:
        if (!swordSpawned) {
          world.add(Sword(gridPosition: grid, xOffset: xOffset));
          swordSpawned = true;
        }
      case WaterEnemy:
        world.add(WaterEnemy(gridPosition: grid, xOffset: xOffset));
      case BossBlock:
        world.add(FrogBoss(gridPosition: grid, xOffset: xOffset));
        bossActive = true;
        camera.viewport.add(BossHealthBar());
    }
  }

  /// Único ponto onde blocos sólidos (chão e plataforma) nascem.
  /// [coluna] é global (`segmento * 10 + gridX`); [linha] é o gridY.
  void _adicionarBloco(Type tipo, int coluna, int linha) {
    mapa.adicionar(coluna, linha);
    if (tipo == GroundBlock) {
      world.add(GroundBlock(coluna: coluna, linha: linha));
    } else {
      world.add(PlatformBlock(coluna: coluna, linha: linha));
    }
  }

  /// Remove o que ficou mais de um segmento atrás da borda esquerda visível.
  void removerParaTras() {
    final limite = PlanoMundo.limiteRemocao(bordaEsquerdaVisivel);
    // Colunas cuja borda direita já passou do limite, como os componentes.
    mapa.removerColunasAntesDe(mapa.colunaDe(limite));
    for (final filho in world.children.toList()) {
      if (filho is! PositionComponent || filho is EmberPlayer) continue;
      if (filho.isRemoving) continue;
      // position.x + largura é sempre >= borda direita, qualquer que seja a
      // âncora: a remoção pode atrasar um pouco, nunca adiantar.
      if (filho.position.x + filho.size.x.abs() < limite) {
        filho.removeFromParent();
      }
    }
  }
}
