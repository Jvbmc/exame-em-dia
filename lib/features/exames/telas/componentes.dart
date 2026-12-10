import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../dominio/exame.dart';

String formatarData(DateTime data) =>
    DateFormat('d MMM y', 'pt_BR').format(data);

String formatarNumero(num valor) =>
    NumberFormat('#,##0.##', 'pt_BR').format(valor);

String textoDoResultado(Resultado r) {
  final valor = r.valor;
  if (valor == null) return r.texto ?? 'Sem resultado';
  return [?r.comparador, formatarNumero(valor), ?r.unidade].join(' ');
}

String? textoDaFaixa(Resultado r) {
  final faixa = r.faixa;
  if (faixa == null) return null;
  final limites = switch ((faixa.minimo, faixa.maximo)) {
    (final min?, final max?) =>
      '${formatarNumero(min)} a ${formatarNumero(max)}',
    (final min?, null) => 'a partir de ${formatarNumero(min)}',
    (_, final max) => 'até ${formatarNumero(max!)}',
  };
  return 'Referência: ${[limites, ?r.unidade].join(' ')}';
}

/// Estrutura comum das telas: título e conteúdo centralizado em telas largas.
class Pagina extends StatelessWidget {
  const Pagina({
    super.key,
    required this.titulo,
    required this.filhos,
    this.acoes,
  });

  final String titulo;
  final List<Widget> filhos;
  final List<Widget>? acoes;

  @override
  Widget build(BuildContext context) {
    final lateral = max(16.0, (MediaQuery.sizeOf(context).width - 960) / 2);
    return Scaffold(
      appBar: AppBar(
        title: Text(titulo),
        actions: acoes,
        actionsPadding: EdgeInsets.only(right: lateral - 12),
        // Alinha o título ao conteúdo quando não há botão de voltar.
        titleSpacing: ModalRoute.canPopOf(context) == true ? null : lateral,
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(lateral, 8, lateral, 40),
          children: filhos,
        ),
      ),
    );
  }
}

class Cartao extends StatelessWidget {
  const Cartao({super.key, required this.child, this.aoTocar});

  final Widget child;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Material(
      color: cores.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: cores.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: aoTocar,
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    );
  }
}

class TituloDeSecao extends StatelessWidget {
  const TituloDeSecao(this.texto, {super.key, this.descricao});

  final String texto;
  final String? descricao;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              texto,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          if (descricao != null) TextoSecundario(descricao!),
        ],
      ),
    );
  }
}

class TextoSecundario extends StatelessWidget {
  const TextoSecundario(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) => Text(
    texto,
    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
  );
}

/// Valor em destaque, com a unidade menor ao lado.
class Valor extends StatelessWidget {
  const Valor(this.resultado, {super.key, this.tamanho = 26});

