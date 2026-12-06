/**
 * scripts/init-kb.ts
 *
 * knowledge-base/kb.sqlite 파일을 초기화하고 시드 데이터를 삽입합니다.
 * 최초 1회 또는 DB를 초기화할 때 실행하세요.
 *
 * 사용법: npx tsx scripts/init-kb.ts
 */

import Database from "better-sqlite3";
import { readFileSync, readdirSync } from "fs";
import { join, dirname, resolve } from "path";
import { fileURLToPath } from "url";

const __dirname = dirname(fileURLToPath(import.meta.url));
const ROOT = resolve(__dirname, "..");
const KB_DIR = join(ROOT, "knowledge-base");
const DB_PATH = process.env.KB_SQLITE_PATH ?? join(KB_DIR, "kb.sqlite");

console.log(`📂 DB 경로: ${DB_PATH}`);

const db = new Database(DB_PATH);
db.pragma("journal_mode = WAL");
db.pragma("foreign_keys = ON");

// 1. 스키마 적용
const schema = readFileSync(join(KB_DIR, "schema.sql"), "utf-8");
db.exec(schema);
console.log("✅ 스키마 적용 완료");

// 2. 시드 파일 순서대로 실행
const seedDir = join(KB_DIR, "seed");
const seedFiles = readdirSync(seedDir)
  .filter((f) => f.endsWith(".sql"))
  .sort();

for (const file of seedFiles) {
  const sql = readFileSync(join(seedDir, file), "utf-8");
  db.exec(sql);
  console.log(`✅ 시드 적용: ${file}`);
}

// 3. 결과 요약
const counts = {
  table_dictionary:    (db.prepare("SELECT COUNT(*) as n FROM table_dictionary").get() as { n: number }).n,
  cms_process:         (db.prepare("SELECT COUNT(*) as n FROM cms_process").get() as { n: number }).n,
  coding_rules:        (db.prepare("SELECT COUNT(*) as n FROM coding_rules").get() as { n: number }).n,
  misjudgment_history: (db.prepare("SELECT COUNT(*) as n FROM misjudgment_history").get() as { n: number }).n,
  core_rules:          (db.prepare("SELECT COUNT(*) as n FROM core_rules").get() as { n: number }).n,
  pipeline_mapping:    (db.prepare("SELECT COUNT(*) as n FROM pipeline_mapping").get() as { n: number }).n,
  kb_fts:              (db.prepare("SELECT COUNT(*) as n FROM kb_fts").get() as { n: number }).n,
};

console.log("\n📊 초기화 결과:");
for (const [table, count] of Object.entries(counts)) {
  console.log(`  ${table}: ${count}건`);
}

// 4. 콘텐츠가 없는 항목 안내
const missingContent = db.prepare(`
  SELECT 'coding_rules' as tbl, COUNT(*) as n FROM coding_rules WHERE content IS NULL
  UNION ALL
  SELECT 'cms_process',         COUNT(*) FROM cms_process     WHERE content IS NULL
  UNION ALL
  SELECT 'table_dictionary',    COUNT(*) FROM table_dictionary WHERE content IS NULL
`).all() as Array<{ tbl: string; n: number }>;

const totalMissing = missingContent.reduce((s, r) => s + r.n, 0);
if (totalMissing > 0) {
  console.log(`\n⚠️  콘텐츠 미동기 항목 ${totalMissing}건 — 'npm run sync-kb' 실행 필요`);
  missingContent.forEach((r) => r.n > 0 && console.log(`  ${r.tbl}: ${r.n}건`));
} else {
  console.log("\n🎉 모든 항목 콘텐츠 동기 완료");
}

db.close();
console.log("\n✅ KB 초기화 완료");
