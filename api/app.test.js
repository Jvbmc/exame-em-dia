import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { after, before, beforeEach, test } from 'node:test';

// Um Supabase de mentira, para testar sem internet.
let supabase, api, pedido, resposta;
const iniciar = async (atendente) => {
  const servidor = createServer(atendente);
  await new Promise((pronto) => servidor.listen(0, pronto));
  return { servidor, url: `http://localhost:${servidor.address().port}` };
};

before(async () => {
  supabase = await iniciar((req, res) => {
    pedido = req;
    res.writeHead(resposta.status).end(JSON.stringify(resposta.corpo));
  });
  process.env.SUPABASE_URL = supabase.url;
  const { atender } = await import('./app.js');
  api = await iniciar(atender);
});
after(() => [supabase, api].forEach(({ servidor }) => servidor.close()));
beforeEach(() => (pedido = undefined));

const buscar = (headers) => fetch(`${api.url}/fhir/Patient/$everything`, { headers });
const comToken = { authorization: 'Bearer token-do-paciente' };

test('devolve os exames em um Bundle FHIR', async () => {
  resposta = { status: 200, corpo: [{ recurso: { resourceType: 'Observation', id: 'a' } }] };
  const r = await buscar(comToken);
  assert.equal(r.status, 200);
  assert.equal(r.headers.get('cache-control'), 'no-store');
  assert.deepEqual(await r.json(), {
    resourceType: 'Bundle',
    type: 'searchset',
    total: 1,
    entry: [{ resource: { resourceType: 'Observation', id: 'a' } }],
  });
});

test('repassa o token do paciente, para o RLS valer', async () => {
  resposta = { status: 200, corpo: [] };
  await buscar(comToken);
  assert.equal(pedido.headers.authorization, 'Bearer token-do-paciente');
});

test('sem login, nem consulta o banco', async () => {
  assert.equal((await buscar()).status, 401);
  assert.equal(pedido, undefined);
});

test('recusa sessão expirada', async () => {
  resposta = { status: 401, corpo: {} };
  assert.equal((await buscar(comToken)).status, 401);
});

for (const status of [206, 500]) {
  test(`não entrega exames quando o banco responde ${status}`, async () => {
    resposta = { status, corpo: [] };
    assert.equal((await buscar(comToken)).status, 502);
  });
}

test('só atende os endereços conhecidos', async () => {
  assert.equal((await fetch(`${api.url}/outro`)).status, 404);
  assert.equal((await fetch(`${api.url}/saude`)).status, 200);
});
