/// Posição de um resultado em relação à faixa informada pelo laboratório.
///
/// [semReferencia] também cobre os casos em que comparar não seria seguro:
/// resultado ausente, em texto ou aproximado (ex.: "< 0,01").
enum Classificacao { abaixo, dentro, acima, semReferencia }

/// Faixa de referência do laudo. Um dos lados pode ser aberto (ex.: "até 130").
class FaixaReferencia {
  const FaixaReferencia({this.minimo, this.maximo})
    : assert(minimo != null || maximo != null);

  final double? minimo;
  final double? maximo;
}

/// Um indicador medido em um exame, como glicose ou colesterol.
class Resultado {
  const Resultado({
    required this.codigo,
    required this.nome,
    this.valor,
    this.comparador,
    this.unidade,
    this.texto,
    this.faixa,
  });

  /// Código LOINC, usado para reconhecer o mesmo indicador em exames diferentes.
  final String codigo;
  final String nome;
  final double? valor;

  /// Preenchido quando o valor é aproximado, como o "<" de "< 0,01".
  final String? comparador;
  final String? unidade;

  /// Resultado não numérico, como "Negativo".
  final String? texto;
  final FaixaReferencia? faixa;

  Classificacao get classificacao {
    final valor = this.valor;
    final faixa = this.faixa;
    if (valor == null || faixa == null || comparador != null) {
      return Classificacao.semReferencia;
    }

    final minimo = faixa.minimo;
    final maximo = faixa.maximo;
    if (minimo != null && valor < minimo) return Classificacao.abaixo;
    if (maximo != null && valor > maximo) return Classificacao.acima;
    return Classificacao.dentro;
  }

  bool get foraDaFaixa =>
      classificacao == Classificacao.abaixo ||
      classificacao == Classificacao.acima;
}

/// Um laudo com seus resultados.
class Exame {
  const Exame({
    required this.id,
    required this.nome,
    required this.data,
    this.codigo,
    required this.pendente,
    required this.resultados,
  });

  final String id;
  final String nome;
  final DateTime data;

  /// Código LOINC do laudo.
  final String? codigo;

  /// Verdadeiro enquanto o laboratório não libera o laudo final.
  final bool pendente;
  final List<Resultado> resultados;
}
