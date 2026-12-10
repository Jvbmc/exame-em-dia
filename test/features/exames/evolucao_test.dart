import 'package:exame_em_dia/features/exames/dominio/evolucao.dart';
import 'package:exame_em_dia/features/exames/dominio/exame.dart';
import 'package:flutter_test/flutter_test.dart';

Exame exame(
  int mes,
  double? valor, {
  String unidade = 'mg/dL',
  String? comparador,
  bool pendente = false,
  FaixaReferencia? faixa,
  String codigo = 'a',
}) => Exame(
  id: '$mes',
  nome: 'Exame',
  data: DateTime(2026, mes),
  pendente: pendente,
  resultados: [
    Resultado(
      codigo: codigo,
      nome: 'Indicador',
      valor: valor,
      unidade: unidade,
      comparador: comparador,
      faixa: faixa,
    ),
  ],
);

void main() {
  List<double?> valores(List<Exame> exames) => [
    for (final m in evolucao(exames, 'a')) m.resultado.valor,
  ];

  test('ordena da medição mais antiga para a mais recente', () {
    expect(valores([exame(3, 30), exame(1, 10), exame(2, 20)]), [10, 20, 30]);
  });

  test('deixa de fora o que distorceria o gráfico', () {
    expect(
      valores([
        exame(1, 5.5, unidade: 'mmol/L'),
        exame(2, null),
        exame(3, 1, comparador: '<'),
        exame(4, 99, pendente: true),
        exame(5, 50, codigo: 'b'),
        exame(6, 100),
      ]),
      [100],
    );
    expect(evolucao([], 'a'), isEmpty);
  });

  test('destaca primeiro os indicadores fora da faixa', () {
    const faixa = FaixaReferencia(maximo: 10);
    final indicadores = indicadoresAcompanhados([
      for (final mes in [1, 2]) ...[
        exame(mes, 5, codigo: 'dentro', faixa: faixa),
        exame(mes, 15, codigo: 'fora', faixa: faixa),
      ],
      exame(3, 5, codigo: 'uma vez só'),
    ]);
    expect(
      [for (final m in indicadores) m.last.resultado.codigo],
      ['fora', 'dentro'],
    );
  });
}
