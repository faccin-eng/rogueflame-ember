import 'caixa.dart';

/// Conversão entre o centro de um sprite (âncora center) e a [Caixa] de
/// colisão do corpo.
///
/// [deslocamentoY] é quanto o centro da caixa fica abaixo do centro do
/// sprite. Para alinhar a base da caixa com a base de um sprite de altura
/// `s`, use `deslocamentoY = (s - altura) / 2`.
Caixa caixaDoCentro(
  double cx,
  double cy,
  double largura,
  double altura, {
  double deslocamentoY = 0,
}) =>
    Caixa(
      cx - largura / 2,
      cy + deslocamentoY - altura / 2,
      largura,
      altura,
    );

/// Inverso de [caixaDoCentro]: centro do sprite a partir da caixa.
(double, double) centroDaCaixa(Caixa caixa, {double deslocamentoY = 0}) => (
  caixa.x + caixa.largura / 2,
  caixa.y + caixa.altura / 2 - deslocamentoY,
);

/// Caixa de um corpo com âncora bottomCenter: (bx, by) é o meio da base.
Caixa caixaDaBase(double bx, double by, double largura, double altura) =>
    Caixa(bx - largura / 2, by - altura, largura, altura);

/// Inverso de [caixaDaBase]: meio da base da caixa.
(double, double) baseDaCaixa(Caixa caixa) =>
    (caixa.x + caixa.largura / 2, caixa.base);
