import 'dart:math' as math;

import 'caixa.dart';
import 'mapa_solidos.dart';

class ResultadoMovimento {
  final Caixa caixa;
  final bool noChao;
  final bool bateuTeto;
  final bool bateuParedeEsquerda;
  final bool bateuParedeDireita;

  const ResultadoMovimento({
    required this.caixa,
    this.noChao = false,
    this.bateuTeto = false,
    this.bateuParedeEsquerda = false,
    this.bateuParedeDireita = false,
  });

  @override
  String toString() =>
      'ResultadoMovimento($caixa, noChao: $noChao, teto: $bateuTeto, '
      'esq: $bateuParedeEsquerda, dir: $bateuParedeDireita)';
}

/// Tolerância para decidir se um sólido está "à frente" da borda que se move
/// (ignora células em que o corpo já estava enfiado).
const double _eps = 1e-6;

/// Distância da sonda de apoio abaixo do corpo.
const double distanciaApoio = 1.0;

/// Há sólido logo abaixo de [corpo] (até [distanciaApoio] px)?
bool apoiado(Caixa corpo, MapaSolidos mapa) {
  final sonda = Caixa(corpo.x, corpo.base, corpo.largura, distanciaApoio);
  return mapa.solidosSob(sonda).isNotEmpty;
}

/// Move [corpo] por (dx, dy) resolvendo colisão eixo a eixo (X, depois Y),
/// em subpassos de no máximo `tamanho/4` por eixo (anti-tunelamento).
ResultadoMovimento moverComColisao(
  Caixa corpo,
  double dx,
  double dy,
  MapaSolidos mapa,
) {
  final passoMax = mapa.tamanho / 4;
  final n = math.max(
    1,
    math.max((dx.abs() / passoMax).ceil(), (dy.abs() / passoMax).ceil()),
  );
  var sx = dx / n;
  var sy = dy / n;

  var x = corpo.x;
  var y = corpo.y;
  final l = corpo.largura;
  final a = corpo.altura;
  var noChao = false;
  var teto = false;
  var esq = false;
  var dir = false;

  for (var i = 0; i < n; i++) {
    if (sx != 0) {
      final antes = Caixa(x, y, l, a);
      final depois = antes.deslocada(sx, 0);
      if (sx > 0) {
        double? limite;
        for (final s in mapa.solidosSob(depois)) {
          if (s.x < antes.direita - _eps) continue;
          limite = limite == null ? s.x : math.min(limite, s.x);
        }
        if (limite != null) {
          x = limite - l;
          dir = true;
          sx = 0;
        } else {
          x = depois.x;
        }
      } else {
        double? limite;
        for (final s in mapa.solidosSob(depois)) {
          if (s.direita > antes.x + _eps) continue;
          limite = limite == null ? s.direita : math.max(limite, s.direita);
        }
        if (limite != null) {
          x = limite;
          esq = true;
          sx = 0;
        } else {
          x = depois.x;
        }
      }
    }

    if (sy != 0) {
      final antes = Caixa(x, y, l, a);
      final depois = antes.deslocada(0, sy);
      if (sy > 0) {
        double? limite;
        for (final s in mapa.solidosSob(depois)) {
          if (s.y < antes.base - _eps) continue;
          limite = limite == null ? s.y : math.min(limite, s.y);
        }
        if (limite != null) {
          y = limite - a;
          noChao = true;
          sy = 0;
        } else {
          y = depois.y;
        }
      } else {
        double? limite;
        for (final s in mapa.solidosSob(depois)) {
          if (s.base > antes.y + _eps) continue;
          limite = limite == null ? s.base : math.max(limite, s.base);
        }
        if (limite != null) {
          y = limite;
          teto = true;
          sy = 0;
        } else {
          y = depois.y;
        }
      }
    }
    if (sx == 0 && sy == 0) break;
  }

  final fim = Caixa(x, y, l, a);
  if (!noChao && dy >= 0 && apoiado(fim, mapa)) noChao = true;

  return ResultadoMovimento(
    caixa: fim,
    noChao: noChao,
    bateuTeto: teto,
    bateuParedeEsquerda: esq,
    bateuParedeDireita: dir,
  );
}
