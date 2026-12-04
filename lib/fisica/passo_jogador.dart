import 'caixa.dart';
import 'corpo.dart';
import 'mapa_solidos.dart';
import 'mover.dart';

/// Números da física do jogador (os mesmos de antes da grade de colisão).
class ParametrosJogador {
  final double gravidade;
  final double velocidadePulo;
  final double velocidadeDescida;
  final double velocidadeTerminal;
  final double velocidadeTerminalDescida;
  final double velocidadeAndar;

  /// Corpo de colisão: base alinhada com a base do sprite de 64 px.
  final double largura;
  final double altura;
  final double tamanhoSprite;

  /// Quanto o corpo pode ser erguido para subir numa quina que encostou de
  /// lado no ar (o círculo antigo escorregava por cima dessas quinas).
  final double subidaQuina;

  const ParametrosJogador({
    this.gravidade = 960,
    this.velocidadePulo = 600,
    this.velocidadeDescida = 320,
    this.velocidadeTerminal = 150,
    this.velocidadeTerminalDescida = 420,
    this.velocidadeAndar = 200,
    this.largura = 44,
    this.altura = 60,
    this.tamanhoSprite = 64,
    this.subidaQuina = 16,
  });

  double get deslocamentoY => (tamanhoSprite - altura) / 2;
}

/// Estado físico do jogador; (cx, cy) é o centro do sprite.
class EstadoJogador {
  double cx;
  double cy;
  double vx = 0;
  double vy = 0;
  bool noChao = false;
  bool descendo = false;

  EstadoJogador(this.cx, this.cy);
}

/// Avança um quadro. Devolve `true` se o pulo saiu neste quadro (para o som).
///
/// [limiteEsquerdo] é o menor `cx` permitido (borda da câmera), tratado como
/// parede antes do movimento.
bool passoJogador(
  EstadoJogador e, {
  required double dt,
  required MapaSolidos mapa,
  int direcao = 0,
  bool pediuPulo = false,
  double limiteEsquerdo = double.negativeInfinity,
  ParametrosJogador p = const ParametrosJogador(),
}) {
  final estavaNoChao = e.noChao;
  e.noChao = false;
  var pulou = false;

  e.vy += p.gravidade * dt;
  if (pediuPulo && estavaNoChao) {
    e.vy = -p.velocidadePulo;
    pulou = true;
  }
  final quedaMax =
      e.descendo ? p.velocidadeTerminalDescida : p.velocidadeTerminal;
  e.vy = e.vy.clamp(-p.velocidadePulo, quedaMax).toDouble();
  if (e.descendo && e.vy < p.velocidadeDescida) e.vy = p.velocidadeDescida;

  e.vx = direcao * p.velocidadeAndar;

  var dx = e.vx * dt;
  final dxMin = limiteEsquerdo - e.cx;
  var presoNaBorda = false;
  if (dx < dxMin) {
    dx = dxMin;
    presoNaBorda = true;
  }
  final dy = e.vy * dt;

  final corpo = caixaDoCentro(
    e.cx,
    e.cy,
    p.largura,
    p.altura,
    deslocamentoY: p.deslocamentoY,
  );
  var r = moverComColisao(corpo, dx, dy, mapa);
  final bateuNaFrente = (dx > 0 && r.bateuParedeDireita) ||
      (dx < 0 && r.bateuParedeEsquerda);
  if (bateuNaFrente && !r.noChao && e.vy >= 0) {
    final erguida = subirQuina(r.caixa, dx > 0 ? 1 : -1, mapa, p.subidaQuina);
    if (erguida != null) {
      final restante = dx - (r.caixa.x - corpo.x);
      r = moverComColisao(erguida, restante, 0, mapa);
    }
  }
  final (cx, cy) = centroDaCaixa(r.caixa, deslocamentoY: p.deslocamentoY);
  e
    ..cx = cx
    ..cy = cy;

  e.noChao = r.noChao;
  if ((r.noChao && e.vy > 0) || (r.bateuTeto && e.vy < 0)) e.vy = 0;
  if (r.noChao) e.descendo = false;
  if (presoNaBorda || r.bateuParedeEsquerda || r.bateuParedeDireita) {
    e.vx = 0;
  }
  return pulou;
}

/// Se o corpo encostou de lado ([lado] 1 = direita, -1 = esquerda) numa
/// quina cujo topo está até [maximo] px acima da base dele, devolve o corpo
/// erguido até esse topo, desde que caiba ali; senão, `null`.
Caixa? subirQuina(Caixa c, int lado, MapaSolidos mapa, double maximo) {
  final sonda = Caixa(lado > 0 ? c.direita : c.x - 1, c.y, 1, c.altura);
  double? topo;
  for (final s in mapa.solidosSob(sonda)) {
    if (topo == null || s.y < topo) topo = s.y;
  }
  if (topo == null) return null;
  final subida = c.base - topo;
  if (subida <= 0 || subida > maximo) return null;
  final erguida = c.deslocada(0, -subida);
  if (mapa.solidosSob(erguida).isNotEmpty) return null;
  final sondaErguida = sonda.deslocada(0, -subida);
  if (mapa.solidosSob(sondaErguida).isNotEmpty) return null;
  return erguida;
}
