# musing-sonar

한화라이프랩 ERP **로직 확인 / 사유 확인** 문의를 처리하는 백엔드 서버입니다.
console(프론트)에서 자연어 질문을 받아 Claude Agent SDK와 ERP 전용 MCP 도구로 ERP Git 소스·MariaDB를 조회하고, 근거가 있는 답변을 SSE 스트림으로 반환합니다.

```
console (프론트)
    ↓ POST /process  (SSE)
musing-sonar (본 저장소)
    ├─ AgentRunner: Claude Agent SDK query() 실행, 세션 resume으로 멀티턴
    ├─ erp-git MCP: ERP/CMS Git 소스 탐색·읽기
    └─ erp-db  MCP: ERP MariaDB SELECT 조회
```

구조와 내부 흐름은 [PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md)를 참고하세요.

## 문의 유형

Claude가 분석 시작 시 `set_query_type` 도구로 직접 선언합니다.

| type | 설명 |
|------|------|
| `LOGIC_REVIEW` | 특정 로직·기능이 어떻게 구현되어 있는지 확인 |
| `ERROR_CAUSE` | 계산값 오류, 0원, 미반영 등의 원인 확인 |

## 기술 스택

- **Runtime**: Node.js + TypeScript (`tsx` 개발 실행)
- **HTTP**: Fastify + TypeBox (요청/응답 스키마), Swagger UI (`/docs`)
- **AI**: `@anthropic-ai/claude-agent-sdk`
- **MCP**: `@modelcontextprotocol/sdk` (stdio)
- **DB**: mysql2 (ERP MariaDB, SELECT 전용), better-sqlite3 (지식베이스)

## 시작하기

```bash
npm install
cp .env.example .env
# .env에 ANTHROPIC_API_KEY, HANWHA_ERP_GIT_URL, HANWHA_ERP_DB_* 등 입력
npm run dev
```

- 서버: `http://localhost:3000`
- Swagger UI: `http://localhost:3000/docs`
- 기동 시 `config/repos.json`의 저장소를 백그라운드로 clone/fetch합니다. 서버는 동기화가 끝나기 전에 먼저 수신을 시작합니다.

## API

| 메서드 | 경로 | 설명 |
|--------|------|------|
| `POST` | `/process` | 자연어 문의 처리 (SSE 스트림) |
| `POST` | `/cancel` | 처리 중인 요청 취소 |
| `GET` | `/health` | `{ ok, running, queued }` |

### `POST /process`

```json
{
  "requestId": "req-001",
  "memberId": "HANWHA_LIFELAB",
  "question": "PKG_SU_CALC 로직이 어디에 구현되어 있나요?",
  "sessionId": "(follow-up이면 이전 sessionId)",
  "answers": { "어느 기간 얘기인가요?": "2026년 1월" }
}
```

`sessionId`를 재사용하면 이전 대화 맥락이 유지됩니다. `answers`는 `clarification` 이벤트에 대한 응답입니다.

**SSE 이벤트**

| 이벤트 | 데이터 | 설명 |
|--------|--------|------|
| `connected` | `{ sessionId }` | 세션 시작 |
| `token` | `{ text }` | 최종 답변 토큰 (순서대로 이어 붙이면 전체 답변) |
| `trace` | `{ label, detail?, elapsedMs }` | 도구 호출·계획 진행 상황 |
| `clarification` | `{ questions, type? }` | 추가 정보 필요. `answers`와 함께 재요청 |
| `done` | `{ answer, references, type?, usage }` | 분석 완료 |
| `error` | `{ sessionId, error }` | 처리 실패 |

`done.references`는 `{ locator, description }` 배열입니다 (코드는 `path:line`, DB는 테이블명).
`done.usage`는 `{ elapsedMs, tokens?, filesRead?, dbQueries? }`입니다.

### `POST /cancel`

`{ "requestId": "req-001" }` → `{ "canceled": true | false }`

## 저장소 설정 (`config/repos.json`)

MCP `erp-git`이 참조하는 저장소 목록입니다. 항목을 추가하고 대응하는 환경변수를 설정합니다.

```json
{
  "id": "hanwha-erp",
  "memberId": "HANWHA_LIFELAB",
  "system": "ERP",
  "urlEnv": "HANWHA_ERP_GIT_URL",
  "branchEnv": "HANWHA_ERP_GIT_BRANCH",
  "description": "한화라이프랩 ERP 메인 저장소"
}
```

