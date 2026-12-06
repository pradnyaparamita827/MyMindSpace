// Validasi data catatan (mood, jurnal, refleksi, pengingat, aktivitas).
// Aturannya SAMA dengan yang dipakai di aplikasi Flutter (ViewModel), tetapi
// server tetap memeriksa ulang karena request bisa datang dari mana saja.
//
// Setiap fungsi melempar AppError(400, pesan) jika ada yang salah, atau
// mengembalikan objek data yang sudah bersih dan siap disimpan.
const AppError = require('./AppError');

// Nilai ini harus sama dengan emotions.dart dan triggers.dart (dan CHECK di schema.sql).
const EMOTION_IDS = ['happy', 'calm', 'neutral', 'sad', 'anxious', 'stressed', 'angry', 'tired'];
const TRIGGER_IDS = ['academic', 'work', 'family', 'social', 'health', 'personal', 'other'];
const ACTIVITY_STATUSES = ['notTried', 'inProgress', 'done'];

const bad = (message) => {
  throw new AppError(400, message);
};

const isObject = (v) => v !== null && typeof v === 'object' && !Array.isArray(v);

// ---------- bagian kecil yang dipakai ulang ----------

// ID dibuat oleh Flutter, mis. "daily_20261130" atau "quick_1764512345678901_0".
const ID_RE = /^[A-Za-z0-9_.-]{1,100}$/;

function recordId(v, label = 'ID') {
  if (typeof v !== 'string' || !ID_RE.test(v)) {
    bad(`${label} tidak valid (huruf, angka, _ - . dan maksimal 100 karakter).`);
  }
  return v;
}

// Tautan opsional ke catatan lain; null/kosong berarti tidak ada tautan.
function optionalLink(v, label) {
  if (v === undefined || v === null || v === '') return null;
  return recordId(v, label);
}

function activityId(v) {
  if (typeof v !== 'string' || !/^[A-Za-z0-9_-]{1,50}$/.test(v)) {
    bad('ID aktivitas tidak valid.');
  }
  return v;
}

// "2026-11-30" -> harus tanggal yang benar-benar ada (bukan 2026-02-31).
function dateKey(v) {
  if (typeof v !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(v)) {
    bad('dateKey harus berbentuk YYYY-MM-DD, contoh 2026-11-30.');
  }
  const [y, m, d] = v.split('-').map(Number);
  const t = new Date(Date.UTC(y, m - 1, d));
  if (t.getUTCFullYear() !== y || t.getUTCMonth() !== m - 1 || t.getUTCDate() !== d) {
    bad('dateKey bukan tanggal yang valid.');
  }
  return v;
}

// Waktu harus punya zona (akhiran Z atau +07:00). Waktu tanpa zona, mis.
// "2026-11-30T09:15:00", bisa bergeser berjam-jam tergantung zona server,
// jadi ditolak daripada disimpan salah. Mengembalikan teks ISO UTC, atau
// null jika tidak diisi (database memakai NOW()).
const TS_RE = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(:\d{2}(\.\d+)?)?(Z|[+-]\d{2}:?\d{2})$/i;

function timestamp(v, label) {
  if (v === undefined || v === null || v === '') return null;
  if (typeof v !== 'string' || !TS_RE.test(v)) {
    bad(`${label} harus berformat ISO-8601 dengan zona waktu, contoh 2026-11-30T02:15:00Z.`);
  }
  const t = new Date(v);
  if (Number.isNaN(t.getTime())) bad(`${label} bukan waktu yang valid.`);
  return t.toISOString();
}

function stringList(v, allowed, label, { min = 0 } = {}) {
  if (!Array.isArray(v)) bad(`${label} harus berupa daftar.`);
  const unique = [...new Set(v)];
  if (unique.length < min) bad(`Pilih minimal ${min} ${label}.`);
  for (const item of unique) {
    if (typeof item !== 'string' || !allowed.includes(item)) {
      bad(`${label} berisi nilai yang tidak dikenal: ${JSON.stringify(item)}.`);
    }
  }
  return unique;
}

function optionalText(v, max, label) {
  if (v === undefined || v === null) return null;
  if (typeof v !== 'string') bad(`${label} harus berupa teks.`);
  const t = v.trim();
  if (t.length > max) bad(`${label} terlalu panjang (maksimal ${max} karakter).`);
  return t === '' ? null : t;
}

function requiredText(v, { min = 1, max, label, emptyMessage }) {
  if (typeof v !== 'string' || v.trim().length < min) {
    bad(emptyMessage || `${label} wajib diisi.`);
  }
  const t = v.trim();
  if (t.length > max) bad(`${label} terlalu panjang (maksimal ${max} karakter).`);
  return t;
}

function body(raw) {
  if (!isObject(raw)) bad('Body request harus berupa JSON object.');
  return raw;
}

