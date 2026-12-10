import 'package:exame_em_dia/features/exames/dados/exames_repositorio.dart';
import 'package:exame_em_dia/features/exames/dados/fhir_parser.dart';
import 'package:exame_em_dia/features/exames/dominio/exame.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Json = Map<String, dynamic>;

Json observacao([Json extra = const {}]) => {
  'resourceType': 'Observation',
  'id': 'o1',
  'status': 'final',
  'code': {
    'coding': [
      {'code': '1558-6'},
    ],
    'text': 'Glicose',
  },
  'valueQuantity': {'value': 112, 'unit': 'mg/dL'},
  'referenceRange': [
    {
      'low': {'value': 70, 'unit': 'mg/dL'},
      'high': {'value': 99, 'unit': 'mg/dL'},
    },
  ],
  ...extra,
};

Json laudo([Json extra = const {}]) => {
  'resourceType': 'DiagnosticReport',
  'id': 'l1',
  'status': 'final',
  'code': {'text': 'Glicemia'},
  'effectiveDateTime': '2026-03-12',
  'result': [
    {'reference': 'Observation/o1'},
  ],
  ...extra,
};

List<Exame> ler(List<Json> recursos) => examesDoBundle({
  'entry': [
    for (final r in recursos) {'resource': r},
  ],
});

Resultado lerResultado(Json extra) =>
    ler([laudo(), observacao(extra)]).single.resultados.single;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('converte laudo e resultado', () {
    final exame = ler([laudo(), observacao()]).single;
    final resultado = exame.resultados.single;

    expect(exame.nome, 'Glicemia');
    expect(exame.data, DateTime(2026, 3, 12));
    expect(exame.pendente, isFalse);
    expect(resultado.valor, 112);
    expect(resultado.unidade, 'mg/dL');
    expect(resultado.classificacao, Classificacao.acima);
  });

  test('bundle vazio não tem exames', () {
    expect(examesDoBundle({}), isEmpty);
  });

  test('ignora registros cancelados ou lançados por engano', () {
    expect(
      ler([
        laudo({'status': 'entered-in-error'}),
        observacao(),
      ]),
      isEmpty,
    );
    expect(
      ler([
        laudo(),
        observacao({'status': 'cancelled'}),
      ]).single.resultados,
      isEmpty,
    );
  });

  test('não usa a faixa quando há dúvida se ela vale para o valor', () {
    final faixa = observacao()['referenceRange'][0] as Json;
    final duvidosas = <List<Json>>[
      [faixa, faixa],
      [
        {
          'high': {'value': 5.5, 'unit': 'mmol/L'},
        },
      ],
      [
        {
          ...faixa,
          'type': {
            'coding': [
              {'code': 'treatment'},
            ],
          },
        },
      ],
      [
        {'text': 'Ver observações'},
      ],
    ];
    for (final faixas in duvidosas) {
      expect(
        lerResultado({'referenceRange': faixas}).classificacao,
        Classificacao.semReferencia,
        reason: '$faixas',
      );
    }
  });

  test('falha em vez de esconder dado essencial ausente', () {
    final falha = throwsA(isA<FormatException>());
    expect(() => ler([laudo()]), falha);
    expect(
      () => ler([
        laudo({'effectiveDateTime': null}),
        observacao(),
      ]),
      falha,
    );
    expect(() => lerResultado({'code': null}), falha);
    expect(() => lerResultado({'valueRatio': <String, dynamic>{}}), falha);
  });

  test('carrega os exames de demonstração', () async {
    final exames = await ExamesRepositorio().listar();
    Exame buscar(String id) => exames.singleWhere((e) => e.id == id);

    expect(exames, hasLength(16));
    expect(exames.first.data, DateTime(2026, 11, 20));
    expect(exames.last.data, DateTime(2025, 3, 10));
    expect(buscar('tsh-2026-11-20').pendente, isTrue);
    expect(buscar('urina-2026-03-12').resultados.single.texto, 'Negativo');
    expect(buscar('potassio-2026-03-12').resultados.single.valor, isNull);
    expect(
      buscar('vitamina-d-2026-11-20').resultados.single.classificacao,
      Classificacao.semReferencia,
    );
    expect(
      buscar('glicemia-2025-03-10').resultados.every((r) => r.foraDaFaixa),
      isTrue,
    );
  });
}
