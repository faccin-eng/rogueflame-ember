import 'package:flutter_test/flutter_test.dart';
import 'package:rogueflame/fisica/caixa.dart';
import 'package:rogueflame/fisica/corpo.dart';
import 'package:rogueflame/fisica/mapa_solidos.dart';
import 'package:rogueflame/fisica/mover.dart';
import 'package:rogueflame/fisica/passo_jogador.dart';
import 'package:rogueflame/mundo/plano_mundo.dart';
import 'package:rogueflame/objects/ground_block.dart';
import 'package:rogueflame/objects/platform_block.dart';
import 'package:rogueflame/utils/segment_manager.dart';

const double baseY = 411;
const double t = 64;
const double topoChao = baseY - t;
const p = ParametrosJogador();
const passos = [1 / 120, 1 / 60, 1 / 30];

/// Mapa com os blocos sólidos de [lista], o segmento i na posição i.
MapaSolidos mapaDe(List<List<Block>> lista) {
  final m = MapaSolidos(tamanho: t, baseY: baseY);
  for (var i = 0; i < lista.length; i++) {
    for (final b in lista[i]) {
      if (b.blockType == GroundBlock || b.blockType == PlatformBlock) {
        m.adicionar(
          PlanoMundo.coluna(i, b.gridPosition.x.toInt()),
          b.gridPosition.y.toInt(),
        );
      }
    }
  }
  return m;
}

Caixa corpoDe(EstadoJogador e) => caixaDoCentro(
  e.cx,
  e.cy,
  p.largura,
  p.altura,
  deslocamentoY: p.deslocamentoY,
);

/// Jogador parado no chão, como no início do jogo (x = 128).
EstadoJogador noInicio(MapaSolidos m, double dt, {double x = 128}) {
  final e = EstadoJogador(x, baseY - t - 32);
  for (var i = 0; i < 10; i++) {
    passoJogador(e, dt: dt, mapa: m);
  }
  return e;
}

