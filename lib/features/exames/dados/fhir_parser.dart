import '../dominio/exame.dart';

typedef _Json = Map<String, dynamic>;

const _statusInvalidos = {'entered-in-error', 'cancelled'};
const _statusPendentes = {'registered', 'partial', 'preliminary'};

/// Converte um Bundle FHIR R4 em exames, do mais recente para o mais antigo.
///
/// Lança [FormatException] se faltar um dado essencial: em saúde, é melhor
/// falhar do que mostrar um laudo incompleto como se estivesse completo.
// shortcut: não lê painéis (hasMember/component); ampliar se um laboratório enviar.
List<Exame> examesDoBundle(Map<String, dynamic> bundle) {
  final recursos = [
    for (final entrada in bundle['entry'] as List? ?? const [])
      entrada['resource'] as _Json,
  ];
  final observacoes = {
    for (final r in recursos)
      if (r['resourceType'] == 'Observation') 'Observation/${r['id']}': r,
  };

  return [
    for (final r in recursos)
      if (r['resourceType'] == 'DiagnosticReport' &&
          !_statusInvalidos.contains(r['status']))
        _exame(r, observacoes),
  ]..sort((a, b) => b.data.compareTo(a.data));
}

Exame _exame(_Json laudo, Map<String, _Json> observacoes) {
  final origem = 'DiagnosticReport/${laudo['id']}';
  final resultados = <Resultado>[];

  for (final item in laudo['result'] as List? ?? const []) {
    final referencia = item['reference'];
    final observacao = observacoes[referencia];
    if (observacao == null) {
      throw FormatException('$origem aponta para $referencia, que não existe');
    }
    if (!_statusInvalidos.contains(observacao['status'])) {
      resultados.add(_resultado(observacao));
    }
  }

  return Exame(
    id: _texto(laudo['id'], '$origem sem id'),
    nome: _texto(laudo['code']?['text'], '$origem sem nome'),
    codigo:
        (laudo['code']?['coding'] as List?)?.firstOrNull?['code'] as String?,
    data: DateTime.parse(_texto(laudo['effectiveDateTime'], '$origem sem data'))
        .toLocal(),
    pendente: _statusPendentes.contains(laudo['status']),
    resultados: resultados,
  );
}

Resultado _resultado(_Json observacao) {
  final origem = 'Observation/${observacao['id']}';
  for (final campo in observacao.keys) {
    if (campo.startsWith('value') &&
        !const {
          'valueQuantity',
          'valueString',
          'valueCodeableConcept',
        }.contains(campo)) {
      throw FormatException('$origem usa $campo, que não é suportado');
    }
  }

  final codigo = observacao['code'] as _Json?;
  final quantidade = observacao['valueQuantity'] as _Json?;
  return Resultado(
    codigo: _texto(
      (codigo?['coding'] as List?)?.firstOrNull?['code'],
      '$origem sem código',
    ),
    nome: _texto(codigo?['text'], '$origem sem nome'),
    valor: (quantidade?['value'] as num?)?.toDouble(),
    comparador: quantidade?['comparator'] as String?,
    unidade: quantidade?['unit'] as String?,
    texto:
        (observacao['valueString'] ??
                observacao['valueCodeableConcept']?['text'])
            as String?,
    faixa: _faixa(observacao['referenceRange'] as List?, quantidade),
  );
}

/// Só devolve a faixa quando não há dúvida de que ela vale para este valor.
FaixaReferencia? _faixa(List? faixas, _Json? quantidade) {
  // Várias faixas dependem de idade, sexo etc.; escolher seria interpretar.
  if (faixas == null || faixas.length != 1) return null;
  final faixa = faixas.single as _Json;

  final tipo = (faixa['type']?['coding'] as List?)?.firstOrNull?['code'];
  if (tipo != null && tipo != 'normal') return null;

  final limites = [faixa['low'], faixa['high']].nonNulls;
  if (limites.any((l) => _unidade(l) != _unidade(quantidade))) return null;

  final minimo = (faixa['low']?['value'] as num?)?.toDouble();
  final maximo = (faixa['high']?['value'] as num?)?.toDouble();
  if (minimo == null && maximo == null) return null;
  return FaixaReferencia(minimo: minimo, maximo: maximo);
}

Object? _unidade(dynamic quantidade) =>
    quantidade?['code'] ?? quantidade?['unit'];

String _texto(dynamic valor, String erro) {
  if (valor is String && valor.isNotEmpty) return valor;
  throw FormatException(erro);
}
