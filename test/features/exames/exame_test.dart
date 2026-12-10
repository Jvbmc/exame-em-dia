import 'package:exame_em_dia/features/exames/dominio/exame.dart';
import 'package:flutter_test/flutter_test.dart';

Classificacao classificar(
  double? valor, {
  double? minimo,
  double? maximo,
  String? comparador,
}) => Resultado(
  codigo: '1',
  nome: 'Teste',
  valor: valor,
  comparador: comparador,
  faixa: minimo == null && maximo == null
      ? null
      : FaixaReferencia(minimo: minimo, maximo: maximo),
).classificacao;

void main() {
  test('compara com os dois limites, que fazem parte da faixa', () {
    expect(classificar(69.9, minimo: 70, maximo: 99), Classificacao.abaixo);
    expect(classificar(70, minimo: 70, maximo: 99), Classificacao.dentro);
    expect(classificar(99, minimo: 70, maximo: 99), Classificacao.dentro);
    expect(classificar(99.1, minimo: 70, maximo: 99), Classificacao.acima);
  });

  test('aceita faixa com um lado aberto', () {
    expect(classificar(38, minimo: 40), Classificacao.abaixo);
    expect(classificar(500, minimo: 40), Classificacao.dentro);
    expect(classificar(0, maximo: 130), Classificacao.dentro);
    expect(classificar(131, maximo: 130), Classificacao.acima);
  });

  test('não classifica sem faixa, sem valor ou com valor aproximado', () {
    expect(classificar(24), Classificacao.semReferencia);
    expect(classificar(null, minimo: 1), Classificacao.semReferencia);
    expect(
      classificar(5, maximo: 4, comparador: '<'),
      Classificacao.semReferencia,
    );
  });
}
