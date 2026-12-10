import 'exame.dart';

/// Um resultado e o dia em que foi colhido.
typedef Medicao = ({DateTime data, Resultado resultado});

/// Medições de um indicador, da mais antiga para a mais recente.
///
/// Só entram valores exatos, de laudos finais e na mesma unidade do mais
/// recente: misturar unidades desenharia uma variação que não aconteceu.
List<Medicao> evolucao(List<Exame> exames, String codigo) {
  final medicoes = [
    for (final exame in exames)
      if (!exame.pendente)
        for (final resultado in exame.resultados)
          if (resultado.codigo == codigo &&
              resultado.valor != null &&
              resultado.comparador == null)
            (data: exame.data, resultado: resultado),
  ]..sort((a, b) => a.data.compareTo(b.data));

  if (medicoes.isEmpty) return medicoes;
  final unidade = medicoes.last.resultado.unidade;
  return [
    for (final m in medicoes)
      if (m.resultado.unidade == unidade) m,
  ];
}

/// Evolução de cada indicador medido pelo menos duas vezes. Os que estão fora
/// da faixa no último exame vêm primeiro.
List<List<Medicao>> indicadoresAcompanhados(List<Exame> exames) {
  final codigos = {
    for (final exame in exames)
      for (final resultado in exame.resultados) resultado.codigo,
  };
  final todos = [for (final codigo in codigos) evolucao(exames, codigo)]
      .where((medicoes) => medicoes.length >= 2)
      .toList();

  return [
    ...todos.where((m) => m.last.resultado.foraDaFaixa),
    ...todos.where((m) => !m.last.resultado.foraDaFaixa),
  ];
}
