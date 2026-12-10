import 'package:exame_em_dia/features/exames/dados/exames_repositorio.dart';
import 'package:exame_em_dia/features/exames/dominio/exame.dart';
import 'package:exame_em_dia/main.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<Exame> exames;
  setUpAll(() async => exames = await ExamesRepositorio().listar());

  // Um estouro de layout faz o teste falhar sozinho.
  for (final (nome, tela, letra) in [
    ('celular', const Size(360, 800), 1.0),
    ('celular com letra grande', const Size(360, 800), 2.0),
    ('desktop', const Size(1440, 900), 1.0),
  ]) {
    testWidgets('vai da lista ao laudo e à evolução: $nome', (tester) async {
      tester.view
        ..physicalSize = tela
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = letra;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [examesProvider.overrideWith((ref) async => exames)],
          child: const ExameEmDiaApp(),
        ),
      );
      await tester.pumpAndSettle();

      final lista = find.byType(Scrollable).first;
      final laudo = find.text('Perfil lipídico');
      while (laudo.evaluate().isEmpty) {
        await tester.drag(lista, const Offset(0, -200));
        await tester.pump();
      }
      await tester.ensureVisible(laudo.first);
      await tester.pumpAndSettle();
      await tester.tap(laudo.first);
      await tester.pumpAndSettle();
      expect(find.text('Coletado em 20 nov. 2026'), findsOneWidget);
      expect(find.text('Acima da faixa'), findsOneWidget);

      await tester.tap(find.text('Colesterol total'));
      await tester.pumpAndSettle();
      expect(find.byType(LineChart), findsOneWidget);

      await tester.tap(find.byTooltip('Voltar').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('Coletado em 20 nov. 2026'), findsOneWidget);
    });
  }

  testWidgets('avisa quando os exames não carregam', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          examesProvider.overrideWith(
            (ref) => Future.error(const FormatException('inválido')),
          ),
        ],
        child: const ExameEmDiaApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Não foi possível ler'), findsOneWidget);
  });
}
