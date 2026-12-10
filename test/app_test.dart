import 'package:exame_em_dia/features/acesso/acesso.dart';
import 'package:exame_em_dia/features/exames/dados/exames_repositorio.dart';
import 'package:exame_em_dia/features/exames/dominio/exame.dart';
import 'package:exame_em_dia/features/exames/telas/laudo.dart';
import 'package:exame_em_dia/features/exames/telas/lista_exames.dart';
import 'package:exame_em_dia/main.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<Exame> exames;
  setUpAll(() async => exames = await examesDeDemonstracao());

  Future<void> abrir(WidgetTester tester, Size tela, [double letra = 1]) async {
    tester.view
      ..physicalSize = tela
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = letra;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          acessoProvider.overrideWith(_AcessoDeTeste.new),
          examesProvider.overrideWith((ref) async => exames),
        ],
        child: const ExameEmDiaApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tocarEm(WidgetTester tester, Finder alvo) async {
    while (alvo.evaluate().isEmpty) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
      await tester.pump();
    }
    await tester.ensureVisible(alvo.first);
    await tester.pumpAndSettle();
    await tester.tap(alvo.first);
    await tester.pumpAndSettle();
  }

  const celular = Size(360, 800);
  const desktop = Size(1440, 900);

  // Um estouro de layout faz o teste falhar sozinho.
  for (final letra in [1.0, 2.0]) {
    testWidgets('celular, letra $letra: lista, laudo, evolução e volta', (
      tester,
    ) async {
      await abrir(tester, celular, letra);

      await tocarEm(tester, find.text('Perfil lipídico'));
      expect(find.text('Coletado em 20 nov. 2026'), findsOneWidget);
      expect(find.text('Acima da faixa'), findsOneWidget);

      await tocarEm(tester, find.text('Colesterol total'));
      expect(find.byType(LineChart), findsOneWidget);

      await tocarEm(tester, find.byTooltip('Voltar').hitTestable());
      expect(find.byType(Laudo), findsOneWidget);
    });
  }

  testWidgets('desktop: a lista fica ao lado do detalhe', (tester) async {
    await abrir(tester, desktop);
    expect(find.byType(ListaExames), findsOneWidget);
    expect(find.byType(LineChart), findsOneWidget);

    await tocarEm(tester, find.text('Perfil lipídico'));
    expect(find.byType(ListaExames), findsOneWidget);
    expect(find.text('Coletado em 20 nov. 2026'), findsOneWidget);
    expect(find.byTooltip('Voltar'), findsNothing);

    await tocarEm(
      tester,
      find.descendant(of: find.byType(Laudo), matching: find.text('LDL')),
    );
    expect(find.byType(LineChart), findsOneWidget);
    expect(find.byTooltip('Voltar'), findsOneWidget);
  });

  testWidgets('mantém a tela aberta quando a janela muda de tamanho', (
    tester,
  ) async {
    await abrir(tester, desktop);
    await tocarEm(tester, find.text('Perfil lipídico'));

    tester.view.physicalSize = celular;
    await tester.pumpAndSettle();
    expect(find.byType(ListaExames), findsNothing);
    expect(find.text('Coletado em 20 nov. 2026'), findsOneWidget);
    expect(find.byTooltip('Voltar'), findsOneWidget);
  });

  testWidgets('destaca a medição escolhida no histórico', (tester) async {
    await abrir(tester, celular);
    await tocarEm(tester, find.text('Colesterol total'));
    expect(find.text('-9 desde 12 mar. 2026'), findsOneWidget);

    await tocarEm(tester, find.text('10 mar. 2025'));
    expect(find.text('Primeira medição'), findsOneWidget);
  });

  testWidgets('avisa quando os exames não carregam e tenta de novo', (
    tester,
  ) async {
    var falhar = true;
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          acessoProvider.overrideWith(_AcessoDeTeste.new),
          examesProvider.overrideWith(
            (ref) => falhar
                ? Future.error(const FormatException('inválido'))
                : Future.value(exames),
          ),
        ],
        child: const ExameEmDiaApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Não foi possível carregar'), findsOneWidget);

    falhar = false;
    await tocarEm(tester, find.text('Tentar de novo'));
    expect(find.byType(ListaExames), findsOneWidget);
  });

  testWidgets('sair leva ao login e a demonstração traz os exames de volta', (
    tester,
  ) async {
    await abrir(tester, celular, 2);
    await tocarEm(tester, find.byTooltip('Sair'));
    expect(find.byType(ListaExames), findsNothing);

    await tocarEm(tester, find.text('Entrar'));
    expect(find.text('Informe o e-mail'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'a@example.com');
    await tester.enterText(find.byType(TextField).last, 'errada');
    await tocarEm(tester, find.text('Entrar'));
    expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);

    await tocarEm(tester, find.text('Ver demonstração'));
    expect(find.byType(ListaExames), findsOneWidget);
  });
}

class _AcessoDeTeste extends Acesso {
  @override
  String? build() => demonstracao;

  @override
  Future<void> entrar(String email, String senha) =>
      throw const AuthException('', code: 'invalid_credentials');

  @override
  Future<void> sair() async => state = null;
}
