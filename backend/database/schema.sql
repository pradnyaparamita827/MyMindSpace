-- =====================================================================
-- myMindSpace - skema database PostgreSQL (versi 2)
-- Dibuat mengikuti model & repository di aplikasi Flutter.
-- Aman dijalankan berulang kali (IF NOT EXISTS): data tidak akan terhapus.
--
-- PERUBAHAN DARI VERSI 1 (penyebab data mood/jurnal tidak pernah masuk):
--   ID catatan dibuat oleh aplikasi Flutter, bentuknya TEKS seperti
--   'daily_20261130', 'quick_1764...', 'journal_1764...', bukan UUID.
--   ID harian ('daily_20261130') juga SAMA untuk semua pengguna, jadi
--   primary key-nya harus (user_id, id), bukan id saja.
--   Database lama (id bertipe UUID) diubah dengan:  npm run db:migrate
-- Cara pakai: pgAdmin -> klik kanan database "mymindspace" -> Query Tool
--             -> buka file ini -> tekan F5.
-- =====================================================================

-- ---------------------------------------------------------------------
-- Fungsi pembantu: otomatis mengisi kolom updated_at setiap baris diubah.
-- Jika query SENGAJA mengisi updated_at (aplikasi Flutter mengirim waktu
-- ubah dari HP), nilai itu dipakai apa adanya. Kalau tidak diubah, diisi NOW().
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.updated_at IS NOT DISTINCT FROM OLD.updated_at THEN
    NEW.updated_at = NOW();
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- ---------------------------------------------------------------------
-- 1. users  (menggantikan AuthRepository / AppUser)
--    Password TIDAK disimpan; hanya hash (bcrypt) yang dibuat di Node.js.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS users (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name          VARCHAR(50)  NOT NULL CHECK (char_length(trim(name)) >= 2),
  email         VARCHAR(255) NOT NULL,
  password_hash TEXT         NOT NULL,
  created_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);
-- Email unik tanpa membedakan huruf besar/kecil
CREATE UNIQUE INDEX IF NOT EXISTS users_email_unique ON users (LOWER(email));

-- ---------------------------------------------------------------------
-- 2. mood_entries  (menggantikan MoodRepository / MoodEntry)
--    emotions & triggers memakai array teks, nilainya sama dengan id di
--    emotions.dart dan triggers.dart.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mood_entries (
  id          VARCHAR(100) NOT NULL,   -- dibuat Flutter, mis. 'daily_20261130'
  user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  entry_type  VARCHAR(10) NOT NULL CHECK (entry_type IN ('daily', 'quick')),
  emotions    TEXT[] NOT NULL
              CHECK (cardinality(emotions) >= 1
                 AND emotions <@ ARRAY['happy','calm','neutral','sad',
                                       'anxious','stressed','angry','tired']),
  intensity   SMALLINT NOT NULL CHECK (intensity BETWEEN 1 AND 5),
  triggers    TEXT[] NOT NULL DEFAULT '{}'
              CHECK (triggers <@ ARRAY['academic','work','family','social',
                                       'health','personal','other']),
  note        TEXT CHECK (note IS NULL OR char_length(note) <= 500),
  date_key    DATE NOT NULL,            -- "2026-11-23"
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, id)
);
-- Daily Check-in hanya boleh SATU per hari per pengguna (Quick boleh banyak)
CREATE UNIQUE INDEX IF NOT EXISTS mood_one_daily_per_day
  ON mood_entries (user_id, date_key) WHERE entry_type = 'daily';
CREATE INDEX IF NOT EXISTS mood_user_created
  ON mood_entries (user_id, created_at DESC);
-- Untuk filter GET /api/moods?from=&to= (berdasarkan tanggal)
CREATE INDEX IF NOT EXISTS mood_user_date
  ON mood_entries (user_id, date_key);

