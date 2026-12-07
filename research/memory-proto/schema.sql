-- nmagent local memory: одна БД, namespaces по агентам. SQLite >= 3.45, FTS5, sqlite-vec >= 0.1.6
PRAGMA journal_mode=WAL;
PRAGMA foreign_keys=ON;
PRAGMA user_version=1;

CREATE TABLE IF NOT EXISTS mem_item (
  id          INTEGER PRIMARY KEY,
  ns          TEXT NOT NULL CHECK (ns IN ('allin','programmer','aport','lin','shared')),
  kind        TEXT NOT NULL CHECK (kind IN ('episodic','semantic','procedural')),
  subtype     TEXT NOT NULL DEFAULT 'note'
              CHECK (subtype IN ('note','fact','lesson','error','preference','decision','skill_draft','source_chunk','summary')),
  title       TEXT NOT NULL DEFAULT '',
  body        TEXT NOT NULL,                       -- уже после фильтра секретов
  body_hash   TEXT NOT NULL,                       -- sha256 нормализованного текста (дедуп)
  tags        TEXT NOT NULL DEFAULT '',            -- через пробел
  importance  REAL NOT NULL DEFAULT 0.5 CHECK (importance BETWEEN 0 AND 1),
  confidence  REAL NOT NULL DEFAULT 0.7 CHECK (confidence BETWEEN 0 AND 1),
  status      TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active','pending_review','archived','superseded','deleted')),
  supersedes  INTEGER REFERENCES mem_item(id),
  source_id   INTEGER REFERENCES mem_source(id),
  session_id  TEXT NOT NULL DEFAULT '',            -- id сессии Hermes
  task_id     TEXT NOT NULL DEFAULT '',            -- карточка Kanban, если есть
  author      TEXT NOT NULL DEFAULT '',            -- кто записал: профиль или 'consolidator'
  created_at  INTEGER NOT NULL,                    -- unix, UTC
  last_used_at INTEGER,
  use_count   INTEGER NOT NULL DEFAULT 0,
  embedded    INTEGER NOT NULL DEFAULT 0,          -- 1 = есть вектор
  UNIQUE (ns, body_hash)
);
CREATE INDEX IF NOT EXISTS mem_item_ns_kind ON mem_item(ns, kind, status);
CREATE INDEX IF NOT EXISTS mem_item_created ON mem_item(created_at);

CREATE TABLE IF NOT EXISTS mem_source (            -- материалы для офлайн-обучения
  id         INTEGER PRIMARY KEY,
  ns         TEXT NOT NULL,
  url        TEXT NOT NULL DEFAULT '',
  title      TEXT NOT NULL DEFAULT '',
  content_hash TEXT NOT NULL,
  added_by   TEXT NOT NULL DEFAULT '',
  added_at   INTEGER NOT NULL,
  state      TEXT NOT NULL DEFAULT 'new' CHECK (state IN ('new','chunked','embedded','consolidated','failed')),
  note       TEXT NOT NULL DEFAULT '',
  UNIQUE (ns, content_hash)
);

CREATE TABLE IF NOT EXISTS mem_link (               -- связи: «урок вытекает из эпизода»
  src INTEGER NOT NULL REFERENCES mem_item(id) ON DELETE CASCADE,
  dst INTEGER NOT NULL REFERENCES mem_item(id) ON DELETE CASCADE,
  rel TEXT NOT NULL CHECK (rel IN ('derived_from','supports','contradicts','supersedes')),
  PRIMARY KEY (src, dst, rel)
);

CREATE TABLE IF NOT EXISTS mem_audit (              -- журнал без текста записей
  id INTEGER PRIMARY KEY, ts INTEGER NOT NULL, ns TEXT NOT NULL, actor TEXT NOT NULL,
  action TEXT NOT NULL, item_id INTEGER, detail TEXT NOT NULL DEFAULT ''
);

-- Полнотекстовый индекс (BM25). unicode61 + remove_diacritics; для русского морфологии нет, см. docs/07.
CREATE VIRTUAL TABLE IF NOT EXISTS mem_fts USING fts5(
  title, body, tags,
  content='mem_item', content_rowid='id',
  tokenize='unicode61 remove_diacritics 2'
);
CREATE TRIGGER IF NOT EXISTS mem_fts_ai AFTER INSERT ON mem_item BEGIN
  INSERT INTO mem_fts(rowid,title,body,tags) VALUES (new.id,new.title,new.body,new.tags);
END;
CREATE TRIGGER IF NOT EXISTS mem_fts_ad AFTER DELETE ON mem_item BEGIN
  INSERT INTO mem_fts(mem_fts,rowid,title,body,tags) VALUES ('delete',old.id,old.title,old.body,old.tags);
END;
CREATE TRIGGER IF NOT EXISTS mem_fts_au AFTER UPDATE OF title,body,tags ON mem_item BEGIN
  INSERT INTO mem_fts(mem_fts,rowid,title,body,tags) VALUES ('delete',old.id,old.title,old.body,old.tags);
  INSERT INTO mem_fts(rowid,title,body,tags) VALUES (new.id,new.title,new.body,new.tags);
END;

-- Векторный индекс (sqlite-vec). Создаётся только когда включены эмбеддинги.
-- dim=384 для multilingual-e5-small; партиция по ns ускоряет и изолирует поиск.
-- CREATE VIRTUAL TABLE IF NOT EXISTS mem_vec USING vec0(
--   item_id integer primary key, ns text partition key, embedding float[384] distance_metric=cosine);
