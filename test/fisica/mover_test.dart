import 'package:flutter_test/flutter_test.dart';
import 'package:rogueflame/fisica/caixa.dart';
import 'package:rogueflame/fisica/mapa_solidos.dart';
import 'package:rogueflame/fisica/mover.dart';

const double baseY = 411.0;
const double t = 64;

/// Topo do chão (linha 0).
const double topoChao = baseY - t;

MapaSolidos chao(Iterable<int> colunas) {
  final m = MapaSolidos(baseY: baseY);
  for (final c in colunas) {
    m.adicionar(c, 0);
  }
  return m;
}

void main() {
  test('cai no chão plano e fica rente, noChao true', () {
    final m = chao(List.generate(10, (i) => i));
    var c = const Caixa(100, 100, 48, 60);
    late ResultadoMovimento r;
    for (var i = 0; i < 100; i++) {
      r = moverComColisao(c, 0, 9, m);
      c = r.caixa;
    }
    expect(c.base, topoChao);
    expect(r.noChao, isTrue);
  });

  test('dy enorme num único quadro não atravessa piso de 1 bloco', () {
    final m = chao(List.generate(10, (i) => i));
    final r = moverComColisao(const Caixa(100, 0, 48, 60), 0, 500, m);
    expect(r.caixa.base, topoChao);
    expect(r.noChao, isTrue);
  });

  test('anda pela emenda entre blocos sem enroscar nem cair', () {
    final m = chao([0, 1, 2, 3]);
    var c = const Caixa(10, topoChao - 60, 48, 60);
    for (var i = 0; i < 40; i++) {
      final r = moverComColisao(c, 5, 2, m);
      expect(r.noChao, isTrue, reason: 'quadro $i em x=${c.x}');
      expect(r.bateuParedeDireita, isFalse);
      expect(r.caixa.base, topoChao);
      c = r.caixa;
    }
    expect(c.x, 210); // passou por x=64 e x=128 sem parar
  });

  test('parede para o movimento horizontal e marca a flag', () {
    final m = chao(List.generate(10, (i) => i))..adicionar(5, 1);
    var c = const Caixa(200, topoChao - 60, 48, 60);
    late ResultadoMovimento r;
    for (var i = 0; i < 20; i++) {
      r = moverComColisao(c, 10, 2, m);
      c = r.caixa;
    }
    expect(c.direita, 5 * t);
    expect(r.bateuParedeDireita, isTrue);
    expect(r.noChao, isTrue);

    final volta = moverComColisao(
      const Caixa(6 * t + 5, topoChao - 60, 48, 60),
      -20,
      0,
      m,
    );
    expect(volta.caixa.x, 6 * t);
    expect(volta.bateuParedeEsquerda, isTrue);
  });

  test('pulo contra o teto marca bateuTeto', () {
    final m = chao(List.generate(10, (i) => i))..adicionar(2, 3);
    final tetoBase = baseY - 3 * t;
    final r = moverComColisao(
      Caixa(2 * t + 8, topoChao - 60, 48, 60),
      0,
      -200,
      m,
    );
    expect(r.bateuTeto, isTrue);
    expect(r.caixa.y, tetoBase);
    expect(r.noChao, isFalse);
  });

  test('parado com gravidade pequena mantém noChao sem piscar', () {
    final m = chao([0, 1]);
    var c = const Caixa(40, topoChao - 60, 48, 60); // sobre a emenda
    for (var i = 0; i < 300; i++) {
      final dy = (i % 3).toDouble(); // 0, 1, 2 px
      final r = moverComColisao(c, 0, dy, m);
      expect(r.noChao, isTrue, reason: 'quadro $i');
      expect(r.caixa, c);
      c = r.caixa;
    }
  });

  test('buraco de 1 bloco: corpo de 48 cai; emenda sem buraco não', () {
    final comBuraco = chao([0, 1, 2, 3, 4, 6, 7, 8]);
    var c = const Caixa(4 * t, topoChao - 60, 48, 60);
    var caiu = false;
    for (var i = 0; i < 60; i++) {
      final r = moverComColisao(c, 4, 6, comBuraco);
      c = r.caixa;
      if (c.base > topoChao + 10) {
        caiu = true;
        break;
      }
    }
    expect(caiu, isTrue);

    final semBuraco = chao(List.generate(9, (i) => i));
    c = const Caixa(4 * t, topoChao - 60, 48, 60);
    for (var i = 0; i < 60; i++) {
      final r = moverComColisao(c, 4, 6, semBuraco);
      expect(r.noChao, isTrue);
      c = r.caixa;
    }
    expect(c.base, topoChao);
    expect(c.x, 4 * t + 240);
  });

  test('corpo mais largo que o buraco passa por cima', () {
    final m = chao([0, 1, 2, 3, 4, 6, 7, 8]);
    var c = const Caixa(4 * t, topoChao - 60, 80, 60);
    for (var i = 0; i < 40; i++) {
      final r = moverComColisao(c, 4, 6, m);
      expect(r.noChao, isTrue);
      c = r.caixa;
    }
  });

  test('apoiado detecta sólido até 1px abaixo', () {
    final m = chao([0]);
    expect(apoiado(const Caixa(0, topoChao - 60, 48, 60), m), isTrue);
    expect(apoiado(const Caixa(0, topoChao - 60.5, 48, 60), m), isTrue);
    expect(apoiado(const Caixa(0, topoChao - 62, 48, 60), m), isFalse);
    expect(apoiado(const Caixa(64, topoChao - 60, 48, 60), m), isFalse);
  });

  test('removerColunasAntesDe libera células', () {
    final m = MapaSolidos(baseY: baseY);
    for (var c = 0; c < 30; c++) {
      m.adicionar(c, 0);
      m.adicionar(c, 2);
    }
    m.adicionar(3, 0); // repetido não conta
    expect(m.quantidade, 60);
    m.removerColunasAntesDe(10);
    expect(m.quantidade, 40);
    expect(m.solido(9, 0), isFalse);
    expect(m.solido(10, 0), isTrue);
    m.remover(10, 0);
    m.remover(10, 0);
    expect(m.quantidade, 39);
    m.limpar();
    expect(m.quantidade, 0);
  });

  test('linhaDe/colunaDe/caixaDaCelula batem com baseY não múltiplo', () {
    final m = MapaSolidos(baseY: baseY);
    for (var col = -3; col < 25; col++) {
      for (var row = -1; row < 6; row++) {
        final c = m.caixaDaCelula(col, row);
        expect(c.base, baseY - row * t);
        expect(m.colunaDe(c.x), col);
        expect(m.colunaDe(c.direita - 0.001), col);
        expect(m.colunaDe(c.direita), col + 1);
        expect(m.linhaDe(c.y), row, reason: 'topo');
        expect(m.linhaDe(c.base - 0.001), row, reason: 'base');
        expect(m.linhaDe(c.base), row - 1);
        expect(m.linhaDe(c.y + c.altura / 2), row);
      }
    }
    expect(m.linhaDe(baseY), -1);
    expect(m.linhaDe(baseY - 1), 0);
  });
}
