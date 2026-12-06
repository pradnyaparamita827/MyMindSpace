// Peralatan uji: database TIRUAN yang mencatat setiap query, plus server HTTP sungguhan.
// Tidak butuh PostgreSQL. Yang diuji: routing, token, validasi, urutan parameter SQL,
// bentuk JSON, dan penanganan error. (Isi SQL diuji nyata hanya di PostgreSQL asli.)
process.env.JWT_SECRET = 'rahasia-untuk-pengujian-saja-1234567890';

const path = require('path');

const USER = { id: '11111111-1111-4111-8111-111111111111', name: 'Rina', email: 'rina@test.com' };
const DEMO_USER = { id: '22222222-2222-4222-8222-222222222222', name: 'Rina', email: 'demo@mymindspace.com' };

const calls = []; // { sql, params }
const state = { user: USER, respond: null };

function fakeResult(sql, params) {
  if (state.respond) {
    const custom = state.respond(sql, params);
    if (custom) return custom;
  }
  if (/FROM users WHERE id = \$1/.test(sql)) return { rows: [state.user], rowCount: 1 };
  return { rows: [], rowCount: 0 };
}

const fakeDb = {
  pool: { end: async () => {} },
  async query(sql, params = []) {
    calls.push({ sql, params });
    return fakeResult(sql, params);
  },
  async withTransaction(fn) {
    calls.push({ sql: 'BEGIN', params: [] });
    const tx = {
      async query(sql, params = []) {
        calls.push({ sql, params, tx: true });
        return fakeResult(sql, params);
      },
    };
    try {
      const out = await fn(tx);
      calls.push({ sql: 'COMMIT', params: [] });
      return out;
    } catch (e) {
      calls.push({ sql: 'ROLLBACK', params: [] });
      throw e;
    }
  },
  async testConnection() { return { now: new Date().toISOString(), db: 'test' }; },
  async checkSchema() { return null; },
};

const dbPath = require.resolve('../src/config/db');
require.cache[dbPath] = { id: dbPath, filename: dbPath, loaded: true, exports: fakeDb };

const app = require('../src/app');
const { sign } = require('../src/utils/token');

let server;
async function start() {
  await new Promise((resolve) => { server = app.listen(0, resolve); });
  return `http://127.0.0.1:${server.address().port}`;
}
const stop = () => new Promise((resolve) => server.close(resolve));

// Query yang dijalankan controller (tanpa query pemeriksaan token oleh middleware).
const dataCalls = () => calls.filter((c) => !/FROM users WHERE id = \$1/.test(c.sql));

function reset() {
  calls.length = 0;
  state.user = USER;
  state.respond = null;
}

async function call(base, method, url, { body, token = sign(USER.id), raw } = {}) {
  const headers = { 'Content-Type': 'application/json' };
  if (token) headers.Authorization = `Bearer ${token}`;
  const res = await fetch(base + url, {
    method,
    headers,
    body: method === 'GET' || method === 'HEAD' ? undefined
      : raw ?? (body === undefined ? undefined : JSON.stringify(body)),
  });
  let json = null;
  try { json = await res.json(); } catch { /* tanpa isi */ }
  return { status: res.status, json };
}

// Setiap $n di SQL harus punya parameter, dan sebaliknya (tidak ada yang tersisa/kurang).
function placeholderProblems() {
  const problems = [];
  for (const { sql, params } of calls) {
    const used = [...sql.matchAll(/\$(\d+)/g)].map((m) => Number(m[1]));
    const max = used.length ? Math.max(...used) : 0;
    if (max !== params.length) problems.push(`max $n=${max} tapi params=${params.length}: ${sql.slice(0, 70)}`);
    for (let i = 1; i <= max; i++) if (!used.includes(i)) problems.push(`$${i} tidak dipakai: ${sql.slice(0, 70)}`);
  }
  return problems;
}

module.exports = { dataCalls, USER, DEMO_USER, calls, state, start, stop, reset, call, sign, placeholderProblems };
