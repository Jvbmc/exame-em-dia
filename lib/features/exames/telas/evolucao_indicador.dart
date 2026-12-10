import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../dominio/evolucao.dart';
import 'componentes.dart';

class EvolucaoIndicador extends StatelessWidget {
  const EvolucaoIndicador(this.medicoes, {super.key})
    : assert(medicoes.length > 0);

  /// Da mais antiga para a mais recente.
  final List<Medicao> medicoes;

  @override
  Widget build(BuildContext context) {
    final atual = medicoes.last.resultado;
    final faixa = textoDaFaixa(atual);
    final unidade = atual.unidade;

    return Pagina(
      titulo: atual.nome,
      filhos: [
        TextoSecundario('Em ${formatarData(medicoes.last.data)}'),
        Wrap(
          spacing: 16,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [Valor(atual, tamanho: 40), Etiqueta(atual.classificacao)],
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
                    child: SizedBox(height: 260, child: _Grafico(medicoes)),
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
        const TituloDeSecao('Histórico'),
        for (final medicao in medicoes.reversed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Cartao(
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

Color _corDaFaixa(BuildContext context) =>
    Theme.of(context).colorScheme.primary.withValues(alpha: .14);

/// Meses corridos, para que a distância no eixo respeite o tempo real.
double _emMeses(DateTime d) => d.year * 12 + d.month - 1 + (d.day - 1) / 31;

class _Grafico extends StatelessWidget {
  const _Grafico(this.medicoes);

  final List<Medicao> medicoes;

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

    return LineChart(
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
              reservedSize: 44,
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
              getDotPainter: (_, _, _, indice) => FlDotCirclePainter(
                radius: 5,
                strokeWidth: 2,
                strokeColor: cores.surfaceContainerLowest,
                color: medicoes[indice].resultado.foraDaFaixa
                    ? cores.tertiary
                    : cores.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
