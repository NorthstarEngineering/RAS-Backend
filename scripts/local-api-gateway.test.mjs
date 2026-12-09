import assert from "node:assert/strict";
import { createHmac, randomUUID } from "node:crypto";
import { test } from "node:test";
import { createLocalAPIGatewayServer } from "./local-api-gateway.mjs";

const secret = Buffer.from("local-api-gateway-test-secret-32-bytes-minimum");
function signToken({ role = "CEO", branchID = "", mustChangePassword = false } = {}) {
  const encode = (value) => Buffer.from(JSON.stringify(value)).toString("base64url");
  const header = encode({ alg: "HS256", typ: "JWT" });
  const payload = encode({
    iss: "restaurant-backend",
    sub: randomUUID(),
    role,
    branch_id: branchID,
    exp: Math.floor(Date.now() / 1000) + 60,
    mcp: mustChangePassword,
  });
  const input = `${header}.${payload}`;
  const signature = createHmac("sha256", secret).update(input).digest("base64url");
  return `${input}.${signature}`;
}

async function startServer(t, proxy, options = {}) {
  const server = createLocalAPIGatewayServer({ secret, proxy, ...options });
  await new Promise((resolve, reject) => {
    server.once("error", reject);
    server.listen(0, "127.0.0.1", resolve);
  });
  t.after(() => new Promise((resolve, reject) => {
    server.closeAllConnections();
    server.close((error) => error ? reject(error) : resolve());
  }));
  return `http://127.0.0.1:${server.address().port}`;
}

test("protected requests require a valid Bearer token and forward verified claims", async (t) => {
  const events = [];
  const base = await startServer(t, async (event) => {
    events.push(event);
    return { statusCode: 200, headers: { "content-type": "application/json" }, body: "{\"ok\":true}" };
  });

  const missing = await fetch(`${base}/api/v1/branches`);
  assert.equal(missing.status, 401);
  assert.equal(events.length, 0);

  const token = signToken();
  const accepted = await fetch(`${base}/api/v1/branches?active=true`, {
    headers: { authorization: `Bearer ${token}` },
  });
  assert.equal(accepted.status, 200);
  assert.equal(events.length, 1);
  assert.equal(events[0].rawPath, "/api/v1/branches");
  assert.equal(events[0].rawQueryString, "active=true");
  assert.equal(events[0].requestContext.authorizer.lambda.role, "CEO");
});

test("login is public and OPTIONS returns 204 without contacting an upstream", async (t) => {
  const events = [];
  const base = await startServer(t, async (event) => {
    events.push(event);
    return { statusCode: 200, headers: {}, body: "login-upstream" };
  });

  const login = await fetch(`${base}/api/v1/auth/login`, { method: "POST", body: "{}" });
  assert.equal(login.status, 200);
  assert.equal(events.length, 1);
  assert.equal(events[0].requestContext.authorizer, undefined);

  const preflight = await fetch(`${base}/api/v1/branches`, { method: "OPTIONS" });
  assert.equal(preflight.status, 204);
  assert.equal(events.length, 1);
});

test("first-login tokens can only reach Auth password-change routes", async (t) => {
  const events = [];
  const base = await startServer(t, async (event) => {
    events.push(event);
    return { statusCode: 200, headers: {}, body: "ok" };
  });
  const token = signToken({ mustChangePassword: true });

  const blocked = await fetch(`${base}/api/v1/sales/shifts`, {
    headers: { authorization: `Bearer ${token}` },
  });
  assert.equal(blocked.status, 403);
  assert.equal(events.length, 0);

  const passwordChange = await fetch(`${base}/api/v1/auth/change-password`, {
    method: "POST",
    headers: { authorization: `Bearer ${token}`, "content-type": "application/json" },
    body: JSON.stringify({ current_password: "old", new_password: "new" }),
  });
  assert.equal(passwordChange.status, 200);
  assert.equal(events.length, 1);
  assert.equal(events[0].requestContext.authorizer.lambda.mcp, true);
});

test("request bodies are capped before proxying", async (t) => {
  const events = [];
  const base = await startServer(t, async (event) => {
    events.push(event);
    return { statusCode: 200, headers: {}, body: "ok" };
  }, { maxBodyBytes: 3 });

  const response = await fetch(`${base}/api/v1/sales`, {
    method: "POST",
    headers: { authorization: `Bearer ${signToken()}` },
    body: "four",
  });
  assert.equal(response.status, 413);
  assert.equal(events.length, 0);
});
