import 'dart:math';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:rogueflame/fisica/corpo.dart';
import 'package:rogueflame/fisica/mover.dart';
import 'package:rogueflame/objects/heart_pickup.dart';
import '../screens/ember_quest.dart';

class WaterEnemy extends SpriteAnimationComponent with CollisionCallbacks, HasGameReference<EmberQuestGame>{
  static final Random _random = Random();
  final Vector2 gridPosition;
  final double xOffset;
  final Vector2 velocity = Vector2.zero();

  int health = 2;
  bool isHurt = false;
  final double gravity = 960;
  final double terminalVelocity = 150;

  final double patrolSpeed = 60.0;
  final double patrolDuration = 2.0;
  double _patrolTimer = 0.0;
  int _patrolDirection = -1;

  /// Corpo de colisão com os blocos, com a base na base do sprite.
  static const double larguraCorpo = 48;
  static const double alturaCorpo = 56;

  WaterEnemy({
    required this.gridPosition,
    required this.xOffset,    
  }) : super(size: Vector2.all(64), anchor: Anchor.bottomCenter);

  @override
  void onLoad() {
    animation = SpriteAnimation.fromFrameData(
      game.images.fromCache('monster.png'),
      SpriteAnimationData.sequenced(
        amount: 6, 
        stepTime: 2,
        textureSize: Vector2.all(48),
        amountPerRow: 3,
      ),
    );
        position = Vector2(
      (gridPosition.x * size.x) + xOffset + size.x / 2,
      game.size.y - (gridPosition.y * size.y) - 30,
    );
    add(RectangleHitbox(collisionType: CollisionType.active));
  }

  void takeHit(){
    if (isHurt) return;
    isHurt = true;
    health--; 
    
    if (health <= 0){
      if (_random.nextDouble() < 0.4) {
        game.world.add(
          HeartPickup(
            position: position.clone() - Vector2(0, size.y * 0.45),
          ),
        );
      }
      add(
        OpacityEffect.fadeOut(
          EffectController(
          alternate: true,
          duration: 0.01,
          repeatCount: 3,
          ),
        ),
      );
      removeFromParent();
    } else {
      add(
        OpacityEffect.fadeOut(
          EffectController(
          alternate: true,
          duration: 0.1,
          repeatCount: 3,
          ),
        )..onComplete = () {
          isHurt = false;
        }
      );
    }
  }

  void _virar() {
    _patrolDirection *= -1;
    _patrolTimer = 0.0;
    flipHorizontally();
    animationTicker?.reset();
  }

  @override
  void update(double dt){
    velocity.y += gravity * dt;
    velocity.y = velocity.y.clamp(-terminalVelocity, terminalVelocity);
    _patrolTimer += dt;
    if (_patrolTimer >= patrolDuration) _virar();
    velocity.x = _patrolDirection * patrolSpeed;

    final corpo = caixaDaBase(position.x, position.y, larguraCorpo, alturaCorpo);
    final r = moverComColisao(
      corpo, velocity.x * dt, velocity.y * dt, game.mapa);
    final (bx, by) = baseDaCaixa(r.caixa);
    position.setValues(bx, by);
    if ((r.noChao && velocity.y > 0) || (r.bateuTeto && velocity.y < 0)) {
      velocity.y = 0;
    }
    if (r.bateuParedeEsquerda || r.bateuParedeDireita) _virar();

    if (position.y > game.size.y + size.y) removeFromParent();
    super.update(dt);
  }

}
