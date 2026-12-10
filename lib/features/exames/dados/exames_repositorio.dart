import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../acesso/acesso.dart';
import '../dominio/exame.dart';
import 'fhir_parser.dart';

const _api = String.fromEnvironment(
  'API_URL',
  defaultValue: 'https://exame-em-dia.onrender.com',
);

List<Exame> _ler(String json) =>
    examesDoBundle(jsonDecode(json) as Map<String, dynamic>);

/// Exames fictícios que acompanham o app.
Future<List<Exame>> examesDeDemonstracao() async =>
    _ler(await rootBundle.loadString('assets/fhir/demonstracao.json'));

/// Exames do paciente conectado, vindos da API em Node.
Future<List<Exame>> examesDaApi(http.Client cliente, String token) async {
  final resposta = await cliente
      .get(
        Uri.parse('$_api/fhir/Patient/\$everything'),
        headers: {'Authorization': 'Bearer $token'},
      )
      // Uma hospedagem gratuita pode levar quase um minuto para acordar.
      .timeout(const Duration(seconds: 70));
  if (resposta.statusCode != 200) {
    throw http.ClientException('A API respondeu ${resposta.statusCode}');
  }
  return _ler(utf8.decode(resposta.bodyBytes));
}

// Observa quem está conectado: trocou de paciente, os exames são relidos.
final examesProvider = FutureProvider((ref) async {
  if (ref.watch(acessoProvider) == demonstracao) return examesDeDemonstracao();
  final token = await ref.read(acessoProvider.notifier).token();
  final cliente = http.Client();
  ref.onDispose(cliente.close);
  return examesDaApi(cliente, token);
});
