const PROJETO = process.env.SUPABASE_URL ?? 'https://vhvyybxhvlslyymrclnf.supabase.co';
// Chave pública: sozinha não dá acesso a nenhum exame.
const CHAVE =
  process.env.SUPABASE_CHAVE_PUBLICA ?? 'sb_publishable_oTrK_jI0amadeOEA9eoQ6w_kO_vRWch';

export async function atender(req, res) {
  const responder = (status, corpo) => {
    res.writeHead(status, {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Headers': 'Authorization',
      'Cache-Control': 'no-store',
      'Content-Type': 'application/fhir+json; charset=utf-8',
    });
    res.end(corpo && JSON.stringify(corpo));
  };
  const falhar = (status, codigo, mensagem) =>
    responder(status, {
      resourceType: 'OperationOutcome',
      issue: [{ severity: 'error', code: codigo, diagnostics: mensagem }],
    });

  if (req.method === 'OPTIONS') return responder(204);

  const caminho = req.url.split('?')[0];
  if (caminho === '/saude') return responder(200, { status: 'ok' });
  // Operação padrão do FHIR: tudo o que pertence ao paciente conectado.
  if (caminho !== '/fhir/Patient/$everything') {
    return falhar(404, 'not-found', 'Endereço não encontrado');
  }
  if (req.method !== 'GET') return falhar(405, 'not-supported', 'Use GET');

  const { authorization } = req.headers;
  if (!authorization?.startsWith('Bearer ')) return falhar(401, 'login', 'Entre na sua conta');

  try {
    responder(200, await exames(authorization));
  } catch (erro) {
    if (erro.status === 401) return falhar(401, 'login', 'Sessão inválida ou expirada');
    console.error(erro);
    falhar(502, 'transient', 'Não foi possível consultar os exames');
  }
}

// O token do paciente segue até o Supabase, que confere o login e aplica o RLS.
async function exames(authorization) {
  const resposta = await fetch(`${PROJETO}/rest/v1/recursos_fhir?select=recurso&order=tipo,id`, {
    headers: { apikey: CHAVE, authorization, prefer: 'count=exact' },
    signal: AbortSignal.timeout(10_000),
  });
  // O 206 indica que o banco cortou a lista; um histórico incompleto não pode passar por completo.
  if (resposta.status !== 200) {
    throw Object.assign(new Error(`Supabase respondeu ${resposta.status}`), {
      status: resposta.status,
    });
  }
  const linhas = await resposta.json();
  return {
    resourceType: 'Bundle',
    type: 'searchset',
    total: linhas.length,
    entry: linhas.map(({ recurso }) => ({ resource: recurso })),
  };
}
