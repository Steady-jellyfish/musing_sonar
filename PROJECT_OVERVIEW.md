# musing-sonar — 프로젝트 전체 구조 및 동작 흐름

> 한화라이프랩 ERP 시스템의 **로직·사유 확인 문의를 처리하는 AI 미들웨어 백엔드**

---

## 1. 프로젝트 개요

**musing-sonar**는 사용자의 자연어 질문을 받아서 Claude가 ERP Git 저장소와 MariaDB를 직접 조회하고, 근거 있는 답변을 생성하는 서버입니다.

- **근거 기반 답변** — 추측 없이 실제 코드/DB 조회 결과만 인용
- **보안 우선** — 읽기 전용, PII 마스킹, 경로 순회(path traversal) 차단
- **실시간 스트림** — SSE로 분석 진행 상황과 답변 토큰을 전달
- **멀티턴 대화** — 세션 기반으로 이전 맥락을 유지하며 연속 질문 가능

| 영역 | 기술 |
|------|------|
| 런타임 | Node.js + TypeScript |
| HTTP 서버 | Fastify v5, TypeBox, Swagger |
| AI 엔진 | Claude Agent SDK |
| 도구 프로토콜 | MCP (Model Context Protocol, stdio) |
| 데이터베이스 | MariaDB(mysql2, ERP 조회), SQLite(better-sqlite3, 지식베이스) |

---

## 2. 디렉토리 구조

```
musing-sonar/
├── config/
│   └── repos.json              # 회원사 ID × 시스템 → Git 저장소 매핑
├── docs/                       # 세부 기술 문서
├── knowledge-base/             # 지식베이스 스키마(schema.sql) + 시드 SQL
├── scripts/
│   ├── init-kb.ts              # kb.sqlite 생성 + 시드 삽입
│   └── sync-kb.ts              # Notion → kb.sqlite 동기화
├── src/
│   ├── index.ts                # 진입점 (Git 동기화 → Fastify 기동)
│   ├── config/env.ts           # 환경변수 파싱
│   ├── server/
│   │   ├── app.ts              # Fastify 앱 팩토리 (Swagger, 라우트 등록)
│   │   ├── routes/process.ts   # POST /process (SSE), POST /cancel, GET /health
│   │   └── schemas/process.ts  # TypeBox 요청·응답 스키마
│   ├── agent/
│   │   ├── agent-runner.ts     # Agent SDK query() + SSE 이벤트 생성
│   │   └── session-store.ts    # 인메모리 세션, 취소용 generator 보관
│   ├── git-sync/
│   │   ├── repo-manager.ts     # Clone/Fetch, 재시도, 상태 관리
│   │   ├── notify.ts           # 상태 전환 알림 훅
│   │   └── types.ts            # RepoConfig, RepoStatus
│   └── mcp-servers/            # MCP 도구 서버 (stdio 프로세스)
│       ├── erp-git/            # Git 읽기 전용 도구
│       ├── erp-db/             # DB SELECT 전용 도구
│       └── knowledge-base/     # SQLite 지식베이스 도구 (AgentRunner에 미연결)
├── .env.example
├── .mcp.json                   # MCP 서버 설정 (Claude 클라이언트용)
└── package.json
```

---

## 3. 전체 아키텍처

```
console (프론트)
     │  POST /process
     ▼
┌───────────────────────┐
│  Fastify  :3000       │
│  routes/process.ts    │
└──────────┬────────────┘
           ▼
┌───────────────────────┐        ┌──────────────────────┐
│  AgentRunner          │ <────> │  Claude              │
│  (Agent SDK query)    │        │  (판단·답변 작성)     │
└──────────┬────────────┘        └──────────────────────┘
           │ MCP 도구 호출 (stdio)
   ┌───────┼──────────────┐
   ▼       ▼              ▼
musing-core  erp-git      erp-db
(인프로세스)  listFiles    listTables
 set_query_  searchCode   describeTable
 type        readFile     executeQuery
 request_    Range        (SELECT만)
 clarification   │              │
                 ▼              ▼
          .cache/repos/     MariaDB
          (Git clone 캐시)  (읽기 전용 계정)
```

Claude는 Anthropic 서버에서 실행되어 파일·DB에 직접 접근하지 못합니다. 도구 호출을 요청하면 Agent SDK가 MCP 서버로 라우팅하고, 결과를 다시 Claude에게 전달합니다. 이 루프를 `query()` 한 번 호출로 SDK가 처리합니다.

---

## 4. 요청 처리 흐름 (`POST /process`)

