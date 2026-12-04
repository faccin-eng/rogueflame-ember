import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame_audio/flame_audio.dart';
import 'package:rogueflame/actors/sword_attack.dart';
import 'package:rogueflame/actors/water_enemy.dart';
import 'package:rogueflame/effects/splash_effect.dart';
import 'package:rogueflame/objects/river.dart';
import 'package:rogueflame/objects/star.dart';
import 'package:rogueflame/objects/sword.dart';
import '../fisica/passo_jogador.dart';
import '../screens/ember_quest.dart';

class EmberPlayer extends SpriteAnimationComponent with CollisionCallbacks, HasGameReference<EmberQuestGame>{
  EmberPlayer({
    required super.position,
  }) : super(size: Vector2.all(64), anchor: Anchor.center);
   int horizontalDirection = 0;

   static const ParametrosJogador fisica = ParametrosJogador();

   /// Física do corpo; o centro (cx, cy) é copiado de/para [position].
   late final EstadoJogador corpo = EstadoJogador(position.x, position.y);

   bool get isOnGround => corpo.noChao;
   bool get isDescending => corpo.descendo;

   bool hasJumped = false;

   bool hitByEnemy = false;

   bool hasSword = false;
   bool isAttacking = false;

  void moveLeft(){
    horizontalDirection = -1;
  }
  void moveRight(){
    horizontalDirection = 1;
  }
  void stopMoving(){
    horizontalDirection = 0;
  }
  void jump(){
    hasJumped = true;
  }
  void startDescending() {
    if (isOnGround) return;
    corpo.descendo = true;
  }
  void stopDescending() {
    corpo.descendo = false;
  }

  void hit(){
    if (hitByEnemy) return;
    game.health--;
    hitByEnemy = true;
    FlameAudio.play('hit.wav', volume: 0.4);
    add(
      OpacityEffect.fadeOut(
        EffectController(
          alternate: true,
          duration: 0.1,
          repeatCount: 5,
          ),
      )..onComplete = () {
        hitByEnemy = false;
      }
    );
  }

  void attack(){
    if (!hasSword || isAttacking) return;
    isAttacking = true;

    final swordAnim = SwordAttack(
      animation: SpriteAnimation.fromFrameData(
        game.images.fromCache('swording.png'),
        SpriteAnimationData.sequenced(
          amount: 4,
          stepTime: 0.12,
          textureSize: Vector2.all(32),
          amountPerRow: 4,
          loop: false,
          ),
        ),
        size: Vector2(140, 108),
        anchor: Anchor.center,
        position: Vector2(48, 50),
    );
    add(swordAnim);
    Future.delayed(const Duration(milliseconds: 960), () {
      isAttacking = false;
    });
    
  }
/*
*/
  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other){
    if (other is Star) {
      other.removeFromParent();
      game.starsCollected++;
      FlameAudio.play('star.wav', volume: 0.4);
    }
    if (other is Sword) {
      other.removeFromParent();
      hasSword = true;
      FlameAudio.play('star.wav', volume: 0.7);
    }
    if (other is WaterEnemy && !hitByEnemy){
      hit();
    }
    if (other is River && !hitByEnemy){
      hit();
      game.world.add(SplashEffect(position: position.clone()));
    }
    super.onCollision(intersectionPoints, other);
  }

  @override
  void update(double dt) {
    if (position.y > game.size.y + size.y){
      game.health = 0;
    }

    if (game.health <= 0){
      removeFromParent();
    }

    corpo
      ..cx = position.x
      ..cy = position.y;
    final pulou = passoJogador(
      corpo,
      dt: dt,
      mapa: game.mapa,
      direcao: horizontalDirection,
      pediuPulo: hasJumped,
      // A câmera nunca volta: o jogador não passa da borda esquerda dela.
      limiteEsquerdo: game.limiteEsquerdoJogador,
      p: fisica,
    );
    hasJumped = false;
    if (pulou) FlameAudio.play('jump.wav');
    position.setValues(corpo.cx, corpo.cy);

    if (horizontalDirection < 0 && scale.x > 0) {
      flipHorizontally();
    } else if (horizontalDirection > 0 && scale.x < 0) {
      flipHorizontally();
    }
    super.update(dt);
  }

  @override
  void onLoad() {
    animation = SpriteAnimation.fromFrameData(
      game.images.fromCache('ember.png'),
      SpriteAnimationData.sequenced(
        amount: 4, 
        stepTime: 0.12,
        textureSize: Vector2.all(16),
        ),
      );
      // Só para estrela, espada, rio, inimigos e coração: os blocos são
      // resolvidos pela grade em [passoJogador]. A base do círculo fica 4 px
      // acima da base do corpo para não encostar no rio parado na beirada.
      add(CircleHitbox(
        radius: 28,
        position: Vector2.all(4),
        collisionType: CollisionType.active
      ));
  }
}