네이밍 규칙: `{회원사}_{시스템}_GIT_URL` / `{회원사}_{시스템}_GIT_BRANCH`

## Git 동기화

| 상황 | 동작 |
|------|------|
| 첫 기동, 캐시 없음 | `git clone --depth 1 --branch {branch} {url}` (백그라운드) |
| 재기동, 캐시 있음 | `git fetch origin` + `git reset --hard origin/{branch}` |
| fetch/clone 실패 | `GIT_SYNC_MAX_RETRIES`회 재시도 후 최종 실패 판정 |
| 최종 실패 + 캐시 있음 | `stale` — 기존 캐시로 계속 서비스 |
| 최종 실패 + 캐시 없음 | `missing` — 해당 저장소 사용 불가 |

- 인증: PC의 Git Credential Manager 사용 (코드·URL에 자격증명 미포함)
- `GIT_TERMINAL_PROMPT=0` — 인증 실패 시 대화창 없이 즉시 오류 반환
- `reset --hard` 실행 전 대상 경로가 `GIT_CACHE_DIR` 하위인지 검증
- 캐시 경로(`.cache/`)는 `.gitignore`에 포함됨

## 주요 환경변수

| 변수 | 설명 | 기본값 |
|------|------|--------|
| `PORT` | HTTP 서버 포트 | `3000` |
| `ANTHROPIC_API_KEY` | Claude API 키 | 필수 |
| `CLAUDE_MODEL` | 기본 모델. Haiku이면 복잡한 질문은 Sonnet으로 자동 승격 | `claude-haiku-4-5-20251001` |
| `CLAUDE_MAX_TURNS` | 에이전트 최대 턴 수 | `30` |
| `GIT_CACHE_DIR` | 로컬 캐시 저장 경로 | `./.cache/repos` |
| `GIT_SYNC_RETRY_INTERVAL_MS` | 동기화 실패 재시도 간격 (ms) | `300000` |
| `GIT_SYNC_MAX_RETRIES` | 최대 재시도 횟수 | `3` |
| `DB_QUERY_TIMEOUT_MS` | DB 쿼리 타임아웃 (ms) | `30000` |
| `{회원사}_{시스템}_GIT_URL` | Git 저장소 URL (예: `HANWHA_ERP_GIT_URL`) | 미설정 시 해당 저장소 비활성 |
| `{회원사}_{시스템}_GIT_BRANCH` | 동기화할 브랜치 | 필수 |
| `HANWHA_ERP_DB_HOST/PORT/NAME/USER/PASSWORD` | ERP MariaDB 접속 정보 (읽기 전용 계정) | 미설정 시 erp-db 비활성 |
| `KB_SQLITE_PATH` | 지식베이스 SQLite 경로 | `knowledge-base/kb.sqlite` |

전체 목록은 `.env.example` 참조.

## MCP 도구 보안 제약

**erp-git**
- 읽기 전용 (쓰기 도구 없음)
- `GIT_CACHE_DIR` 경로 밖 접근 차단 (path traversal 방지)
- `searchCode` 결과: 파일경로 + 라인번호 + 전후 2줄만 반환

**erp-db**
- SELECT/WITH/EXPLAIN SELECT만 허용, 나머지 구문 거부
- 결과 최대 100행 (LIMIT 자동 추가)
- 개인정보 컬럼(주민번호, 전화번호, 계좌번호, 비밀번호 등) 자동 마스킹(`***`)
- 쿼리 원문·결과 원문 로그 출력 금지

## 개발 스크립트

```bash
npm run dev          # 전체 서버 실행
npm run dev:erp-git  # erp-git MCP 서버 단독 실행
npm run dev:erp-db   # erp-db MCP 서버 단독 실행
npm run dev:kb       # knowledge-base MCP 서버 단독 실행
npm run init-kb      # knowledge-base/kb.sqlite 생성 + 시드 삽입
npm run sync-kb      # Notion → kb.sqlite 동기화
npm run build        # TypeScript 빌드 (dist/)
npm run start        # 빌드된 dist 실행
```

## 관련 역할 분담

- Gateway (1차 필터링): 한상민
- 자연어 2차 가공 / Claude 오케스트레이션: 김지민 (본 저장소)
