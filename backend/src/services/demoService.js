// Akun demo + data contoh, disimpan di PostgreSQL (bukan lagi di memori HP).
// Dipakai oleh: server.js (membuat akun demo saat server menyala),
// POST /api/demo/seed (dipanggil Flutter), dan scripts/seed-demo.js.
const bcrypt = require('bcryptjs');
const db = require('../config/db');

const DEMO = { name: 'Rina', email: 'demo@mymindspace.com', password: '123456' };

// Zona waktu bawaan untuk membuat "hari ini" pada data contoh: WIB = UTC+7.
// Flutter mengirim zona waktu HP yang sebenarnya, jadi ini hanya cadangan
// (mis. saat dijalankan dari script).
const DEFAULT_TZ_OFFSET_MINUTES = Number(process.env.DEFAULT_TZ_OFFSET_MINUTES ?? 420);

const REFLECTION_QUESTIONS = [
  ['q_memorable', 'Apa momen yang paling berkesan hari ini?'],
  ['q_comfort', 'Apa yang membuatmu merasa nyaman hari ini?'],
  ['q_challenge', 'Tantangan apa yang kamu hadapi hari ini?'],
  ['q_improve', 'Apa yang ingin kamu lakukan lebih baik besok?'],
  ['q_grateful', 'Apa yang kamu syukuri hari ini?'],
  ['q_learned', 'Apa yang kamu pelajari tentang dirimu hari ini?'],
];

// Akun demo memakai password yang diketahui umum, jadi otomatis MATI saat
// NODE_ENV=production kecuali ENABLE_DEMO_ACCOUNT=true diisi dengan sengaja.
const enabled = () => {
  const flag = process.env.ENABLE_DEMO_ACCOUNT;
  if (flag === 'true') return true;
  if (flag === 'false') return false;
  return process.env.NODE_ENV !== 'production';
};

// ---------- pembuat data contoh (fungsi murni, mudah diuji) ----------

