import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'features/acesso/acesso.dart';
import 'features/acesso/entrar.dart';
import 'features/exames/dados/exames_repositorio.dart';
import 'features/exames/dominio/evolucao.dart';
import 'features/exames/dominio/exame.dart';
import 'features/exames/telas/componentes.dart';
import 'features/exames/telas/evolucao_indicador.dart';
import 'features/exames/telas/laudo.dart';
import 'features/exames/telas/lista_exames.dart';
import 'tema.dart';

Future<void> main() async {
  await Supabase.initialize(
    url: 'https://vhvyybxhvlslyymrclnf.supabase.co',
    // Chave pública: quem protege os exames é o RLS do banco.
    publishableKey: 'sb_publishable_oTrK_jI0amadeOEA9eoQ6w_kO_vRWch',
  );
  runApp(
    // Sem repetição automática: a tela de erro oferece "Tentar de novo".
    ProviderScope(retry: (_, _) => null, child: const ExameEmDiaApp()),
  );
}

class ExameEmDiaApp extends StatefulWidget {
  const ExameEmDiaApp({super.key});

  @override
  State<ExameEmDiaApp> createState() => _ExameEmDiaAppState();
}

class _ExameEmDiaAppState extends State<ExameEmDiaApp> {
  final _rotas = GoRouter(
    errorBuilder: (_, _) => const _NaoEncontrado(),
    routes: [
      ShellRoute(
        builder: (_, estado, tela) =>
            _Moldura(caminho: estado.uri.path, child: tela),
        routes: [
          _rota('/', _inicio, [
            _rota(
              'indicador/:codigo',
              (context, parametros, exames) =>
                  _indicador(parametros, exames, voltar: !telaLarga(context)),
            ),
            _rota(
              'exame/:id',
              (_, parametros, exames) {
                final id = parametros['id'];
                final exame = exames.where((e) => e.id == id).firstOrNull;
                return exame == null
                    ? const _NaoEncontrado()
                    : Laudo(exame, todos: exames);
              },
              [
                // Repetida aqui para que "voltar" leve ao laudo de origem.
                _rota(
                  'indicador/:codigo',
                  (_, parametros, exames) => _indicador(parametros, exames),
                ),
              ],
            ),
          ]),
        ],
      ),
    ],
  );

  static GoRoute _rota(
    String caminho,
    Widget Function(BuildContext, Map<String, String>, List<Exame>) tela, [
    List<GoRoute> filhas = const [],
  ]) => GoRoute(
    path: caminho,
    routes: filhas,
    pageBuilder: (context, estado) {
      final conteudo = _ComExames(
        (context, exames) => tela(context, estado.pathParameters, exames),
      );
      // Com a lista ao lado, a troca de detalhe é imediata.
      return telaLarga(context)
          ? NoTransitionPage(key: estado.pageKey, child: conteudo)
          : MaterialPage(key: estado.pageKey, child: conteudo);
    },
  );

  /// Em telas largas a lista já está na moldura; aqui vai o primeiro detalhe.
  static Widget _inicio(
    BuildContext context,
    Map<String, String> _,
    List<Exame> exames,
  ) {
    if (!telaLarga(context)) return ListaExames(exames);
    final primeiro = indicadoresAcompanhados(exames).firstOrNull;
    return primeiro == null
        ? const Pagina(titulo: '', filhos: [Text('Escolha um exame ao lado.')])
        : EvolucaoIndicador(primeiro);
  }

  static Widget _indicador(
    Map<String, String> parametros,
    List<Exame> exames, {
    bool voltar = true,
  }) {
    final codigo = parametros['codigo']!;
    final medicoes = evolucao(exames, codigo);
    return medicoes.isEmpty
        ? const _NaoEncontrado()
        : EvolucaoIndicador(medicoes, key: ValueKey(codigo), voltar: voltar);
  }

  @override
  void dispose() {
    _rotas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Exame em Dia',
      debugShowCheckedModeBanner: false,
      theme: tema(Brightness.light),
      darkTheme: tema(Brightness.dark),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: _rotas,
    );
  }
}

/// Pede o login e, em telas largas, mantém a lista ao lado do detalhe.
class _Moldura extends ConsumerWidget {
  const _Moldura({required this.caminho, required this.child});

  final String caminho;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(acessoProvider) == null) return const Entrar();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (telaLarga(context) && ref.watch(examesProvider) is AsyncData) ...[
          SizedBox(
            width: 408,
            child: _ComExames((_, exames) {
              final primeiro = indicadoresAcompanhados(exames).firstOrNull;
              return ListaExames(
                exames,
                selecionado: caminho == '/' && primeiro != null
                    ? '/indicador/${primeiro.last.resultado.codigo}'
                    : caminho,
              );
            }),
          ),
          const VerticalDivider(width: 1, thickness: 1),
        ],
        Expanded(child: child),
      ],
    );
  }
}

/// Espera os exames carregarem antes de montar a tela.
class _ComExames extends ConsumerWidget {
  const _ComExames(this.tela);

  final Widget Function(BuildContext, List<Exame>) tela;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(examesProvider)) {
        AsyncData(:final value) => tela(context, value),
        AsyncError(isLoading: false) => Pagina(
          titulo: 'Exame em Dia',
          acoes: const [BotaoSair()],
          filhos: [
            const Text(
              'Não foi possível carregar os exames. Verifique a conexão ou '
              'saia e entre de novo.',
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                onPressed: () => ref.invalidate(examesProvider),
                child: const Text('Tentar de novo'),
              ),
            ),
          ],
        ),
        _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
      };
}

class _NaoEncontrado extends StatelessWidget {
  const _NaoEncontrado();

  @override
  Widget build(BuildContext context) => Pagina(
    titulo: 'Página não encontrada',
    filhos: [
      const Text('Este exame não existe ou o link está incorreto.'),
      const SizedBox(height: 16),
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton(
          onPressed: () => context.go('/'),
          child: const Text('Ver meus exames'),
        ),
      ),
    ],
  );
}