-- ---------------------------------------------------------------------
-- 3. activity_logs  (menggantikan ActivityRepository -> logs)
--    Daftar 29 aktivitas tetap berada di aplikasi (activity_data.dart),
--    jadi activity_id hanya berupa teks, mis. 'breathing', 'walk'.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS activity_logs (
  id            VARCHAR(100) NOT NULL,  -- dibuat Flutter, mis. 'act_1764...'
  user_id       UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  activity_id   VARCHAR(50) NOT NULL,
  -- Tautan ke mood_entries.id (teks). Sengaja BUKAN foreign key: di aplikasi
  -- tautan ini boleh kosong/menggantung, dan backend yang mengosongkannya
  -- saat check-in dihapus (lihat moodController.remove).
  mood_entry_id VARCHAR(100),
  status        VARCHAR(12) NOT NULL DEFAULT 'notTried'
                CHECK (status IN ('notTried', 'inProgress', 'done')),
  started_at    TIMESTAMPTZ,
  completed_at  TIMESTAMPTZ,
  after_feeling VARCHAR(10)
                CHECK (after_feeling IS NULL OR after_feeling IN
                  ('happy','calm','neutral','sad','anxious','stressed','angry','tired')),
  after_note    TEXT CHECK (after_note IS NULL OR char_length(after_note) <= 1000),
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, id)
);
CREATE INDEX IF NOT EXISTS activity_logs_user_updated
  ON activity_logs (user_id, updated_at DESC);

-- ---------------------------------------------------------------------
-- 4. saved_activities  (menggantikan ActivityRepository -> saved)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS saved_activities (
  user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  activity_id VARCHAR(50) NOT NULL,
  saved_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, activity_id)
);

-- ---------------------------------------------------------------------
-- 5. journals  (menggantikan JournalRepository / Journal)
--    Dibuat setelah mood_entries & activity_logs karena merujuk keduanya.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS journals (
  id              VARCHAR(100) NOT NULL,  -- dibuat Flutter, mis. 'journal_1764...'
  user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title           VARCHAR(200) NOT NULL,
  content         TEXT NOT NULL,
  mood_entry_id   VARCHAR(100),           -- tautan teks, bukan FK (lihat activity_logs)
  activity_log_id VARCHAR(100),
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, id)
);
CREATE INDEX IF NOT EXISTS journals_user_created
  ON journals (user_id, created_at DESC);

-- ---------------------------------------------------------------------
-- 6. reflections  (menggantikan ReflectionRepository / Reflection)
--    Teks pertanyaan ikut disimpan agar riwayat tetap utuh walau daftar
--    pertanyaan di aplikasi berubah.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS reflections (
  id          VARCHAR(100) NOT NULL,      -- dibuat Flutter, mis. 'reflection_1764...'
  user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  question_id VARCHAR(50) NOT NULL,     -- mis. 'q_grateful'
  question    TEXT NOT NULL,
  answer      TEXT NOT NULL,
  date_key    DATE NOT NULL,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, id)
);
CREATE INDEX IF NOT EXISTS reflections_user_created
  ON reflections (user_id, created_at DESC);

-- ---------------------------------------------------------------------
-- 7. reminders  (menggantikan ReminderRepository / Reminder)
--    Satu baris per pengguna. Notifikasinya sendiri tetap lokal di HP.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS reminders (
  user_id    UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  is_enabled BOOLEAN  NOT NULL DEFAULT FALSE,
  hour       SMALLINT NOT NULL DEFAULT 20 CHECK (hour BETWEEN 0 AND 23),
  minute     SMALLINT NOT NULL DEFAULT 0  CHECK (minute BETWEEN 0 AND 59),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ---------------------------------------------------------------------
-- 8. revoked_tokens  (daftar token yang sudah di-LOGOUT)
--    JWT bersifat stateless: tanpa tabel ini, token yang dibuang saat logout
--    tetap berlaku sampai kedaluwarsa. Baris yang sudah kedaluwarsa
--    dihapus otomatis setiap ada logout.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS revoked_tokens (
  jti        VARCHAR(64) PRIMARY KEY,   -- ID unik token (klaim "jti")
  expires_at TIMESTAMPTZ NOT NULL
);
CREATE INDEX IF NOT EXISTS revoked_tokens_expires
  ON revoked_tokens (expires_at);

-- ---------------------------------------------------------------------
-- Trigger updated_at untuk semua tabel yang punya kolom tersebut
-- ---------------------------------------------------------------------
DO $$
DECLARE t TEXT;
BEGIN
  FOREACH t IN ARRAY ARRAY['users','mood_entries','activity_logs',
                           'journals','reflections','reminders']
  LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS trg_%1$s_updated ON %1$I', t);
    EXECUTE format(
      'CREATE TRIGGER trg_%1$s_updated BEFORE UPDATE ON %1$I
         FOR EACH ROW EXECUTE FUNCTION set_updated_at()', t);
  END LOOP;
END $$;
