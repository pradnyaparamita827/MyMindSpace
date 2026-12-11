-- HATI-HATI: menghapus SEMUA tabel myMindSpace beserta datanya.
-- Dipakai hanya saat development, untuk mengulang dari nol.
DROP TABLE IF EXISTS journals, reflections, reminders, saved_activities,
                     activity_logs, mood_entries, revoked_tokens, users CASCADE;
DROP FUNCTION IF EXISTS set_updated_at();
