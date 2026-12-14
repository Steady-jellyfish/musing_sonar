import "dotenv/config";

export const env = {
  nodeEnv: process.env.NODE_ENV ?? "development",
  logLevel: process.env.LOG_LEVEL ?? "info",

  port: Number(process.env.PORT ?? 3000),

  anthropicApiKey: process.env.ANTHROPIC_API_KEY ?? "",
  claudeModel: process.env.CLAUDE_MODEL ?? "claude-haiku-4-5-20251001",
  claudeMaxToolLoops: Number(process.env.CLAUDE_MAX_TOOL_LOOPS ?? 15),
  claudeMaxTurns: Number(process.env.CLAUDE_MAX_TURNS ?? 30),
  claudeTimeoutMs: Number(process.env.CLAUDE_TIMEOUT_MS ?? 90000),

  useMockContext: process.env.USE_MOCK_CONTEXT === "true",

  gitCacheDir: process.env.GIT_CACHE_DIR ?? "./.cache/repos",

  gitSync: {
    retryIntervalMs: Number(process.env.GIT_SYNC_RETRY_INTERVAL_MS ?? 300_000),
    maxRetries: Number(process.env.GIT_SYNC_MAX_RETRIES ?? 3),
  },

  dbQueryTimeoutMs: Number(process.env.DB_QUERY_TIMEOUT_MS ?? 30000),

  // 한화라이프랩 ERP DB (나중에 repos.json처럼 동적 매핑 전환 예정)
  erpDb: {
    host: process.env.HANWHA_ERP_DB_HOST ?? "",
    port: Number(process.env.HANWHA_ERP_DB_PORT ?? 3306),
    name: process.env.HANWHA_ERP_DB_NAME ?? "",
    user: process.env.HANWHA_ERP_DB_USER ?? "",
    password: process.env.HANWHA_ERP_DB_PASSWORD ?? "",
  },
} as const;
