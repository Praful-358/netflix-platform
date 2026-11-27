import pg from "pg";

/**
 * PostgreSQL access. Credentials arrive as env vars; in EKS they are synced
 * from AWS Secrets Manager by External Secrets (see helm/netflix).
 */
export function createDb(env = process.env) {
  const pool = new pg.Pool({
    host: env.DB_HOST,
    port: Number(env.DB_PORT || 5432),
    database: env.DB_NAME || "netflix",
    user: env.DB_USER,
    password: env.DB_PASSWORD,
    max: 10,
    idleTimeoutMillis: 30_000,
    connectionTimeoutMillis: 5_000,
    // RDS enforces TLS (rds.force_ssl=1). Locally, set DB_SSL=false.
    ssl: env.DB_SSL === "false" ? false : { rejectUnauthorized: false },
  });

  return {
    query: (text, params) => pool.query(text, params),
    ping: () => pool.query("SELECT 1"),
    close: () => pool.end(),
    async migrate() {
      await pool.query(`
        CREATE TABLE IF NOT EXISTS watchlist (
          user_id    TEXT        NOT NULL,
          media_id   INTEGER     NOT NULL,
          media_type TEXT        NOT NULL CHECK (media_type IN ('movie','tv')),
          title      TEXT        NOT NULL,
          added_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
          PRIMARY KEY (user_id, media_id, media_type)
        )`);
    },
  };
}
