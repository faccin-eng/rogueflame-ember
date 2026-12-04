
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flame/parallax.dart';
import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/material.dart';
import 'package:rogueflame/overlays/hud.dart';
import '../actors/ember.dart';
import '../fisica/mapa_solidos.dart';
import '../mundo/plano_mundo.dart';
import '../utils/segment_spawner.dart';

class EmberQuestGame extends FlameGame with HasCollisionDetection {

  EmberPlayer? ember;

  /// Blocos sólidos do mundo; recriado a cada partida com a altura da tela
  /// daquele momento (a base do chão não acompanha redimensionamento).
  MapaSolidos mapa = MapaSolidos(baseY: 0);

  /// Índice do próximo segmento a colocar; o segmento n começa em x = n * 640.
  int proximoSegmento = 0;

  int starsCollected = 0;
  final int maxHealth = 3;
  int health = 3;

  bool bossActive = false;
  bool bossDefeated = false;
  bool bossSegmentLoaded = false;
  int segmentsLoaded = 0;   // incremented in colocarSegmento
  int bossHealth = 10;
  final int bossMaxHealth = 10;

  VoidCallback? onGameOver;

  ParallaxComponent? parallaxBackground;
  bool swordSpawned = false;

  /// Ponto da tela onde fica a posição da câmera (como no follow antigo).
  static const Anchor ancoraCamera = Anchor(0.16, 0.5);

  /// Quanto o jogador pode ficar à frente da posição da câmera antes de ela
  /// andar; igual ao limite antigo em que o mundo começava a rolar.
  double get folgaCamera => size.x / 2 - 64;

  /// Distância mínima do jogador até a posição da câmera (limite à esquerda).
  static const double margemEsquerda = 36;

  double get bordaEsquerdaVisivel =>
      camera.viewfinder.position.x - ancoraCamera.x * size.x;
  double get bordaDireitaVisivel => bordaEsquerdaVisivel + size.x;

  /// Menor x que o jogador pode ter: a câmera nunca volta.
  double get limiteEsquerdoJogador =>
      camera.viewfinder.position.x + margemEsquerda;

  int _quadrosAteLimpar = 0;

  void initializeGame(bool loadHud){
    mapa = MapaSolidos(tamanho: PlanoMundo.tamanhoBloco, baseY: size.y);
    // Base do corpo rente ao topo do chão (linha 0) da coluna 2.
    ember = EmberPlayer(
      position: Vector2(128, mapa.baseY - PlanoMundo.tamanhoBloco - 32),
    );
    camera.viewfinder.anchor = ancoraCamera;
    camera.viewfinder.position = Vector2(
      0,
      PlanoMundo.cameraY(ember!.position.y, canvasSize.y * 0.5),
    );
    carregarSegmentosIniciais();
    world.add(ember!);

    if (loadHud) camera.viewport.add(Hud());
  }

  void reset(){
    starsCollected = 0;
    health = maxHealth;
    swordSpawned = false;
    bossActive = false;
    bossDefeated = false;
    bossSegmentLoaded = false;
    segmentsLoaded = 0;
    bossHealth = bossMaxHealth;
    proximoSegmento = 0;
    _quadrosAteLimpar = 0;
    parallaxBackground?.parallax?.baseVelocity = Vector2.zero();
    ember = null;
    world.removeAll(world.children.toList());
    camera.viewport.removeAll(camera.viewport.children.toList());
    initializeGame(true);
  }

  /// Câmera segue o jogador só para a frente em x e livremente em y,
  /// dentro dos mesmos limites verticais de antes.
  void _seguirJogador(double dt) {
    final jogador = ember;
    final vf = camera.viewfinder;
    final xAntes = vf.position.x;
    if (jogador != null && jogador.isMounted) {
      vf.position = Vector2(
        PlanoMundo.cameraX(xAntes, jogador.position.x, folgaCamera),
        PlanoMundo.cameraY(jogador.position.y, canvasSize.y * 0.5),
      );
    }
    // Fundo anda só quando a câmera anda, como quando o mundo rolava.
    final dx = vf.position.x - xAntes;
    parallaxBackground?.parallax?.baseVelocity =
        Vector2(dt > 0 ? dx / dt * 0.3 : 0, 0);
  }

  @override
  Future<void> onLoad() async{
     parallaxBackground = await loadParallaxComponent(
      [
        ParallaxImageData('parallax/8.png'),
        ParallaxImageData('parallax/7.png'),
        ParallaxImageData('parallax/6.png'),
        ParallaxImageData('parallax/5.png'),
        ParallaxImageData('parallax/4.png'),
        ParallaxImageData('parallax/3.png'),
        ParallaxImageData('parallax/2.png'),
        ParallaxImageData('parallax/1.png'),
      ],
      baseVelocity: Vector2(0.1, 0),
      velocityMultiplierDelta: Vector2(1.1, 0),
      fill: LayerFill.height,
      alignment: Alignment.bottomCenter,
    );
    camera.backdrop.add(parallaxBackground!);

    await images.loadAll([
      'block.png',
      'ember.png',
      'ground.png',
      'heart_half.png',
      'heart.png',
      'star.png',
      'sword.png',
      'swording.png',
      'river.png',
      'coin.png',
      'monster.png',
      'bosses/frog/frogger_idle.png',
      'bosses/frog/frogger_move.png',
      'bosses/frog/frogger_hurt.png',
      'bosses/frog/frogger_heal.png',
      'bosses/frog/frogger_spit.png',
      'bosses/frog/frogger_tongue.png',
    ]);
    await FlameAudio.audioCache.load('great_dawn.mp3');
    await FlameAudio.audioCache.load('hit.wav');
    await FlameAudio.audioCache.load('jump.wav');
    await FlameAudio.audioCache.load('star.wav');
    await FlameAudio.audioCache.load('collision.wav');
    FlameAudio.bgm.initialize();
    FlameAudio.bgm.play('great_dawn.mp3', volume: 0.5);



    initializeGame(true);
  }

  @override
  void update(double dt){
    if (health <= 0 && !overlays.isActive('GameOver')){
      overlays.add('GameOver');
      WidgetsBinding.instance.addPostFrameCallback((_) {
      onGameOver?.call();
    });
      return;
    }
    garantirSegmentos();
    if (--_quadrosAteLimpar <= 0) {
      _quadrosAteLimpar = 30;
      removerParaTras();
    }
    if (parallaxBackground != null && ember != null){
    final cameraY = camera.viewfinder.position.y;
    parallaxBackground!.position.y = -cameraY * 0.029;
    }
    super.update(dt);
  }

  /// Frame delta limit: after a hitch, a large dt would make objects jump
  /// through each other.
  static const double maxDt = 1 / 30;

  /// The root FlameGame.update calls updateTree, which updates every child;
  /// clamping here limits dt for the whole component tree. The camera is
  /// moved after the tree so it uses this frame's player position.
  @override
  void updateTree(double dt) {
    final dtLimitado = math.min(dt, maxDt);
    super.updateTree(dtLimitado);
    _seguirJogador(dtLimitado);
  }
}
