import { createApp } from "./app.js";
import { createDb } from "./db.js";

const db = createDb();

// Retry migration so the pod survives a database that is still starting.
for (let attempt = 1; ; attempt++) {
  try {
    await db.migrate();
    break;
  } catch (e) {
    if (attempt >= 10) {
      console.error(JSON.stringify({ level: "fatal", msg: `migration failed: ${e.message}` }));
      process.exit(1);
    }
    console.warn(JSON.stringify({ level: "warn", msg: `db not ready (attempt ${attempt}): ${e.message}` }));
    await new Promise((r) => setTimeout(r, 3000));
  }
}

const app = createApp({ db, tmdbKey: process.env.TMDB_API_KEY });
const port = Number(process.env.PORT || 3000);
const server = app.listen(port, () => console.log(JSON.stringify({ level: "info", msg: `listening on ${port}` })));

// Graceful shutdown for rolling updates.
for (const sig of ["SIGTERM", "SIGINT"]) {
  process.on(sig, () => {
    server.close(async () => {
      await db.close();
      process.exit(0);
    });
  });
}