  final Resultado resultado;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final valor = resultado.valor;
    if (valor == null) {
      return Text(
        textoDoResultado(resultado),
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      );
    }
    return Text.rich(
      TextSpan(
        text: [?resultado.comparador, formatarNumero(valor)].join(' '),
        style: TextStyle(fontSize: tamanho, fontWeight: FontWeight.w700),
        children: [
          if (resultado.unidade != null)
            TextSpan(
              text: ' ${resultado.unidade}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

/// Diz a classificação com ícone e palavra, nunca só com cor.
class Etiqueta extends StatelessWidget {
  const Etiqueta(this.classificacao, {super.key});

  final Classificacao classificacao;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final (icone, texto, cor) = switch (classificacao) {
      Classificacao.abaixo => (
        Icons.arrow_downward,
        'Abaixo da faixa',
        cores.tertiary,
      ),
      Classificacao.dentro => (Icons.check, 'Dentro da faixa', cores.primary),
      Classificacao.acima => (
        Icons.arrow_upward,
        'Acima da faixa',
        cores.tertiary,
      ),
      Classificacao.semReferencia => (
        Icons.remove,
        'Sem referência',
        cores.onSurfaceVariant,
      ),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Icon(icone, size: 16, color: cor),
        Flexible(
          child: Text(
            texto,
            style: TextStyle(fontWeight: FontWeight.w600, color: cor),
          ),
        ),
      ],
    );
  }
}

/// Mostra onde o valor está em relação à faixa de referência.
class BarraDeFaixa extends StatelessWidget {
  const BarraDeFaixa(this.resultado, {super.key});

  final Resultado resultado;

  @override
  Widget build(BuildContext context) {
    if (resultado.classificacao == Classificacao.semReferencia) {
      return const SizedBox.shrink();
    }
    final cores = Theme.of(context).colorScheme;
    return SizedBox(
      height: 20,
      width: double.infinity,
      child: CustomPaint(
        painter: _BarraPainter(
          valor: resultado.valor!,
          faixa: resultado.faixa!,
          trilho: cores.outlineVariant,
          corDaFaixa: cores.primary.withValues(alpha: .45),
          marcador: resultado.foraDaFaixa ? cores.tertiary : cores.primary,
          contorno: cores.surfaceContainerLowest,
        ),
      ),
    );
  }
}

class _BarraPainter extends CustomPainter {
  const _BarraPainter({
    required this.valor,
    required this.faixa,
    required this.trilho,
    required this.corDaFaixa,
    required this.marcador,
    required this.contorno,
  });

  final double valor;
  final FaixaReferencia faixa;
  final Color trilho, corDaFaixa, marcador, contorno;

  @override
  void paint(Canvas canvas, Size size) {
    final FaixaReferencia(:minimo, :maximo) = faixa;
    final folga = minimo != null && maximo != null
        ? (maximo - minimo) / 2
        : (minimo ?? maximo)!.abs() / 2;
    // O trilho vai um pouco além da faixa e se estica até alcançar o valor.
    final inicio = min(
      valor,
      minimo == null ? min(0.0, maximo!) : minimo - folga,
    );
    final fim = max(
      valor,
      maximo == null ? minimo! + folga * 2 : maximo + folga,
    );
    if (fim <= inicio) return;

    const raio = 7.0;
    final y = size.height / 2;
    double x(double v) =>
        raio + (v - inicio) / (fim - inicio) * (size.width - raio * 2);
    void linha(double de, double ate, Color cor) => canvas.drawLine(
      Offset(x(de), y),
      Offset(x(ate), y),
      Paint()
        ..color = cor
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );

    linha(inicio, fim, trilho);
    linha(minimo ?? inicio, maximo ?? fim, corDaFaixa);
    canvas
      ..drawCircle(Offset(x(valor), y), raio + 2, Paint()..color = contorno)
      ..drawCircle(Offset(x(valor), y), raio, Paint()..color = marcador);
  }

  @override
  bool shouldRepaint(_BarraPainter antigo) =>
      valor != antigo.valor ||
      faixa != antigo.faixa ||
      marcador != antigo.marcador ||
      trilho != antigo.trilho;
}

/// Tubo de coleta com a cor de tampa usada em laboratório: roxa para
/// hemograma, cinza para glicose, amarela para exames de soro.
class Tubo extends StatelessWidget {
  const Tubo(this.codigo, {super.key});

  /// Código LOINC do laudo.
  final String? codigo;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final tampa = switch (codigo) {
      '58410-2' => const Color(0xFF8E5CC2),
      '1558-6' => const Color(0xFF8A969B),
      '24331-1' || '2823-3' || '1989-3' || '3016-3' => const Color(0xFFE0A81E),
      _ => cores.primary,
    };
    return CustomPaint(
      size: const Size(16, 40),
      painter: _TuboPainter(tampa, cores.onSurfaceVariant),
    );
  }
}

class _TuboPainter extends CustomPainter {
  const _TuboPainter(this.tampa, this.vidro);

  final Color tampa, vidro;

  @override
  void paint(Canvas canvas, Size size) {
    final Size(width: largura, height: altura) = size;
    RRect corpo(double topo) => RRect.fromLTRBAndCorners(
      2,
      altura * topo,
      largura - 2,
      altura - 1,
      bottomLeft: const Radius.circular(6),
      bottomRight: const Radius.circular(6),
    );
    canvas
      ..drawRRect(corpo(.55), Paint()..color = tampa.withValues(alpha: .35))
      ..drawRRect(
        corpo(.28),
        Paint()
          ..color = vidro
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      )
      ..drawRRect(
        RRect.fromLTRBR(0, 0, largura, altura * .3, const Radius.circular(3)),
        Paint()..color = tampa,
      );
  }

  @override
  bool shouldRepaint(_TuboPainter antigo) =>
      tampa != antigo.tampa || vidro != antigo.vidro;
}
