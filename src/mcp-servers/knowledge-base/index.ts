/**
 * knowledge-base MCP 서버
 *
 * SQLite(kb.sqlite)를 조회해 Musing 지식베이스를 Claude에 제공합니다.
 * 도구 목록:
 *   - searchKnowledgeBase : 통합 FTS 검색
 *   - getTableInfo        : PKG_SU_CALC 테이블 사전 단건 조회
 *   - getCodingRules      : 간단수정 작업 규칙 조회
 *   - getCoreRules        : AI 핵심 절차 규칙 5가지
 *   - getPipelineMapping  : 수수료 처리 파이프라인 조회
 */

import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import { z } from "zod";
import Database from "better-sqlite3";
import { dirname, join, resolve } from "path";
import { fileURLToPath } from "url";

const __dirname = dirname(fileURLToPath(import.meta.url));
const DEFAULT_DB = resolve(__dirname, "../../../../knowledge-base/kb.sqlite");
const DB_PATH = process.env.KB_SQLITE_PATH ?? DEFAULT_DB;

// DB가 없으면 안내 후 종료
let db: Database.Database;
try {
  db = new Database(DB_PATH, { readonly: true });
  db.pragma("journal_mode = WAL");
} catch (err) {
  process.stderr.write(
    `[knowledge-base] DB를 열 수 없습니다 (${DB_PATH}). ` +
    `'npm run init-kb'를 먼저 실행하세요.\n`
  );
  process.exit(1);
}

// ── MCP 서버 ─────────────────────────────────────────────

const server = new McpServer({
  name: "knowledge-base-mcp",
  version: "1.0.0",
});

// ── 도구 1: 통합 FTS 검색 ────────────────────────────────

server.tool(
  "searchKnowledgeBase",
  "지식베이스(코딩규칙/테이블사전/CMS프로세스/오판단이력)에서 관련 항목을 검색합니다. " +
  "ERP 분석 작업 전 반드시 호출해 관련 규칙·이슈·테이블 힌트를 확인하세요.",
  {
    query: z.string().describe("검색 키워드 (테이블명, 업무용어, 증상 등)"),
    source: z
      .enum(["all", "coding_rules", "table_dictionary", "cms_process", "misjudgment_history", "core_rules"])
      .default("all")
      .describe("검색 범위 (기본: all)"),
    limit: z.number().int().min(1).max(20).default(5).describe("최대 반환 개수"),
  },
  async ({ query, source, limit }) => {
    let rows: unknown[];

    if (source === "core_rules") {
      // core_rules는 FTS가 아닌 별도 테이블
      rows = db.prepare("SELECT * FROM core_rules ORDER BY step").all();
    } else {
      const whereSource = source === "all" ? "" : `AND source_table = '${source}'`;
      rows = db
        .prepare(
          `SELECT source_table, source_id, notion_url,
                  snippet(kb_fts, 0, '**', '**', '...', 32) AS title_snippet,
                  snippet(kb_fts, 2, '**', '**', '...', 64) AS content_snippet,
                  rank
           FROM kb_fts
           WHERE kb_fts MATCH ?
           ${whereSource}
           ORDER BY rank
           LIMIT ?`
        )
        .all(query, limit);
    }

    return {
      content: [
        {
          type: "text",
          text: JSON.stringify({ query, source, count: rows.length, results: rows }, null, 2),
        },
      ],
    };
  }
);

// ── 도구 2: 테이블 사전 단건 조회 ───────────────────────

server.tool(
  "getTableInfo",
  "PKG_SU_CALC 패키지에서 사용하는 특정 테이블 정보를 조회합니다. SU_ 프리픽스를 포함한 전체 테이블명으로 조회하세요.",
  {
    table_name: z
      .string()
      .describe("테이블명 (예: SU_EMP_MONTH, SU_FC_CONTRACT_MST_MONTH)"),
  },
  async ({ table_name }) => {
    const row = db
      .prepare(
        `SELECT table_name, korean_name, purpose, procedures, note, column_count, content
         FROM table_dictionary
         WHERE UPPER(table_name) = UPPER(?)
            OR UPPER(table_name) LIKE UPPER(?)`
      )
      .get(table_name, `%${table_name}%`);

    return {
      content: [
        {
          type: "text",
          text: row
            ? JSON.stringify(row, null, 2)
            : `테이블 '${table_name}'을 찾을 수 없습니다. listTableDictionary 도구로 전체 목록을 확인하세요.`,
        },
      ],
    };
  }
);

// ── 도구 3: 코딩 규칙 조회 ──────────────────────────────

server.tool(
  "getCodingRules",
  "코드 수정 작업 전 카테고리별 규칙을 조회합니다. 작업 대상 파일 유형에 맞는 카테고리를 지정하세요.",
  {
    category: z
      .enum(["화면/UI", "JS검증로직", "비즈니스로직", "Mapper/쿼리", "공통", "all"])
      .default("all")
      .describe("규칙 카테고리 (all이면 전체)"),
  },
  async ({ category }) => {
    const rows =
      category === "all"
        ? db.prepare("SELECT rule_id, category, file_patterns, content FROM coding_rules ORDER BY category, rule_id").all()
        : db.prepare("SELECT rule_id, category, file_patterns, content FROM coding_rules WHERE category = ? ORDER BY rule_id").all(category);

    return {
      content: [
        {
          type: "text",
          text: JSON.stringify({ category, count: rows.length, rules: rows }, null, 2),
        },
      ],
    };
  }
);

// ── 도구 4: 핵심 절차 규칙 ──────────────────────────────

server.tool(
  "getCoreRules",
  "AI 코드 수정 절대 준수 규칙 5가지를 반환합니다. 모든 코드 수정 작업 시작 전 확인하세요.",
  {},
  async () => {
    const rules = db.prepare("SELECT * FROM core_rules ORDER BY step").all();
    return {
      content: [{ type: "text", text: JSON.stringify({ rules }, null, 2) }],
    };
  }
);

// ── 도구 5: 파이프라인 매핑 ─────────────────────────────

server.tool(
  "getPipelineMapping",
  "수수료 처리 파이프라인(PRC_ST100~420) 프로시저별 역할과 연관 테이블을 조회합니다.",
  {
    procedure: z
      .string()
      .optional()
      .describe("프로시저명 (예: PRC_ST130). 미지정 시 전체 반환"),
  },
  async ({ procedure }) => {
    const rows = procedure
      ? db.prepare("SELECT * FROM pipeline_mapping WHERE UPPER(procedure) = UPPER(?)").all(procedure)
      : db.prepare("SELECT * FROM pipeline_mapping ORDER BY procedure").all();

    return {
      content: [{ type: "text", text: JSON.stringify({ count: rows.length, pipeline: rows }, null, 2) }],
    };
  }
);

// ── 서버 시작 ────────────────────────────────────────────

const transport = new StdioServerTransport();
await server.connect(transport);
