import 'caixa.dart';

/// Grade estática de blocos sólidos.
///
/// Bloco (col, row) ocupa x em [col*t, col*t + t) e
/// y em [baseY - (row+1)*t, baseY - row*t), com t = [tamanho].
/// row 0 é a linha do chão; as linhas sobem (y diminui).
class MapaSolidos {
  final double tamanho;
  final double baseY;

  /// Folga usada ao listar células sob uma caixa: evita que erro de
  /// arredondamento faça bordas encostadas contarem como sobreposição.
  static const double _folga = 1e-6;

  final Map<int, Set<int>> _porColuna = {};
  int _quantidade = 0;

  MapaSolidos({this.tamanho = 64, required this.baseY});

  int get quantidade => _quantidade;

  void adicionar(int col, int row) {
    if ((_porColuna[col] ??= <int>{}).add(row)) _quantidade++;
  }

  void remover(int col, int row) {
    final linhas = _porColuna[col];
    if (linhas == null) return;
    if (linhas.remove(row)) _quantidade--;
    if (linhas.isEmpty) _porColuna.remove(col);
  }

  bool solido(int col, int row) => _porColuna[col]?.contains(row) ?? false;

  /// Remove todas as colunas `< col` (segmentos que ficaram para trás).
  void removerColunasAntesDe(int col) {
    final velhas = _porColuna.keys.where((c) => c < col).toList();
    for (final c in velhas) {
      _quantidade -= _porColuna.remove(c)!.length;
    }
  }

  void limpar() {
    _porColuna.clear();
    _quantidade = 0;
  }

  /// Coluna que contém o x de mundo.
  int colunaDe(double x) => (x / tamanho).floor();

  /// Linha que contém o y de mundo (eixo invertido: y = baseY - t fica na
  /// linha 0, y = baseY fica na linha -1).
  int linhaDe(double y) => -((y - baseY) / tamanho).floor() - 1;

  Caixa caixaDaCelula(int col, int row) => Caixa(
    col * tamanho,
    baseY - (row + 1) * tamanho,
    tamanho,
    tamanho,
  );

  /// Células sólidas que sobrepõem [c] estritamente.
  Iterable<Caixa> solidosSob(Caixa c) sync* {
    final c0 = ((c.x + _folga) / tamanho).floor();
    final c1 = ((c.direita - _folga) / tamanho).ceil() - 1;
    final r0 = ((baseY - c.base + _folga) / tamanho).floor();
    final r1 = ((baseY - c.y - _folga) / tamanho).ceil() - 1;
    for (var col = c0; col <= c1; col++) {
      final linhas = _porColuna[col];
      if (linhas == null) continue;
      for (var row = r0; row <= r1; row++) {
        if (linhas.contains(row)) yield caixaDaCelula(col, row);
      }
    }
  }
}
