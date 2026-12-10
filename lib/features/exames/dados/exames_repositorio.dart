import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../dominio/exame.dart';
import 'fhir_parser.dart';

/// Exames fictícios que acompanham o app.
class ExamesRepositorio {
  Future<List<Exame>> listar() async {
    final json = await rootBundle.loadString('assets/fhir/demonstracao.json');
    return examesDoBundle(jsonDecode(json) as Map<String, dynamic>);
  }
}

final examesProvider = FutureProvider((ref) => ExamesRepositorio().listar());
