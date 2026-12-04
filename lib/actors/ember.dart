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
import '../screens/ember_quest.dart';
import '../objects/ground_block.dart';
import '../objects/platform_block.dart';

class EmberPlayer extends SpriteAnimationComponent with CollisionCallbacks, HasGameReference<EmberQuestGame>{
  EmberPlayer({
    required super.position,
  }) : super(size: Vector2.all(64), anchor: Anchor.center);
   int horizontalDirection = 0;
   final Vector2 velocity = Vector2.zero();
   final Vector2 fromAbove = Vector2(0, -1);
   final double moveSpeed = 200;
   bool isOnGround = false;

   bool hasJumped = false;
   bool isDescending = false;
   final double gravity = 960;
   final double jumpSpeed = 600;
   final double descendSpeed = 320;
   final double terminalVelocity = 150;
   final double descendTerminalVelocity = 420;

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
    isDescending = true;
  }
  void stopDescending() {
    isDescending = false;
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
    if (other is GroundBlock || other is PlatformBlock){
      if (intersectionPoints.length == 2){
        final mid = (intersectionPoints.elementAt(0) + intersectionPoints.elementAt(1))/2;

        final collisionNormal = absoluteCenter - mid;
        final separationDistance = (size.x / 2) - collisionNormal.length;
        collisionNormal.normalize();

        if (fromAbove.dot(collisionNormal) > 0.9){
          isOnGround = true;
          isDescending = false;

        }
        position += collisionNormal.scaled(separationDistance);
      }
    }
    super.onCollision(intersectionPoints, other);
  }

  @override
  void update(double dt) {
    final wasOnGround = isOnGround;
    isOnGround = false;
    velocity.y += gravity * dt;
    if (hasJumped){
      if (wasOnGround){
        velocity.y = -jumpSpeed;
        FlameAudio.play('jump.wav');
      }
      hasJumped = false;
    }
    final maxFallSpeed =
        isDescending && !isOnGround ? descendTerminalVelocity : terminalVelocity;
    velocity.y = velocity.y.clamp(-jumpSpeed, maxFallSpeed);
    if (isDescending && !isOnGround && velocity.y < descendSpeed) {
      velocity.y = descendSpeed;
    }

    velocity.x = horizontalDirection * moveSpeed;
    
    
    if (horizontalDirection < 0 && scale.x > 0) {
      flipHorizontally();
    } else if (horizontalDirection > 0 && scale.x < 0) {
      flipHorizontally();
    }

    // A câmera nunca volta: o jogador não passa da borda esquerda dela.
    final limiteEsquerdo = game.limiteEsquerdoJogador;
    if (position.x <= limiteEsquerdo && horizontalDirection < 0){
      velocity.x = 0;
    }

    if (position.y > game.size.y + size.y){
      game.health = 0;
      
    }

    if (game.health <= 0){
      removeFromParent();
    }

    position += velocity * dt;
    if (position.x < limiteEsquerdo) position.x = limiteEsquerdo;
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
      add(CircleHitbox(
        collisionType: CollisionType.active
      ));
  }
}
