import express from "express";
import helmet from "helmet";
import client from "prom-client";

/**
 * Builds the Express app. Dependencies are injected so tests can run
 * without a real database or network access.
 *
 * @param {{ db: { query: Function, ping: Function }, fetchImpl?: typeof fetch,
 *           tmdbKey?: string, tmdbBase?: string }} deps
 */
export function createApp({
  db,
  fetchImpl = fetch,
  tmdbKey = "",
  tmdbBase = "https://api.themoviedb.org/3",
}) {
  const app = express();
  app.disable("x-powered-by");
  app.use(helmet());
  app.use(express.json({ limit: "10kb" }));

  // ---- Prometheus metrics -------------------------------------------------
  const registry = new client.Registry();
  client.collectDefaultMetrics({ register: registry });
  const httpDuration = new client.Histogram({
    name: "http_request_duration_seconds",
    help: "HTTP request latency",
    labelNames: ["method", "route", "status"],
    buckets: [0.01, 0.05, 0.1, 0.3, 0.5, 1, 2, 5],
    registers: [registry],
  });
  app.use((req, res, next) => {
    const end = httpDuration.startTimer();
    res.on("finish", () => {
      end({
        method: req.method,
        route: req.route?.path ?? (req.path.startsWith("/api/tmdb") ? "/api/tmdb/*" : "unmatched"),
        status: res.statusCode,
      });
    });
    next();
  });

  // ---- Health -------------------------------------------------------------
  app.get("/healthz", (_req, res) => res.json({ status: "ok" }));
  app.get("/readyz", async (_req, res) => {
    try {
      await db.ping();
      res.json({ status: "ready" });
    } catch {
      res.status(503).json({ status: "database unavailable" });
    }
  });
  app.get("/metrics", async (_req, res) => {
    res.set("Content-Type", registry.contentType);
    res.end(await registry.metrics());
  });

  // ---- TMDB proxy: the API key stays server-side --------------------------
  app.get(/^\/api\/tmdb\/(.*)$/, async (req, res) => {
    if (!tmdbKey) return res.status(503).json({ error: "TMDB key not configured" });
    const path = req.params[0];
    // Only allow simple TMDB paths (letters, digits, / _ -).
    if (!/^[A-Za-z0-9/_-]+$/.test(path) || path.includes("..")) {
      return res.status(400).json({ error: "invalid path" });
    }
    const url = new URL(`${tmdbBase}/${path}`);
    for (const [k, v] of Object.entries(req.query)) {
      if (k === "api_key" || typeof v !== "string") continue; // never trust a client key
      url.searchParams.set(k, v);
    }
    url.searchParams.set("api_key", tmdbKey);
    try {
      const upstream = await fetchImpl(url, { signal: AbortSignal.timeout(8000) });
      res.status(upstream.status);
      res.set("Cache-Control", "public, max-age=300");
      res.json(await upstream.json());
    } catch {
      res.status(502).json({ error: "upstream request failed" });
    }
  });

  // ---- Watchlist (PostgreSQL) --------------------------------------------
  // Demo identity comes from a header; swap for real auth (Cognito/OIDC) later.
  const userOf = (req) => String(req.get("x-user-id") || "demo").slice(0, 64);

  app.get("/api/watchlist", async (req, res, next) => {
    try {
      const { rows } = await db.query(
        "SELECT media_id, media_type, title, added_at FROM watchlist WHERE user_id = $1 ORDER BY added_at DESC",
        [userOf(req)]
      );
      res.json(rows);
    } catch (e) {
      next(e);
    }
  });

  app.post("/api/watchlist", async (req, res, next) => {
    const { mediaId, mediaType, title } = req.body ?? {};
    if (!Number.isInteger(mediaId) || !["movie", "tv"].includes(mediaType) || typeof title !== "string") {
      return res.status(400).json({ error: "mediaId (int), mediaType (movie|tv) and title are required" });
    }
    try {
      await db.query(
        `INSERT INTO watchlist (user_id, media_id, media_type, title)
         VALUES ($1, $2, $3, $4) ON CONFLICT DO NOTHING`,
        [userOf(req), mediaId, mediaType, title.slice(0, 200)]
      );
      res.status(201).json({ ok: true });
    } catch (e) {
      next(e);
    }
  });

  app.delete("/api/watchlist/:mediaType/:mediaId", async (req, res, next) => {
    const mediaId = Number(req.params.mediaId);
    if (!Number.isInteger(mediaId)) return res.status(400).json({ error: "invalid id" });
    try {
      await db.query("DELETE FROM watchlist WHERE user_id = $1 AND media_id = $2 AND media_type = $3", [
        userOf(req),
        mediaId,
        req.params.mediaType,
      ]);
      res.status(204).end();
    } catch (e) {
      next(e);
    }
  });

  // eslint-disable-next-line no-unused-vars
  app.use((err, _req, res, _next) => {
    console.error(JSON.stringify({ level: "error", msg: err.message }));
    res.status(500).json({ error: "internal error" });
  });

  return app;
}