```
console                      musing-sonar                    Claude + MCP
   │── POST /process ───────────>│ 세션 생성 또는 resume
   │<── connected {sessionId} ───│
   │                             │── query(시스템 프롬프트 + 질문) ──>│
   │                             │<── set_query_type ────────────────│
   │<── trace "유형 판별" ────────│
   │                             │<── searchCode / readFileRange ────│
   │<── trace "저장소 탐색" ──────│── tool_result ───────────────────>│
   │                             │<── executeQuery ──────────────────│
   │<── trace "DB 조회" ─────────│                                   │
   │<── token (반복) ────────────│<── 최종 답변 ──────────────────────│
   │<── done {answer, references, usage}
```

**이벤트**

| 이벤트 | 데이터 | 설명 |
|--------|--------|------|
| `connected` | `{ sessionId }` | 세션 연결 |
| `token` | `{ text }` | 최종 답변 토큰 |
| `trace` | `{ label, detail?, elapsedMs }` | 도구 호출·LLM 계획·모델 선택 진행 상황 |
| `clarification` | `{ questions, type? }` | 추가 정보 요청 (분석 중단) |
| `done` | `{ answer, references, type?, usage }` | 분석 완료 |
| `error` | `{ sessionId, error }` | 오류 |

**세션 상태**

```
active ──> done ──(follow-up)──> active
   │
   ├──> waiting_input ──(answers)──> active
   └──> failed
```

- 세션은 `SessionStore`(인메모리)에 저장됩니다. 서버를 재시작하면 `sessionId`가 사라집니다.
- Agent SDK가 발급한 `agentSessionId`를 `resume` 옵션으로 넘겨 이전 대화를 복원합니다.
- `POST /cancel {requestId}`는 실행 중인 generator에 `return()`을 호출해 스트림을 종료합니다.
- 최대 턴(`CLAUDE_MAX_TURNS`)을 소진하면 도구 없이 한 번 더 호출해 지금까지 확인한 내용으로 답변합니다.

---

## 5. Git 동기화

```
서버 기동
    └─ repoSyncManager.initialize()
           ├─ repos.json 파싱
           └─ 저장소별 비동기 clone 시작 (서버 기동 차단 안 함)
                  ├─ 성공: synced
                  ├─ 실패(캐시 있음): stale (기존 캐시로 서비스)
                  └─ 실패(캐시 없음): missing
```

| 상태 | 의미 |
|------|------|
| `syncing` | Clone/Fetch 진행 중 |
| `synced` | 최신 상태 |
| `stale` | 동기화 실패, 기존 캐시 사용 중 |
| `missing` | 환경변수 없음 또는 캐시 없음 |

캐시 경로는 `.cache/repos/{repo-id}/`이고, 인증은 OS의 Git Credential Manager를 사용합니다. 코드에는 자격증명이 없습니다.

---

## 6. MCP 도구 서버

### erp-git (Git 읽기 전용)

| 도구 | 설명 | 제한 |
|------|------|------|
| `listFiles(repo?, path, maxDepth?)` | 디렉토리 구조 조회 | 최대 깊이 3, 500 항목 |
| `searchCode(repo?, query, regex?)` | 키워드/정규식 검색 | 최대 50 결과, 파일 1MB |
| `readFileRange(repo, path, lineStart, lineEnd)` | 라인 범위 읽기 | 최대 200줄 |

`repo`는 `config/repos.json`의 `id`이고, 생략하면 첫 저장소를 사용합니다. 모든 경로는 `GIT_CACHE_DIR` 하위로 제한됩니다.

### erp-db (DB SELECT 전용)

| 도구 | 설명 |
|------|------|
| `listTables()` | 테이블 목록 |
| `describeTable(table)` | 컬럼명, 타입, 코멘트 |
| `executeQuery(query, table?)` | SELECT 실행 |

- **코드 레벨:** SELECT/WITH/EXPLAIN SELECT만 허용, 멀티 스테이트먼트 차단, 자동 LIMIT(최대 100행), PII 컬럼 마스킹
- **DB 레벨:** 읽기 전용 계정

### musing-core (인프로세스)

| 도구 | 설명 |
|------|------|
| `set_query_type` | 분석 시작 시 `LOGIC_REVIEW` / `ERROR_CAUSE` 선언, trace 이벤트 emit |
| `request_clarification` | 질의가 모호할 때 선택지와 함께 되묻기, 분석 중단 |

### knowledge-base (AgentRunner에 미연결)

SQLite(`knowledge-base/kb.sqlite`) 기반 도구 5개(`searchKnowledgeBase`, `getTableInfo`, `getCodingRules`, `getCoreRules`, `getPipelineMapping`)를 제공합니다. `npm run init-kb`로 DB를 만들고 `npm run sync-kb`로 Notion 내용을 채웁니다. 현재 `agent-runner.ts`의 `mcpServers`·`allowedTools`에는 포함되어 있지 않습니다.

