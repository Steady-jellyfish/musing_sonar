/**
 * scripts/sync-kb.ts
 *
 * Notion 페이지 본문을 kb.sqlite에 동기화합니다.
 * 콘텐츠가 없는 항목만 처리하므로 반복 실행 가능합니다.
 *
 * 사용법: npx tsx scripts/sync-kb.ts
 * 환경변수: NOTION_API_KEY (필수)
 */

import Database from "better-sqlite3";
import { Client } from "@notionhq/client";
import { join, dirname, resolve } from "path";
import { fileURLToPath } from "url";

const __dirname = dirname(fileURLToPath(import.meta.url));
const ROOT = resolve(__dirname, "..");
const DB_PATH = process.env.KB_SQLITE_PATH ?? join(ROOT, "knowledge-base", "kb.sqlite");

const NOTION_KEY = process.env.NOTION_API_KEY;
if (!NOTION_KEY) {
  console.error("❌ NOTION_API_KEY 환경변수가 없습니다.");
  process.exit(1);
}

const notion = new Client({ auth: NOTION_KEY });
const db = new Database(DB_PATH);
db.pragma("journal_mode = WAL");

// Notion 페이지 본문을 평문으로 변환
async function fetchPageContent(pageId: string): Promise<string> {
  const blocks = await notion.blocks.children.list({ block_id: pageId, page_size: 100 });
  const lines: string[] = [];

  for (const block of blocks.results) {
    const b = block as Record<string, unknown>;
    const type = b.type as string;
    const data = (b[type] as Record<string, unknown>) ?? {};

    const richText = (arr: unknown[]): string =>
      arr.map((t) => (t as Record<string, unknown>).plain_text as string ?? "").join("");

    switch (type) {
      case "paragraph":
        lines.push(richText((data.rich_text as unknown[]) ?? []));
        break;
      case "heading_1":
      case "heading_2":
      case "heading_3":
        lines.push(`## ${richText((data.rich_text as unknown[]) ?? [])}`);
        break;
      case "bulleted_list_item":
      case "numbered_list_item":
        lines.push(`- ${richText((data.rich_text as unknown[]) ?? [])}`);
        break;
      case "callout":
        lines.push(`[주의] ${richText((data.rich_text as unknown[]) ?? [])}`);
        break;
      case "code":
        lines.push(`\`\`\`\n${richText((data.rich_text as unknown[]) ?? [])}\n\`\`\``);
        break;
      case "table_row":
        lines.push(
          ((data.cells as unknown[][]) ?? [])
            .map((cell) => richText(cell))
            .join(" | ")
        );
        break;
    }
  }

  return lines.filter(Boolean).join("\n");
}

// notion_url에서 pageId 추출
function extractId(url: string): string {
  const m = url.match(/([0-9a-f]{32})(?:\?|$)/i);
  if (!m) throw new Error(`Invalid Notion URL: ${url}`);
  return m[1];
}

// 각 테이블별 동기화
type SyncTarget = { table: string; titleCol: string };
// misjudgment_history는 situation/should_have_checked에 이미 데이터가 있으므로 제외
const targets: SyncTarget[] = [
  { table: "coding_rules",     titleCol: "rule_id" },
  { table: "cms_process",      titleCol: "name" },
  { table: "table_dictionary", titleCol: "table_name" },
];

let total = 0;
let synced = 0;

for (const { table, titleCol } of targets) {
  const rows = db.prepare(
    `SELECT id, ${titleCol} as title, notion_url FROM "${table}" WHERE content IS NULL AND notion_url IS NOT NULL`
  ).all() as Array<{ id: string; title: string; notion_url: string }>;

  total += rows.length;
  console.log(`\n📋 ${table}: ${rows.length}건 동기화 필요`);

  for (const row of rows) {
    try {
      const pageId = extractId(row.notion_url);
      const content = await fetchPageContent(pageId);

      db.prepare(`UPDATE "${table}" SET content = ?, synced_at = datetime('now') WHERE id = ?`)
        .run(content || null, row.id);

      // FTS 갱신: FTS5는 UPDATE 미지원 → DELETE + INSERT
      db.prepare(`DELETE FROM kb_fts WHERE source_table = ? AND source_id = ?`)
        .run(table, row.id);
      db.prepare(`
        INSERT INTO kb_fts (title, tags, content, source_table, source_id, notion_url)
        VALUES (?, '', ?, ?, ?, ?)
      `).run(row.title, content || "", table, row.id, row.notion_url);

      console.log(`  ✅ ${row.title}`);
      synced++;

      // Notion API 레이트 리밋 대응 (3req/s)
      await new Promise((r) => setTimeout(r, 350));
    } catch (err) {
      console.error(`  ❌ ${row.title}: ${err instanceof Error ? err.message : String(err)}`);
    }
  }
}

console.log(`\n🎉 동기화 완료: ${synced}/${total}건`);
db.close();
