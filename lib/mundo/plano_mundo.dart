import 'dart:math';

/// Geometria do mundo estático, em Dart puro (sem Flame), para poder testar.
///
/// O mundo não se move: o segmento `n` ocupa x em
/// `[n * larguraSegmento, (n + 1) * larguraSegmento)` e cada bloco fica na
/// coluna `n * blocosPorSegmento + gridX`, com x = `coluna * tamanhoBloco`.
class PlanoMundo {
  PlanoMundo._();

  static const double tamanhoBloco = 64;
  static const int blocosPorSegmento = 10;
  static const double larguraSegmento = tamanhoBloco * blocosPorSegmento;

  /// Segmentos carregados antes da arena do chefe aparecer.
  static const int segmentosAntesDoChefe = 8;

  /// Valor de [escolherConteudo] que indica a arena do chefe.
  static const int arenaDoChefe = -1;

  /// x do mundo onde começa o segmento [indice].
  static double inicioSegmento(int indice) => indice * larguraSegmento;

  /// Coluna global do bloco `gridX` do segmento [indice].
  static int coluna(int indice, int gridX) => indice * blocosPorSegmento + gridX;

  /// x do mundo da borda esquerda da [coluna].
  static double xDaColuna(int coluna) => coluna * tamanhoBloco;

  /// Quantos segmentos entram em ordem (0, 1, 2…) no início do jogo:
  /// a largura da tela mais um, limitado à quantidade de segmentos.
  static int segmentosIniciais(double larguraTela, int quantidade) =>
      min((larguraTela / larguraSegmento).ceil() + 1, quantidade);

  /// Se falta colocar o segmento [proximo] para cobrir a tela mais um
  /// segmento à frente da borda direita visível.
  static bool precisaDeSegmento(double bordaDireita, int proximo) =>
      bordaDireita + larguraSegmento > inicioSegmento(proximo);

  /// Componentes com borda direita antes deste x já podem sair do mundo.
  static double limiteRemocao(double bordaEsquerda) =>
      bordaEsquerda - larguraSegmento;

  /// Qual conteúdo vai no próximo segmento: índice em `segments`, ou
  /// [arenaDoChefe] quando já passaram [segmentosAntesDoChefe] segmentos e a
  /// arena ainda não apareceu.
  static int escolherConteudo({
    required int segmentosCarregados,
    required bool chefeCarregado,
    required int quantidade,
    required Random sorteio,
  }) {
    if (!chefeCarregado && segmentosCarregados >= segmentosAntesDoChefe) {
      return arenaDoChefe;
    }
    return sorteio.nextInt(quantidade);
  }

  /// Posição x da câmera: só anda para a frente, mantendo o jogador a no
  /// máximo [folga] à frente dela.
  static double cameraX(double atual, double jogadorX, double folga) =>
      max(atual, jogadorX - folga);

  /// Posição y da câmera: segue o jogador dentro de `[-meiaAltura, meiaAltura]`.
  static double cameraY(double jogadorY, double meiaAltura) =>
      jogadorY.clamp(-meiaAltura, meiaAltura).toDouble();
}
