import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rogueflame/mundo/plano_mundo.dart';

void main() {
  group('posição dos blocos', () {
    test('segmento n começa em n * 640', () {
      expect(PlanoMundo.inicioSegmento(0), 0);
      expect(PlanoMundo.inicioSegmento(3), 1920);
    });

    test('coluna global e x não dependem de nada que se mova', () {
      expect(PlanoMundo.coluna(0, 0), 0);
      expect(PlanoMundo.coluna(2, 9), 29);
      expect(PlanoMundo.xDaColuna(PlanoMundo.coluna(2, 9)), 29 * 64);
    });

    test('último bloco de um segmento encosta no primeiro do seguinte', () {
      for (var n = 0; n < 50; n++) {
        final fimUltimo = PlanoMundo.xDaColuna(PlanoMundo.coluna(n, 9)) + 64;
        final inicioProximo = PlanoMundo.xDaColuna(PlanoMundo.coluna(n + 1, 0));
        expect(fimUltimo, inicioProximo);
      }
    });
  });

  group('spawn', () {
    test('segmentos iniciais: tela mais um, limitado à quantidade', () {
      expect(PlanoMundo.segmentosIniciais(800, 8), 3);
      expect(PlanoMundo.segmentosIniciais(640, 8), 2);
      expect(PlanoMundo.segmentosIniciais(8000, 8), 8);
    });

    test('cobre a borda direita mais um segmento', () {
      // Borda direita em 672 (tela de 800 com âncora 0.16).
      var proximo = 0;
      while (PlanoMundo.precisaDeSegmento(672, proximo)) {
        proximo++;
      }
      expect(proximo, 3);
      expect(PlanoMundo.inicioSegmento(proximo), greaterThanOrEqualTo(672 + 640));
    });

    test('arena do chefe depois de 8 segmentos, só uma vez', () {
      final r = Random(1);
      expect(
        PlanoMundo.escolherConteudo(
            segmentosCarregados: 7, chefeCarregado: false, quantidade: 8, sorteio: r),
        isNot(PlanoMundo.arenaDoChefe),
      );
      expect(
        PlanoMundo.escolherConteudo(
            segmentosCarregados: 8, chefeCarregado: false, quantidade: 8, sorteio: r),
        PlanoMundo.arenaDoChefe,
      );
      for (var i = 0; i < 100; i++) {
        final c = PlanoMundo.escolherConteudo(
            segmentosCarregados: 9, chefeCarregado: true, quantidade: 8, sorteio: r);
        expect(c, inInclusiveRange(0, 7));
      }
    });
  });

  test('remoção só um segmento inteiro atrás da borda esquerda', () {
    expect(PlanoMundo.limiteRemocao(1000), 360);
  });

  group('câmera', () {
    test('x só anda para a frente', () {
      expect(PlanoMundo.cameraX(100, 500, 336), 164);
      expect(PlanoMundo.cameraX(164, 300, 336), 164);
    });

    test('y segue o jogador dentro dos limites', () {
      expect(PlanoMundo.cameraY(400, 205.5), 205.5);
      expect(PlanoMundo.cameraY(-500, 205.5), -205.5);
      expect(PlanoMundo.cameraY(50, 205.5), 50);
    });
  });
}
