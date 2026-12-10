import 'package:exame_em_dia/features/exames/dados/exames_repositorio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('busca os exames na API com o token do paciente', () async {
    late http.Request pedido;
    final exames = await examesDaApi(
      MockClient((r) async {
        pedido = r;
        return http.Response('{"resourceType":"Bundle","entry":[]}', 200);
      }),
      'abc',
    );
    expect(exames, isEmpty);
    expect(pedido.url.path, r'/fhir/Patient/$everything');
    expect(pedido.headers['Authorization'], 'Bearer abc');
  });

  test('não confunde erro da API com lista vazia', () {
    expect(
      examesDaApi(MockClient((_) async => http.Response('{}', 502)), 'abc'),
      throwsA(isA<http.ClientException>()),
    );
  });
}
