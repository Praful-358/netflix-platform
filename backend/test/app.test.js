import test from "node:test";
import assert from "node:assert/strict";
import { createApp } from "../src/app.js";

const fakeDb = (overrides = {}) => ({
  query: async () => ({ rows: [] }),
  ping: async () => {},
  ...overrides,
});

async function withServer(app, fn) {
  const server = app.listen(0);
  try {
    await fn(`http://127.0.0.1:${server.address().port}`);
  } finally {
    server.close();
  }
}

test("healthz returns ok", async () => {
  await withServer(createApp({ db: fakeDb() }), async (base) => {
    const r = await fetch(`${base}/healthz`);
    assert.equal(r.status, 200);
    assert.deepEqual(await r.json(), { status: "ok" });
  });
});

test("readyz returns 503 when the database is down", async () => {
  const db = fakeDb({ ping: async () => { throw new Error("down"); } });
  await withServer(createApp({ db }), async (base) => {
    assert.equal((await fetch(`${base}/readyz`)).status, 503);
  });
});

test("tmdb proxy injects the server key and drops a client key", async () => {
  let seen;
  const fetchImpl = async (url) => {
    seen = url;
    return { status: 200, json: async () => ({ results: [] }) };
  };
  await withServer(createApp({ db: fakeDb(), fetchImpl, tmdbKey: "SERVER_KEY" }), async (base) => {
    const r = await fetch(`${base}/api/tmdb/movie/popular?page=2&api_key=EVIL`);
    assert.equal(r.status, 200);
    assert.equal(seen.searchParams.get("api_key"), "SERVER_KEY");
    assert.equal(seen.searchParams.get("page"), "2");
  });
});

test("tmdb proxy rejects path traversal", async () => {
  await withServer(createApp({ db: fakeDb(), tmdbKey: "k" }), async (base) => {
    const r = await fetch(`${base}/api/tmdb/..%2Fadmin`);
    assert.equal(r.status, 400);
  });
});

test("watchlist POST validates input", async () => {
  await withServer(createApp({ db: fakeDb() }), async (base) => {
    const r = await fetch(`${base}/api/watchlist`, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ mediaId: "x" }),
    });
    assert.equal(r.status, 400);
  });
});

test("metrics endpoint exposes prometheus format", async () => {
  await withServer(createApp({ db: fakeDb() }), async (base) => {
    const text = await (await fetch(`${base}/metrics`)).text();
    assert.match(text, /http_request_duration_seconds/);
  });
});
