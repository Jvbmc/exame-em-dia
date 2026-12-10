import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../dominio/evolucao.dart';
import 'componentes.dart';

class EvolucaoIndicador extends StatefulWidget {
  const EvolucaoIndicador(this.medicoes, {super.key, this.voltar = true})
    : assert(medicoes.length > 0);

  /// Da mais antiga para a mais recente.
  final List<Medicao> medicoes;
  final bool voltar;

  @override
  State<EvolucaoIndicador> createState() => _EvolucaoIndicadorState();
}

class _EvolucaoIndicadorState extends State<EvolucaoIndicador> {
  late int _escolhida = widget.medicoes.length - 1;

  final _rolagem = ScrollController();

  void _escolher(int indice) => setState(() => _escolhida = indice);

  /// No celular o histórico fica longe do destaque: sobe até ele.
  void _escolherNoHistorico(int indice) {
    _escolher(indice);
    final tempo = duracao(context, 250);
    if (tempo == Duration.zero) {
      _rolagem.jumpTo(0);
    } else {
      _rolagem.animateTo(0, duration: tempo, curve: curvaDeMovimento);
    }
  }

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final medicoes = widget.medicoes;
    final atual = medicoes.last.resultado;
    final faixa = textoDaFaixa(atual);
    final unidade = atual.unidade;