---

## 7. API 엔드포인트

| 메서드 | 경로 | 설명 |
|--------|------|------|
| `GET` | `/health` | 운영 상태 (`running`, `queued`) |
| `POST` | `/process` | 자연어 문의 처리 (SSE 스트림) |
| `POST` | `/cancel` | 처리 중 요청 취소 |

Swagger 문서: `http://localhost:3000/docs`

---

## 8. 환경변수

```bash
# 서버
PORT=3000
NODE_ENV=development
LOG_LEVEL=info

# Claude
ANTHROPIC_API_KEY=sk-ant-...
CLAUDE_MODEL=claude-haiku-4-5-20251001   # 복잡한 질문은 Sonnet으로 자동 승격
CLAUDE_MAX_TURNS=30

# Git 동기화
GIT_CACHE_DIR=./.cache/repos
GIT_SYNC_RETRY_INTERVAL_MS=300000
GIT_SYNC_MAX_RETRIES=3

# 회원사별 Git 저장소 / DB
HANWHA_ERP_GIT_URL=...
HANWHA_ERP_GIT_BRANCH=main
HANWHA_ERP_DB_HOST=localhost
HANWHA_ERP_DB_PORT=3306
HANWHA_ERP_DB_NAME=erp_db
HANWHA_ERP_DB_USER=erp_read_only
HANWHA_ERP_DB_PASSWORD=...
DB_QUERY_TIMEOUT_MS=30000

# 지식베이스
KB_SQLITE_PATH=./knowledge-base/kb.sqlite
```

---

## 9. 저장소 설정 (`config/repos.json`)

```json
[
  { "id": "hanwha-erp", "memberId": "HANWHA_LIFELAB", "system": "ERP",
    "urlEnv": "HANWHA_ERP_GIT_URL", "branchEnv": "HANWHA_ERP_GIT_BRANCH" },
  { "id": "hanwha-cms", "memberId": "HANWHA_LIFELAB", "system": "CMS",
    "urlEnv": "HANWHA_CMS_GIT_URL", "branchEnv": "HANWHA_CMS_GIT_BRANCH" }
]
```

새 저장소 추가 시: 이 파일에 항목 추가 + `.env`에 대응 환경변수 추가.
`AgentRunner`는 `HANWHA_ERP_GIT_URL`이 있을 때만 erp-git을 연결합니다.

---

## 10. 프롬프트 전략

- 시작 시 `set_query_type`을 반드시 호출합니다.
- `LOGIC_REVIEW`: JSP → Controller → Service → Mapper XML 순으로 추적합니다.
- `ERROR_CAUSE`: 오류 발생 흐름 역추적 → DB 데이터 확인 → 로직 비교 순입니다.
- 독립적인 검색은 한 턴에 병렬 호출하고, 이미 읽은 파일은 다시 읽지 않습니다.
- 모든 주장에 `파일경로:줄번호` 또는 테이블명을 붙입니다. 근거가 없으면 "확인되지 않음"으로 표시합니다.
- 답변 형식은 `## 결론` → `## 근거` → `## 상세 설명`입니다.
- 모델 선택: `CLAUDE_MODEL`이 Haiku일 때 질문 길이·키워드 점수로 복잡도를 계산해 2점 이상이면 Sonnet으로 올립니다.

---

## 11. 개발 명령어

```bash
npm run dev          # 전체 서버 (HTTP + Agent SDK)
npm run dev:erp-git  # erp-git MCP 서버 단독 실행
npm run dev:erp-db   # erp-db MCP 서버 단독 실행
npm run dev:kb       # knowledge-base MCP 서버 단독 실행
npm run init-kb      # kb.sqlite 생성 + 시드
npm run sync-kb      # Notion → kb.sqlite
npm run build        # TypeScript → dist/
npm run start        # 빌드된 dist 실행
```

---

## 12. 동작 예시

**질문:** "매출액 합산이 왜 0원으로 나오나요?"

```
1. POST /process → connected {sessionId}
2. Claude: set_query_type(ERROR_CAUSE) → trace "유형 판별"
3. Claude: searchCode, listTables 병렬 호출 → trace "저장소 탐색", "DB 조회"
4. Claude: readFileRange, describeTable → 로직·컬럼 확인
5. Claude: executeQuery("SELECT SUM(amount) ...") → trace "DB 조회"
6. token 스트림 → done {answer, references:[{locator:"path:142", ...}], usage}
```

---

*문서 갱신일: 2026-12-14*
