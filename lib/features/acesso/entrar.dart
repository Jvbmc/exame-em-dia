import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../exames/telas/componentes.dart';
import 'acesso.dart';

class Entrar extends ConsumerStatefulWidget {
  const Entrar({super.key});

  @override
  ConsumerState<Entrar> createState() => _EntrarState();
}

class _EntrarState extends ConsumerState<Entrar> {
  final _formulario = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  bool _senhaVisivel = false;
  bool _entrando = false;
  String? _erro;

  @override
  void dispose() {
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (_entrando || !_formulario.currentState!.validate()) return;
    setState(() {
      _entrando = true;
      _erro = null;
    });
    String? erro;
    try {
      await ref
          .read(acessoProvider.notifier)
          .entrar(_email.text.trim(), _senha.text);
      TextInput.finishAutofillContext();
    } catch (e) {
      erro = switch (e is AuthException ? e.code : null) {
        'invalid_credentials' => 'E-mail ou senha incorretos.',
        'email_not_confirmed' => 'Confirme seu e-mail antes de entrar.',
        'over_request_rate_limit' =>
          'Muitas tentativas. Aguarde um pouco e tente de novo.',
        _ => 'Não foi possível entrar. Verifique a conexão e tente de novo.',
      };
    }
    if (!mounted) return;
    setState(() {
      _entrando = false;
      _erro = erro;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    const altura = Size.fromHeight(48);
    String? obrigatorio(String? texto, String campo) =>
        (texto ?? '').trim().isEmpty ? 'Informe $campo' : null;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Form(
                key: _formulario,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        spacing: 6,
                        children: [
                          Tubo('58410-2'),
                          Tubo('1558-6'),
                          Tubo('24331-1'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Semantics(
                        header: true,
                        child: const Text(
                          'Exame em Dia',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const TextoSecundario(
                        'Acompanhe a evolução dos seus exames.',
                      ),
                      const SizedBox(height: 32),
                      TextFormField(
                        controller: _email,
                        enabled: !_entrando,
                        decoration: const InputDecoration(
                          labelText: 'E-mail',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.username],
                        autocorrect: false,
                        validator: (texto) => obrigatorio(texto, 'o e-mail'),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _senha,
                        enabled: !_entrando,
                        obscureText: !_senhaVisivel,
                        decoration: InputDecoration(
                          labelText: 'Senha',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            tooltip: _senhaVisivel
                                ? 'Ocultar senha'
                                : 'Mostrar senha',
                            icon: Icon(
                              _senhaVisivel
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () =>
                                setState(() => _senhaVisivel = !_senhaVisivel),
                          ),
                        ),
                        autofillHints: const [AutofillHints.password],
                        validator: (texto) => obrigatorio(texto, 'a senha'),
                        onFieldSubmitted: (_) => _entrar(),
                      ),
                      if (_erro case final erro?) ...[
                        const SizedBox(height: 16),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            erro,
                            style: TextStyle(color: cores.error),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      FilledButton(
                        style: FilledButton.styleFrom(minimumSize: altura),
                        onPressed: _entrando ? null : _entrar,
                        child: Text(_entrando ? 'Entrando…' : 'Entrar'),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(minimumSize: altura),
                        onPressed: _entrando
                            ? null
                            : ref.read(acessoProvider.notifier).verDemonstracao,
                        child: const Text('Ver demonstração'),
                      ),
                      const SizedBox(height: 8),
                      const Center(
                        child: TextoSecundario('Dados fictícios, sem cadastro'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
