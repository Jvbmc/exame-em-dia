# Exame em Dia

App Flutter para acompanhar a evolução de exames laboratoriais.

**[Abrir no navegador](https://jvbmc.github.io/exame-em-dia/)** · **[Baixar para Android](https://github.com/Jvbmc/exame-em-dia/releases/latest)**

Toque em **Ver demonstração** para usar sem cadastro.

<img src="docs/demonstracao.gif" width="300" alt="Demonstração no celular: lista de exames, gráfico de evolução e seleção de medições">

> **Feito com IA como ferramenta.** Defini o produto, o escopo e as decisões; usei o Claude Code para desenvolver.
>
> **Feito à mão, para aprender:** [Tela de Login](https://github.com/Jvbmc/Tela-de-Login-FLutter) e [Gerenciador de Tarefas](https://github.com/Jvbmc/gerenciador).

## Aviso

Todos os dados são fictícios. O app não faz diagnóstico e não substitui a avaliação de um profissional de saúde. Projeto independente, sem vínculo com empresas do setor.

## Como funciona

```text
App Flutter → API em Node.js → Supabase (PostgreSQL)
```

O app entra pelo Supabase e recebe um token. A API repassa esse token ao banco, que só devolve os exames daquele paciente (RLS), e responde no padrão FHIR: `GET /fhir/Patient/$everything`.

A demonstração usa dados locais e funciona sem login.

![Versão para computador, com a lista ao lado do gráfico](docs/desktop.png)

- **App:** Flutter, Riverpod, GoRouter e fl_chart
- **API:** Node.js, sem dependências
- **Banco e login:** Supabase
- **Publicação:** GitHub Actions roda os testes e publica o site a cada mudança; a API fica no Render e, sem uso, pode demorar até um minuto para responder ao primeiro login

## Rodar

```bash
flutter pub get
flutter run -d chrome
flutter test
```

A API não tem dependências; precisa só do Node 22 ou mais novo:

```bash
cd api
npm start
npm test
```

Para o app usar a API local, rode `flutter run -d chrome --dart-define=API_URL=http://localhost:3000`.

Para usar outro Supabase, rode os arquivos de [supabase/](supabase/) no SQL Editor, na ordem, e troque a URL e a chave pública em `lib/main.dart` e nas variáveis `SUPABASE_URL` e `SUPABASE_CHAVE_PUBLICA` da API.
