import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'features/exames/dados/exames_repositorio.dart';
import 'features/exames/dominio/evolucao.dart';
import 'features/exames/dominio/exame.dart';
import 'features/exames/telas/componentes.dart';
import 'features/exames/telas/evolucao_indicador.dart';
import 'features/exames/telas/laudo.dart';
import 'features/exames/telas/lista_exames.dart';
import 'tema.dart';

void main() {
  runApp(
    // Os dados são locais: se falharem, tentar de novo não muda nada.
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
      GoRoute(
        path: '/',
        builder: (_, _) => _ComExames(ListaExames.new),
        routes: [
          _rotaIndicador(),
          GoRoute(
            path: 'exame/:id',
            builder: (_, estado) => _ComExames((exames) {
              final id = estado.pathParameters['id'];
              final exame = exames.where((e) => e.id == id).firstOrNull;
              return exame == null
                  ? const _NaoEncontrado()
                  : Laudo(exame, todos: exames);
            }),
            routes: [_rotaIndicador()],
          ),
        ],
      ),
    ],
  );

  /// Existe em dois lugares para que "voltar" leve à tela de origem.
  static GoRoute _rotaIndicador() => GoRoute(
    path: 'indicador/:codigo',
    builder: (_, estado) => _ComExames((exames) {
      final medicoes = evolucao(exames, estado.pathParameters['codigo']!);
      return medicoes.isEmpty
          ? const _NaoEncontrado()
          : EvolucaoIndicador(medicoes);
    }),
  );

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

/// Espera os exames carregarem antes de montar a tela.
class _ComExames extends ConsumerWidget {
  const _ComExames(this.tela);

  final Widget Function(List<Exame>) tela;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(examesProvider)) {
        AsyncData(:final value) => tela(value),
        AsyncError() => const Pagina(
          titulo: 'Exame em Dia',
          filhos: [Text('Não foi possível ler os exames. Reabra o app.')],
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