// ---------- per jenis data ----------

// MoodEntry: { type, emotions, intensity, triggers, note, dateKey, createdAt, updatedAt }
function moodEntry(raw) {
  const b = body(raw);
  const type = b.type ?? b.entryType; // Flutter memakai kunci "type"
  if (type !== 'daily' && type !== 'quick') bad("type harus 'daily' atau 'quick'.");
  if (!Number.isInteger(b.intensity) || b.intensity < 1 || b.intensity > 5) {
    bad('Intensitas harus berupa angka bulat antara 1 dan 5.');
  }
  return {
    type,
    emotions: stringList(b.emotions, EMOTION_IDS, 'perasaan', { min: 1 }),
    intensity: b.intensity,
    triggers: stringList(b.triggers ?? [], TRIGGER_IDS, 'hal yang terkait'),
    note: optionalText(b.note, 500, 'Catatan'),
    dateKey: dateKey(b.dateKey),
    createdAt: timestamp(b.createdAt, 'createdAt'),
    updatedAt: timestamp(b.updatedAt, 'updatedAt'),
  };
}

// Journal: { title, content, moodEntryId, activityLogId, createdAt, updatedAt }
function journal(raw) {
  const b = body(raw);
  const title = requiredText(b.title, { max: 100, label: 'Judul' });
  if (typeof b.content !== 'string' || b.content.trim() === '') {
    bad('Isi jurnal wajib diisi.');
  }
  if (b.content.length > 10000) bad('Jurnal terlalu panjang (maksimal 10.000 karakter).');
  return {
    title,
    content: b.content.trim(),
    moodEntryId: optionalLink(b.moodEntryId, 'moodEntryId'),
    activityLogId: optionalLink(b.activityLogId, 'activityLogId'),
    createdAt: timestamp(b.createdAt, 'createdAt'),
    updatedAt: timestamp(b.updatedAt, 'updatedAt'),
  };
}

// Reflection: { questionId, question, answer, dateKey, createdAt, updatedAt }
function reflection(raw) {
  const b = body(raw);
  if (typeof b.questionId !== 'string' || !/^[A-Za-z0-9_-]{1,50}$/.test(b.questionId)) {
    bad('questionId tidak valid.');
  }
  return {
    questionId: b.questionId,
    question: requiredText(b.question, { max: 500, label: 'Pertanyaan' }),
    answer: requiredText(b.answer, {
      max: 2000,
      label: 'Jawaban',
      emptyMessage: 'Tulis jawabanmu dulu ya.',
    }),
    dateKey: dateKey(b.dateKey),
    createdAt: timestamp(b.createdAt, 'createdAt'),
    updatedAt: timestamp(b.updatedAt, 'updatedAt'),
  };
}

// Reminder: { isEnabled, hour, minute }
function reminder(raw) {
  const b = body(raw);
  if (typeof b.isEnabled !== 'boolean') bad('isEnabled harus true atau false.');
  if (!Number.isInteger(b.hour) || b.hour < 0 || b.hour > 23) bad('Jam harus antara 0 dan 23.');
  if (!Number.isInteger(b.minute) || b.minute < 0 || b.minute > 59) {
    bad('Menit harus antara 0 dan 59.');
  }
  return { isEnabled: b.isEnabled, hour: b.hour, minute: b.minute };
}

// ActivityLog: { activityId, moodEntryId, status, startedAt, completedAt,
//                afterFeeling, afterNote, createdAt, updatedAt }
function activityLog(raw) {
  const b = body(raw);
  if (!ACTIVITY_STATUSES.includes(b.status)) {
    bad(`status harus salah satu dari: ${ACTIVITY_STATUSES.join(', ')}.`);
  }
  let afterFeeling = null;
  if (b.afterFeeling !== undefined && b.afterFeeling !== null && b.afterFeeling !== '') {
    if (!EMOTION_IDS.includes(b.afterFeeling)) bad('afterFeeling tidak dikenal.');
    afterFeeling = b.afterFeeling;
  }
  return {
    activityId: activityId(b.activityId),
    moodEntryId: optionalLink(b.moodEntryId, 'moodEntryId'),
    status: b.status,
    startedAt: timestamp(b.startedAt, 'startedAt'),
    completedAt: timestamp(b.completedAt, 'completedAt'),
    afterFeeling,
    afterNote: optionalText(b.afterNote, 1000, 'Catatan'),
    createdAt: timestamp(b.createdAt, 'createdAt'),
    updatedAt: timestamp(b.updatedAt, 'updatedAt'),
  };
}

module.exports = {
  EMOTION_IDS,
  TRIGGER_IDS,
  recordId,
  activityId,
  dateKey,
  timestamp,
  moodEntry,
  journal,
  reflection,
  reminder,
  activityLog,
};
