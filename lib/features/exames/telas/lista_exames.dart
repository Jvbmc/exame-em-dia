import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../acesso/acesso.dart';
import '../dominio/evolucao.dart';
import '../dominio/exame.dart';
import 'componentes.dart';

class ListaExames extends ConsumerWidget {
  const ListaExames(this.exames, {super.key, this.selecionado});

  final List<Exame> exames;

  /// Caminho do item aberto ao lado, em telas largas.
  final String? selecionado;

  bool _aberto(String caminho) =>
      selecionado == caminho || (selecionado?.startsWith('$caminho/') ?? false);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final indicadores = indicadoresAcompanhados(exames);
    final datas = {for (final exame in exames) exame.data};

    return Pagina(
      titulo: 'Exame em Dia',
      acoes: [
        IconButton(
          tooltip: 'Sobre o projeto',
          icon: const Icon(Icons.info_outline),
          onPressed: () => _mostrarSobre(context),
        ),
        const BotaoSair(),
      ],
      filhos: [
        if (ref.watch(acessoProvider) == demonstracao)
          const TextoSecundario('Demonstração com dados fictícios'),
        if (exames.isEmpty) const Text('Nenhum exame por aqui ainda.'),
        if (indicadores.isNotEmpty) ...[
          const TituloDeSecao(
            'Seus indicadores',
            descricao: 'Valor mais recente e mudança desde o exame anterior',
          ),
          _Grade([
            for (final m in indicadores)
              _CartaoIndicador(
                m,
                selecionado: _aberto('/indicador/${m.last.resultado.codigo}'),
              ),
          ]),
        ],
        for (final data in datas) ...[
          TituloDeSecao(formatarData(data)),
          for (final exame in exames.where((e) => e.data == data))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _CartaoExame(
                exame,
                selecionado: _aberto('/exame/${exame.id}'),
              ),
            ),
        ],
      ],
    );
  }

  void _mostrarSobre(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: const Text('Sobre o projeto'),
      content: const Text(
        'Feito com IA como ferramenta: defini o produto, o escopo e as '
        'decisões, e usei o Claude Code para desenvolver.\n\n'
        'Todos os dados são fictícios. O app não faz diagnóstico e não '
        'substitui a avaliação de um profissional de saúde.\n\n'
        'Código: github.com/Jvbmc/exame-em-dia',
      ),
      actions: [
        TextButton(
          onPressed: () => showLicensePage(context: context),
          child: const Text('Licenças'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fechar'),
        ),
      ],
    ),
  );
}

class BotaoSair extends ConsumerWidget {
  const BotaoSair({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    tooltip: 'Sair',
    icon: const Icon(Icons.logout),
    onPressed: () {
      context.go('/');
      ref.read(acessoProvider.notifier).sair();
    },
  );
}

/// Grade em que cada linha tem a altura do maior cartão. O número de colunas
/// cai quando a tela estreita ou o usuário aumenta a letra.
class _Grade extends StatelessWidget {
  const _Grade(this.itens);

  final List<Widget> itens;

  @override
  Widget build(BuildContext context) {
    final larguraMinima = MediaQuery.textScalerOf(context).scale(150);
    return LayoutBuilder(
      builder: (context, limites) {
        final colunas = (limites.maxWidth / larguraMinima).floor().clamp(1, 3);
        return Column(
          spacing: 8,
          children: [
            for (var i = 0; i < itens.length; i += colunas)
              IntrinsicHeight(
                child: Row(
                  spacing: 8,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var j = i; j < i + colunas; j++)
                      Expanded(
                        child: j < itens.length ? itens[j] : const SizedBox(),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CartaoIndicador extends StatelessWidget {
  const _CartaoIndicador(this.medicoes, {required this.selecionado});

  final List<Medicao> medicoes;
  final bool selecionado;

  @override
  Widget build(BuildContext context) {
    final atual = medicoes.last.resultado;
    final anterior = medicoes[medicoes.length - 2].resultado;

    return Cartao(
      selecionado: selecionado,
      aoTocar: () => context.go('/indicador/${atual.codigo}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(atual.nome, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Valor(atual),
          const Spacer(),
          const SizedBox(height: 8),
          BarraDeFaixa(atual),
          const SizedBox(height: 4),
          Etiqueta(atual.classificacao),
          TextoSecundario(textoDaMudanca(atual, anterior, 'o anterior')),
        ],
      ),
    );
  }
}

class _CartaoExame extends StatelessWidget {
  const _CartaoExame(this.exame, {required this.selecionado});

  final Exame exame;
  final bool selecionado;

  String get _resumo {
    final resultados = exame.resultados;
    final fora = resultados.where((r) => r.foraDaFaixa).length;
    if (exame.pendente) return 'Aguardando o laboratório';
    if (resultados.isEmpty) return 'Sem resultados';
    if (fora > 0) return '$fora de ${resultados.length} fora da faixa';
    if (resultados.every((r) => r.classificacao == Classificacao.dentro)) {
      return 'Dentro da faixa';
    }
    if (resultados.length == 1) return textoDoResultado(resultados.single);
    return 'Ver resultados';
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final atencao =
        !exame.pendente && exame.resultados.any((r) => r.foraDaFaixa);

    return Cartao(
      selecionado: selecionado,
      aoTocar: () => context.go('/exame/${exame.id}'),
      child: Row(
        children: [
          Tubo(exame.codigo),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exame.nome,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  _resumo,
                  style: TextStyle(
                    color: atencao ? cores.tertiary : cores.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: cores.onSurfaceVariant),
        ],
      ),
    );
  }
}