    return Pagina(
      titulo: atual.nome,
      voltar: widget.voltar,
      rolagem: _rolagem,
      filhos: [
        _Destaque(
          medicoes[_escolhida],
          anterior: _escolhida == 0 ? null : medicoes[_escolhida - 1],
        ),
        if (medicoes.length >= 2) ...[
          const SizedBox(height: 16),
          Cartao(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  unidade == null ? 'Evolução' : 'Evolução ($unidade)',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                Semantics(
                  label:
                      'Gráfico de ${atual.nome}. '
                      'Os mesmos valores estão no histórico abaixo.',
                  child: ExcludeSemantics(
                    child: SizedBox(
                      height: 260,
                      child: _Grafico(
                        medicoes,
                        escolhida: _escolhida,
                        aoEscolher: _escolher,
                      ),
                    ),
                  ),
                ),
                if (faixa != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    spacing: 8,
                    children: [
                      Container(
                        width: 16,
                        height: 16,
                        color: _corDaFaixa(context),
                      ),
                      Expanded(
                        child: TextoSecundario('$faixa, no laudo mais recente'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
        const TituloDeSecao(
          'Histórico',
          descricao: 'Toque em um exame para vê-lo em destaque',
        ),
        for (final (indice, medicao) in medicoes.indexed.toList().reversed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Cartao(
              selecionado: indice == _escolhida,
              aoTocar: () => _escolherNoHistorico(indice),
              child: SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    TextoSecundario(formatarData(medicao.data)),
                    Text(
                      textoDoResultado(medicao.resultado),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Etiqueta(medicao.resultado.classificacao),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        const TextoSecundario(
          'Este gráfico não é um diagnóstico. Converse sobre os resultados '
          'com um profissional de saúde.',
        ),
      ],
    );
  }
}

/// A medição escolhida no gráfico ou no histórico.
class _Destaque extends StatelessWidget {
  const _Destaque(this.medicao, {this.anterior});

  final Medicao medicao;
  final Medicao? anterior;

  @override
  Widget build(BuildContext context) {
    final (:data, :resultado) = medicao;
    final anterior = this.anterior;
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextoSecundario('Em ${formatarData(data)}'),
          Wrap(
            spacing: 16,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Valor(resultado, tamanho: 40),
              Etiqueta(resultado.classificacao),
            ],
          ),
          const SizedBox(height: 8),
          BarraDeFaixa(resultado),
          const SizedBox(height: 4),
          TextoSecundario(
            anterior == null
                ? 'Primeira medição'
                : textoDaMudanca(
                    resultado,
                    anterior.resultado,
                    formatarData(anterior.data),
                  ),
          ),
        ],
      ),
    );
  }
}

Color _corDaFaixa(BuildContext context) =>
    Theme.of(context).colorScheme.primary.withValues(alpha: .14);

/// Meses corridos, para que a distância no eixo respeite o tempo real.
double _emMeses(DateTime d) => d.year * 12 + d.month - 1 + (d.day - 1) / 31;

const _larguraDoEixo = 44.0;

class _Grafico extends StatelessWidget {
  const _Grafico(
    this.medicoes, {
    required this.escolhida,
    required this.aoEscolher,
  });

  final List<Medicao> medicoes;
  final int escolhida;
  final ValueChanged<int> aoEscolher;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final faixa = medicoes.last.resultado.faixa;

    final alturas = [
      for (final m in medicoes) m.resultado.valor!,
      ?faixa?.minimo,
      ?faixa?.maximo,
    ];
    final menor = alturas.reduce(min);
    final maior = alturas.reduce(max);
    final folga = maior == menor ? 1.0 : (maior - menor) * .2;
    final minY = menor - folga;
    final maxY = maior + folga;

    final inicio = _emMeses(medicoes.first.data);
    final fim = _emMeses(medicoes.last.data);

    Widget titulo(String texto, TitleMeta meta) => SideTitleWidget(
      meta: meta,
      child: Text(
        texto,
        style: TextStyle(fontSize: 12, color: cores.onSurfaceVariant),
        // O espaço do eixo é fixo; o histórico abaixo acompanha a letra.
        textScaler: TextScaler.noScaling,
      ),
    );

    FlDotPainter ponto(int indice) => FlDotCirclePainter(
      radius: indice == escolhida ? 8 : 5,
      strokeWidth: 2,
      strokeColor: cores.surfaceContainerLowest,
      color: medicoes[indice].resultado.foraDaFaixa
          ? cores.tertiary
          : cores.primary,
    );

    final grafico = LineChart(
      LineChartData(
        minX: inicio - 1,
        maxX: fim + 1,
        minY: minY,
        maxY: maxY,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: cores.outlineVariant, strokeWidth: 1),
        ),
        rangeAnnotations: RangeAnnotations(
          horizontalRangeAnnotations: [
            if (faixa != null)
              HorizontalRangeAnnotation(
                y1: faixa.minimo ?? minY,
                y2: faixa.maximo ?? maxY,
                color: _corDaFaixa(context),
              ),
          ],
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: _larguraDoEixo,
              minIncluded: false,
              maxIncluded: false,
              getTitlesWidget: (valor, meta) =>
                  titulo(formatarNumero(valor), meta),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              minIncluded: false,
              maxIncluded: false,
              interval: max(1.0, ((fim - inicio) / 4).ceilToDouble()),
              getTitlesWidget: (mes, meta) => titulo(
                DateFormat('MM/yy')
                    .format(DateTime(mes ~/ 12, mes.toInt() % 12 + 1)),
                meta,
              ),
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchSpotThreshold: 32,
          mouseCursorResolver: (_, resposta) =>
              resposta?.lineBarSpots?.isEmpty ?? true
              ? MouseCursor.defer
              : SystemMouseCursors.click,
          touchCallback: (evento, resposta) {
            final ponto = resposta?.lineBarSpots?.firstOrNull;
            if (evento is FlTapUpEvent && ponto != null) {
              aoEscolher(ponto.spotIndex);
            }
          },
          getTouchedSpotIndicator: (_, indices) => [
            for (final indice in indices)
              TouchedSpotIndicatorData(
                FlLine(color: cores.outline, strokeWidth: 1),
                FlDotData(getDotPainter: (_, _, _, _) => ponto(indice)),
              ),
          ],
          touchTooltipData: LineTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipColor: (_) => cores.inverseSurface,
            getTooltipItems: (pontos) => [
              for (final ponto in pontos)
                LineTooltipItem(
                  '${textoDoResultado(medicoes[ponto.spotIndex].resultado)}\n'
                  '${formatarData(medicoes[ponto.spotIndex].data)}',
                  TextStyle(color: cores.onInverseSurface),
                ),
            ],
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (final m in medicoes)
                FlSpot(_emMeses(m.data), m.resultado.valor!),
            ],
            color: cores.primary,
            barWidth: 2,
            dotData: FlDotData(
              getDotPainter: (_, _, _, indice) => ponto(indice),
            ),
          ),
        ],
      ),
    );

    // O gráfico aparece no sentido do tempo, uma vez, ao abrir a tela.
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: duracao(context, 500),
      curve: curvaDeEntrada,
      child: grafico,
      builder: (_, progresso, grafico) =>
          ClipRect(clipper: _Revelar(progresso), child: grafico),
    );
  }
}

/// Revela da esquerda para a direita, sem esconder o eixo vertical.
class _Revelar extends CustomClipper<Rect> {
  const _Revelar(this.progresso);

  final double progresso;

  // A sobra acima e abaixo evita cortar os rótulos do eixo.
  @override
  Rect getClip(Size size) => Rect.fromLTRB(
    0,
    -20,
    _larguraDoEixo + (size.width - _larguraDoEixo) * progresso,
    size.height + 20,
  );

  @override
  bool shouldReclip(_Revelar antigo) => progresso != antigo.progresso;
}
