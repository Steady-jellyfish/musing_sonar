-- ============================================================
-- Musing Knowledge Base — SQLite Schema
-- ============================================================

-- 1. PKG_SU_CALC 테이블 사전 (21개)
CREATE TABLE IF NOT EXISTS table_dictionary (
  id           TEXT PRIMARY KEY,
  table_name   TEXT NOT NULL,
  korean_name  TEXT,
  purpose      TEXT,            -- 수입수수료 / 지급수수료 / 평가 / 마감데이터 / 계약마스터 / 설정/기준 / 통계
  procedures   TEXT,            -- JSON array: ["PRC_ST100", ...]
  note         TEXT,
  column_count INTEGER,
  content      TEXT,            -- 페이지 본문 (sync 후 채워짐)
  notion_url   TEXT,
  synced_at    TEXT
);

-- 2. CMS 수수료 프로세스 지식베이스 (12개)
CREATE TABLE IF NOT EXISTS cms_process (
  id           TEXT PRIMARY KEY,
  name         TEXT NOT NULL,
  category     TEXT,            -- 대분류
  sub_category TEXT,            -- 소분류 JSON array
  doc_type     TEXT,            -- 프로세스 / 비즈니스규칙 / 테이블사전 / 용어집 / 가이드
  system       TEXT,            -- CMS / ERP / CMS/ERP
  content      TEXT,
  notion_url   TEXT,
  synced_at    TEXT
);

-- 3. 간단수정 작업 규칙 (16개)
CREATE TABLE IF NOT EXISTS coding_rules (
  id            TEXT PRIMARY KEY,
  rule_id       TEXT NOT NULL,  -- RULE-UI-001 등
  category      TEXT,           -- 화면/UI / JS검증로직 / 비즈니스로직 / Mapper/쿼리 / 공통
  file_patterns TEXT,           -- JSON array: ["JSP", "Controller", ...]
  content       TEXT,           -- 규칙 본문 (Notion 페이지 내용)
  notion_url    TEXT,
  updated_at    TEXT,
  synced_at     TEXT
);

-- 4. 처리 오판단 이력
CREATE TABLE IF NOT EXISTS misjudgment_history (
  id                   TEXT PRIMARY KEY,
  name                 TEXT,
  cause                TEXT,    -- 사용자예시값맹신 / 모호요청임의처리 / 기존관례미확인 / 검증누락 / 기타
  category             TEXT,
  situation            TEXT,    -- 상황설명
  should_have_checked  TEXT,    -- 실제확인했어야할내용
  recurred             INTEGER DEFAULT 0,
  date                 TEXT,
  notion_url           TEXT,
  synced_at            TEXT
);

-- 5. 이슈처리 지식베이스 (현재 비어있음, 나중에 추가)
CREATE TABLE IF NOT EXISTS issue_history (
  id          TEXT PRIMARY KEY,
  name        TEXT NOT NULL,
  system      TEXT,
  area        TEXT,            -- 영역 JSON array
  issue_type  TEXT,
  resolved    TEXT,
  member      TEXT,
  content     TEXT,
  notion_url  TEXT,
  synced_at   TEXT
);

-- 6. AI 코드 수정 핵심 규칙 (정적 — 절대 준수 5개)
CREATE TABLE IF NOT EXISTS core_rules (
  step        INTEGER PRIMARY KEY,
  title       TEXT NOT NULL,
  description TEXT NOT NULL
);

-- 7. 수수료 처리 파이프라인 (정적)
CREATE TABLE IF NOT EXISTS pipeline_mapping (
  procedure   TEXT PRIMARY KEY,  -- PRC_ST100 등
  stage       TEXT,              -- 수입 / 평가 / 마스터 / 지급
  description TEXT
);

-- ── FTS5 통합 검색 인덱스 ──────────────────────────────────
CREATE VIRTUAL TABLE IF NOT EXISTS kb_fts USING fts5(
  title,
  tags,         -- 카테고리·분류 등 태그 모음 (검색 가중치용)
  content,      -- 본문
  source_table  UNINDEXED,  -- 원본 테이블명
  source_id     UNINDEXED,  -- 원본 PK
  notion_url    UNINDEXED
);
