# Exame em Dia

App Flutter para acompanhar a evolução de exames laboratoriais.

> **Feito com IA como ferramenta.** Defini o produto, o escopo e as decisões; usei o Claude Code para desenvolver.
>
> **Feito à mão, para aprender:** [Tela de Login](https://github.com/Jvbmc/Tela-de-Login-FLutter) e [Gerenciador de Tarefas](https://github.com/Jvbmc/gerenciador).

## Aviso

Todos os dados são fictícios. O app não faz diagnóstico e não substitui a avaliação de um profissional de saúde. Projeto independente, sem vínculo com empresas do setor.

## Andamento

- [x] Dados no padrão HL7 FHIR, regra de classificação e testes
- [x] Identidade visual e telas
- [x] Gráfico interativo, animações e versão desktop
- [x] API em Node.js com Supabase (login e PostgreSQL)
- [ ] Publicação web e APK

## Como funciona

```text
App Flutter → API em Node.js → Supabase (PostgreSQL)
```

O app entra pelo Supabase e recebe um token. A API repassa esse token ao banco, que só devolve os exames daquele paciente (RLS), e responde no padrão FHIR: `GET /fhir/Patient/$everything`.

A demonstração usa dados locais e funciona sem login.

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

Para usar outro Supabase, rode os arquivos de [supabase/](supabase/) no SQL Editor, na ordem, e troque a URL e a chave pública em `lib/main.dart` e nas variáveis `SUPABASE_URL` e `SUPABASE_CHAVE_PUBLICA` da API.
