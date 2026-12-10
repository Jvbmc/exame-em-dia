import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Quem está usando o app: o id do paciente, [demonstracao] ou ninguém (null).
const demonstracao = 'demonstracao';

class Acesso extends Notifier<String?> {
  GoTrueClient get _auth => Supabase.instance.client.auth;

  @override
  String? build() {
    final escuta = _auth.onAuthStateChange.listen((evento) {
      final paciente = evento.session?.user.id;
      if (paciente != null || state != demonstracao) state = paciente;
    }, onError: (_) {}); // Renovar a sessão sem internet falha; tenta depois.
    ref.onDispose(escuta.cancel);
    return _auth.currentUser?.id;
  }

  Future<void> entrar(String email, String senha) =>
      _auth.signInWithPassword(email: email, password: senha);

  void verDemonstracao() => state = demonstracao;

  Future<void> sair() async {
    state = null;
    try {
      await _auth.signOut();
    } catch (_) {
      // Sem internet, a sessão já foi apagada deste aparelho.
    }
  }

  /// Token da sessão atual, renovado se já venceu.
  Future<String> token() async {
    var sessao = _auth.currentSession;
    if (sessao?.isExpired ?? false) {
      sessao = (await _auth.refreshSession()).session;
    }
    if (sessao == null) throw const AuthException('Sem sessão');
    return sessao.accessToken;
  }
}

final acessoProvider = NotifierProvider<Acesso, String?>(Acesso.new);