// Pengacak dengan seed tetap, supaya data contoh selalu sama.
function mulberry32(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const pad = (n) => String(n).padStart(2, '0');

// Hari ke-`offset` sebelum hari ini, menurut zona waktu pengguna.
function makeCalendar(tzOffsetMinutes, now = Date.now()) {
  const local = new Date(now + tzOffsetMinutes * 60000);
  const y = local.getUTCFullYear();
  const m = local.getUTCMonth();
  const d = local.getUTCDate();
  return function dayAgo(offset, hour = 0, minute = 0) {
    const day = new Date(Date.UTC(y, m, d - offset));
    const yy = day.getUTCFullYear();
    const mm = day.getUTCMonth();
    const dd = day.getUTCDate();
    return {
      dateKey: `${yy}-${pad(mm + 1)}-${pad(dd)}`,
      compact: `${yy}${pad(mm + 1)}${pad(dd)}`,
      dayOfYear: Math.round((Date.UTC(yy, mm, dd) - Date.UTC(yy, 0, 1)) / 86400000),
      // jam dinding lokal -> waktu UTC sebenarnya
      at: new Date(Date.UTC(yy, mm, dd, hour, minute) - tzOffsetMinutes * 60000).toISOString(),
    };
  };
}

function buildDemoMoods(dayAgo) {
  const rng = mulberry32(42);
  const pick = (list) => list[Math.floor(rng() * list.length)];
  const pools = [
    ['happy'], ['calm'], ['neutral'], ['tired'], ['anxious'], ['stressed'],
    ['sad'], ['angry'], ['calm', 'happy'], ['anxious', 'tired'],
    ['stressed', 'tired'], ['neutral', 'tired'],
  ];
  const triggerIds = ['academic', 'work', 'family', 'social', 'health', 'personal', 'other'];
  const notes = [
    'Hari yang sibuk tapi masih terkendali.',
    'Butuh waktu tenang sebentar.',
    'Ngobrol dengan teman dan jadi lebih lega.',
    'Tugas menumpuk.',
    'Semalam tidur larut.',
    null,
    null,
  ];

  const make = (id, type, day) => {
    const triggers = new Set([pick(triggerIds)]);
    if (rng() < 0.4) triggers.add(pick(triggerIds));
    return {
      id,
      type,
      emotions: pick(pools),
      intensity: 1 + Math.floor(rng() * 5),
      triggers: [...triggers],
      note: pick(notes),
      dateKey: day.dateKey,
      createdAt: day.at,
      updatedAt: day.at,
    };
  };

  const entries = [];
  for (let offset = 1; offset <= 28; offset++) {
    if (offset > 2 && rng() < 0.2) continue; // beberapa hari dibiarkan kosong
    const dailyAt = dayAgo(offset, 8 + Math.floor(rng() * 3), Math.floor(rng() * 60));
    entries.push(make(`daily_${dailyAt.compact}`, 'daily', dailyAt));
    if (rng() < 0.35) {
      const quickAt = dayAgo(offset, 14 + Math.floor(rng() * 6), Math.floor(rng() * 60));
      entries.push(make(`quick_${quickAt.compact}_demo`, 'quick', quickAt));
    }
  }
  return entries;
}

function buildDemoJournals(dayAgo) {
  const yesterday = dayAgo(1, 21, 15);
  return [
    {
      id: 'journal_demo_1',
      title: 'Hari yang panjang',
      content:
        'Hari ini terasa lebih berat dari biasanya. Ada tiga tenggat dan hampir tidak sempat ' +
        'istirahat. Menulis ini membantuku sedikit melambat.',
      moodEntryId: `daily_${yesterday.compact}`,
      createdAt: yesterday.at,
    },
    {
      id: 'journal_demo_2',
      title: 'Hal-hal kecil yang baik',
      content:
        'Ngopi bareng teman, selesai membaca satu bab buku, dan cuacanya enak di sore hari.',
      moodEntryId: null,
      createdAt: dayAgo(4, 20, 15).at,
    },
    {
      id: 'journal_demo_3',
      title: 'Memikirkan minggu depan',
      content:
        'Aku ingin mengatur waktu belajar lebih baik supaya tidak terburu-buru. ' +
        'Mungkin mulai dengan satu target kecil setiap pagi.',
      moodEntryId: null,
      createdAt: dayAgo(9, 22, 15).at,
    },
  ];
}

function buildDemoReflections(dayAgo) {
  const answers = [
    'Menyelesaikan tugas sebelum tenggat.',
    'Sore yang tenang dengan teh dan musik.',
    'Mengatur waktu antara kuliah dan istirahat.',
  ];
  return answers.map((answer, i) => {
    const day = dayAgo(i + 1, 21, 0);
    const [questionId, question] = REFLECTION_QUESTIONS[day.dayOfYear % REFLECTION_QUESTIONS.length];
    return {
      id: `reflection_demo_${i}`,
      questionId,
      question,
      answer,
      dateKey: day.dateKey,
      createdAt: day.at,
    };
  });
}

// ---------- akses database ----------

// Membuat akun demo jika belum ada. Mengembalikan id pengguna demo (atau null
// jika akun demo dimatikan lewat ENABLE_DEMO_ACCOUNT=false).
async function ensureDemoUser() {
  if (!enabled()) return null;
  const found = await db.query('SELECT id FROM users WHERE LOWER(email) = $1', [DEMO.email]);
  if (found.rows[0]) return found.rows[0].id;

  const hash = await bcrypt.hash(DEMO.password, 10);
  await db.query(
    `INSERT INTO users (name, email, password_hash) VALUES ($1, $2, $3)
     ON CONFLICT (LOWER(email)) DO NOTHING`,
    [DEMO.name, DEMO.email, hash]
  );
  const again = await db.query('SELECT id FROM users WHERE LOWER(email) = $1', [DEMO.email]);
  return again.rows[0].id;
}

// Mengisi data contoh untuk satu pengguna. Tiap jenis data hanya diisi kalau
// pengguna belum punya data jenis itu, jadi aman dipanggil berulang kali dan
// tidak menimpa data yang sudah dibuat.
async function seedDemoData(userId, tzOffsetMinutes = DEFAULT_TZ_OFFSET_MINUTES) {
  const dayAgo = makeCalendar(tzOffsetMinutes);

  return db.withTransaction(async (tx) => {
    const isEmpty = async (table) => {
      const { rows } = await tx.query(
        `SELECT 1 FROM ${table} WHERE user_id = $1 LIMIT 1`,
        [userId]
      );
      return rows.length === 0;
    };
    const seeded = { moods: 0, journals: 0, reflections: 0 };

    if (await isEmpty('mood_entries')) {
      for (const e of buildDemoMoods(dayAgo)) {
        await tx.query(
          `INSERT INTO mood_entries
             (user_id, id, entry_type, emotions, intensity, triggers, note, date_key,
              created_at, updated_at)
           VALUES ($1, $2, $3, $4::text[], $5, $6::text[], $7, $8::date,
                   $9::timestamptz, $10::timestamptz)
           ON CONFLICT DO NOTHING`,
          [userId, e.id, e.type, e.emotions, e.intensity, e.triggers, e.note,
           e.dateKey, e.createdAt, e.updatedAt]
        );
        seeded.moods++;
      }
    }
    if (await isEmpty('journals')) {
      for (const j of buildDemoJournals(dayAgo)) {
        await tx.query(
          `INSERT INTO journals
             (user_id, id, title, content, mood_entry_id, created_at, updated_at)
           VALUES ($1, $2, $3, $4, $5, $6::timestamptz, $6::timestamptz)
           ON CONFLICT DO NOTHING`,
          [userId, j.id, j.title, j.content, j.moodEntryId, j.createdAt]
        );
        seeded.journals++;
      }
    }
    if (await isEmpty('reflections')) {
      for (const r of buildDemoReflections(dayAgo)) {
        await tx.query(
          `INSERT INTO reflections
             (user_id, id, question_id, question, answer, date_key, created_at, updated_at)
           VALUES ($1, $2, $3, $4, $5, $6::date, $7::timestamptz, $7::timestamptz)
           ON CONFLICT DO NOTHING`,
          [userId, r.id, r.questionId, r.question, r.answer, r.dateKey, r.createdAt]
        );
        seeded.reflections++;
      }
    }
    return seeded;
  });
}

module.exports = {
  DEMO,
  DEFAULT_TZ_OFFSET_MINUTES,
  enabled,
  ensureDemoUser,
  seedDemoData,
  // untuk pengujian
  makeCalendar,
  buildDemoMoods,
  buildDemoJournals,
  buildDemoReflections,
};
