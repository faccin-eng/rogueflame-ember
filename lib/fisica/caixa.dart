/// Retângulo alinhado aos eixos (AABB) em coordenadas de mundo.
///
/// `x`, `y` são o canto superior esquerdo; o eixo y cresce para baixo.
class Caixa {
  final double x;
  final double y;
  final double largura;
  final double altura;

  const Caixa(this.x, this.y, this.largura, this.altura);

  double get direita => x + largura;
  double get base => y + altura;

  /// Sobreposição estrita: bordas que só se encostam NÃO contam.
  bool sobrepoe(Caixa outra) =>
      x < outra.direita &&
      direita > outra.x &&
      y < outra.base &&
      base > outra.y;

  Caixa comPosicao(double novoX, double novoY) =>
      Caixa(novoX, novoY, largura, altura);

  Caixa deslocada(double dx, double dy) =>
      Caixa(x + dx, y + dy, largura, altura);

  @override
  bool operator ==(Object other) =>
      other is Caixa &&
      other.x == x &&
      other.y == y &&
      other.largura == largura &&
      other.altura == altura;

  @override
  int get hashCode => Object.hash(x, y, largura, altura);

  @override
  String toString() => 'Caixa(x: $x, y: $y, l: $largura, a: $altura)';
}
