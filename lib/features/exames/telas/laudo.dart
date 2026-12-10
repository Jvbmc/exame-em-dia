import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../dominio/evolucao.dart';
import '../dominio/exame.dart';
import 'componentes.dart';

class Laudo extends StatelessWidget {
  const Laudo(this.exame, {super.key, required this.todos});

  final Exame exame;
  final List<Exame> todos;

  @override
  Widget build(BuildContext context) {
    return Pagina(
      titulo: exame.nome,
      voltar: !telaLarga(context),
      filhos: [
        TextoSecundario('Coletado em ${formatarData(exame.data)}'),
        const SizedBox(height: 16),
        if (exame.pendente)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Text('O laboratório ainda não liberou o laudo final.'),
          ),
        for (final resultado in exame.resultados)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _CartaoResultado(
              resultado,
              aoTocar: evolucao(todos, resultado.codigo).length < 2
                  ? null
                  : () => context.go(
                      '/exame/${exame.id}/indicador/${resultado.codigo}',
                    ),
            ),
          ),
      ],
    );
  }
}

class _CartaoResultado extends StatelessWidget {
  const _CartaoResultado(this.resultado, {this.aoTocar});

  final Resultado resultado;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final faixa = textoDaFaixa(resultado);
    return Cartao(
      aoTocar: aoTocar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            resultado.nome,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [Valor(resultado), Etiqueta(resultado.classificacao)],
          ),
          if (faixa != null) ...[
            const SizedBox(height: 8),
            BarraDeFaixa(resultado),
            const SizedBox(height: 4),
            TextoSecundario(faixa),
          ],
          if (aoTocar != null) ...[
            const SizedBox(height: 8),
            Text(
              'Ver evolução',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