void main() {
  group('conversão centro <-> caixa', () {
    test('caixaDoCentro alinha a base com a base do sprite', () {
      final c = caixaDoCentro(100, 300, 44, 60, deslocamentoY: 2);
      expect(c, const Caixa(78, 272, 44, 60));
      expect(c.base, 300 + 32);
    });

    test('centroDaCaixa desfaz caixaDoCentro', () {
      for (final (cx, cy, d) in [(0.0, 0.0, 0.0), (128.5, -40.25, 2.0)]) {
        final c = caixaDoCentro(cx, cy, 44, 60, deslocamentoY: d);
        expect(centroDaCaixa(c, deslocamentoY: d), (cx, cy));
      }
    });

    test('caixaDaBase e baseDaCaixa (âncora bottomCenter)', () {
      final c = caixaDaBase(96, 347, 48, 56);
      expect(c, const Caixa(72, 291, 48, 56));
      expect(baseDaCaixa(c), (96.0, 347.0));
    });

    test('deslocamentoY dos parâmetros põe a base em cy + 32', () {
      final e = EstadoJogador(128, 200);
      expect(corpoDe(e).base, 232);
    });
  });

  group('passo do jogador sobre segment0 + segment1', () {
    final m = mapaDe([segment0, segment1]);

    test('nasce fora de sólido e assenta no chão', () {
      final e = EstadoJogador(128, baseY - t - 32);
      expect(m.solidosSob(corpoDe(e)), isEmpty);
      for (final dt in passos) {
        final e = noInicio(m, dt);
        expect(e.noChao, isTrue);
        expect(corpoDe(e).base, topoChao);
        expect(e.vy, 0);
      }
    });

    for (final dt in passos) {
      test('pulo parado: ápice ≈ 187 px e volta ao chão (dt=$dt)', () {
        final e = noInicio(m, dt);
        final y0 = e.cy;
        var menorY = y0;
        passoJogador(e, dt: dt, mapa: m, pediuPulo: true);
        for (var i = 0; i < (3 / dt).ceil(); i++) {
          passoJogador(e, dt: dt, mapa: m);
          if (e.cy < menorY) menorY = e.cy;
          expect(corpoDe(e).base, lessThanOrEqualTo(topoChao));
        }
        expect(y0 - menorY, closeTo(600 * 600 / (2 * 960), 12));
        expect(e.noChao, isTrue);
        expect(corpoDe(e).base, topoChao);
      });

      test('sobe no pilar de 3 plataformas do segment1 (dt=$dt)', () {
        // Coluna 11: plataformas nas linhas 1, 2 e 3; topo em baseY - 256.
        final e = noInicio(m, dt, x: 10 * t + 10);
        final topoPilar = baseY - 4 * t;
        var subiu = false;
        for (var i = 0; i < (3 / dt).ceil() && !subiu; i++) {
          passoJogador(e, dt: dt, mapa: m, direcao: 1, pediuPulo: e.noChao);
          final c = corpoDe(e);
          expect(m.solidosSob(c), isEmpty);
          expect(c.base, lessThanOrEqualTo(topoChao));
          subiu = e.noChao && (c.base - topoPilar).abs() <= distanciaApoio;
        }
        expect(subiu, isTrue);
      });

      test('pula sobre uma plataforma baixa e pousa nela (dt=$dt)', () {
        // Degrau de 1 bloco, como segment1 (8, 1), sobre chão contínuo.
        final mapa = MapaSolidos(tamanho: t, baseY: baseY);
        for (var c = 0; c < 30; c++) {
          mapa.adicionar(c, 0);
        }
        mapa.adicionar(18, 1);
        final e = noInicio(mapa, dt, x: 18 * t - 60);
        var pousou = false;
        for (var i = 0; i < (2 / dt).ceil() && !pousou; i++) {
          // Anda até o corpo ficar todo sobre o degrau e para.
          final c = corpoDe(e);
          passoJogador(
            e,
            dt: dt,
            mapa: mapa,
            direcao: c.x < 18 * t ? 1 : 0,
            pediuPulo: e.noChao,
          );
          expect(mapa.solidosSob(corpoDe(e)), isEmpty);
          final topoDegrau = baseY - 2 * t;
          pousou = e.noChao &&
              (corpoDe(e).base - topoDegrau).abs() <= distanciaApoio;
        }
        expect(pousou, isTrue);
      });
    }

    test('cai no rio (lacuna sem sólido) e passa da base da tela', () {
      // Logo acima do rio (colunas 12 a 17 sem sólido na linha 0).
      final e = EstadoJogador(13 * t, baseY - t - 32);
      for (var i = 0; i < 300; i++) {
        passoJogador(e, dt: 1 / 60, mapa: m);
      }
      expect(e.cy, greaterThan(baseY + t));
    });
  });

  test('anda 3 segmentos a dt=1/30 sem perder o chão', () {
    final m = mapaDe([segment0, segment2, segment4]);
    const dt = 1 / 30;
    final e = noInicio(m, dt);
    final fim = 3 * PlanoMundo.larguraSegmento - 40;
    var quadros = 0;
    while (e.cx < fim) {
      passoJogador(e, dt: dt, mapa: m, direcao: 1);
      expect(e.noChao, isTrue, reason: 'x=${e.cx}');
      expect(corpoDe(e).base, topoChao);
      expect(e.vx, p.velocidadeAndar);
      expect(++quadros, lessThan(1000));
    }
  });

  test('borda esquerda da câmera funciona como parede', () {
    final m = mapaDe([segment0]);
    final e = noInicio(m, 1 / 60, x: 200);
    for (var i = 0; i < 120; i++) {
      passoJogador(e, dt: 1 / 60, mapa: m, direcao: -1, limiteEsquerdo: 150);
    }
    expect(e.cx, 150);
    expect(e.vx, 0);
    expect(e.noChao, isTrue);
  });

  group('subirQuina', () {
    final m = MapaSolidos(tamanho: t, baseY: baseY)..adicionar(3, 0);
    final topo = baseY - t;

    test('ergue o corpo até o topo quando faltam até 16 px', () {
      final c = Caixa(3 * t - 44, topo - 60 + 10, 44, 60);
      expect(subirQuina(c, 1, m, 16), Caixa(c.x, topo - 60, 44, 60));
    });

    test('não ergue quando falta mais que o máximo', () {
      final c = Caixa(3 * t - 44, topo - 60 + 20, 44, 60);
      expect(subirQuina(c, 1, m, 16), isNull);
    });

    test('não ergue se não cabe em cima', () {
      final teto = MapaSolidos(tamanho: t, baseY: baseY)
        ..adicionar(3, 0)
        ..adicionar(3, 1);
      final c = Caixa(3 * t - 44, topo - 60 + 10, 44, 60);
      expect(subirQuina(c, 1, teto, 16), isNull);
    });
  });
}
