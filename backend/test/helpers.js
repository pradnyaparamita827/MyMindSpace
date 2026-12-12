// Peralatan uji: database TIRUAN yang mencatat setiap query, plus server HTTP sungguhan.
// Tidak butuh PostgreSQL. Yang diuji: routing, token, validasi, urutan parameter SQL,
// bentuk JSON, dan penanganan error. (Isi SQL diuji nyata hanya di PostgreSQL asli.)
process.env.JWT_SECRET = 'rahasia-untuk-pengujian-saja-1234567890';
process.env.ENABLE_DEMO_ACCOUNT = 'true'; // agar fitur data contoh tetap bisa diuji

const path = require('path');

const USER = { id: '11111111-1111-4111-8111-111111111111', name: 'Rina', email: 'rina@test.com' };
const DEMO_USER = { id: '22222222-2222-4222-8222-222222222222', name: 'Rina', email: 'demo@mymindspace.com' };

const calls = []; // { sql, params }
const state = { user: USER, respond: null, revoked: false };
const AUTH_SQL = /FROM users u WHERE u\.id = \$1/; // query pemeriksaan token oleh middleware

function fakeResult(sql, params) {
  // Pemeriksaan token oleh middleware selalu dijawab lebih dulu, tidak bisa ditimpa tes.
  if (AUTH_SQL.test(sql)) {
    return { rows: state.user ? [{ ...state.user, revoked: state.revoked }] : [], rowCount: 1 };
  }
  if (state.respond) {
    const custom = state.respond(sql, params);
    if (custom) return custom;
  }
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
const dataCalls = () => calls.filter((c) => !AUTH_SQL.test(c.sql));

function reset() {
  calls.length = 0;
  state.user = USER;
  state.respond = null;
  state.revoked = false;
}

async function call(base, method, url, { body, token = sign(USER.id), raw, headers: extra = {} } = {}) {
  const headers = { 'Content-Type': 'application/json', ...extra };
  if (token) headers.Authorization = `Bearer ${token}`;
  const res = await fetch(base + url, {
    method,
    headers,
    body: method === 'GET' || method === 'HEAD' ? undefined
      : raw ?? (body === undefined ? undefined : JSON.stringify(body)),
  });
  let json = null;
  try { json = await res.json(); } catch { /* tanpa isi */ }
  return { status: res.status, json, headers: res.headers };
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
