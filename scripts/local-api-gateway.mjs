import { createServer as createHTTPServer } from "node:http";
import { randomUUID } from "node:crypto";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";
import { handler as proxyRequest } from "../infra/terraform/dev/request-proxy.mjs";
import { parseAndVerify } from "../infra/terraform/dev/jwt-authorizer/jwt.mjs";

const host = "127.0.0.1";

const publicRoutes = new Set([
  "POST /api/v1/auth/login",
  "POST /api/v1/auth/refresh",
  "POST /api/v1/auth/logout",
  "GET /health",
  ...[
    "auth", "branches", "attendance", "central-kitchen", "menu", "sales",
    "cost", "transfers", "reports", "stock",
  ].map((name) => `GET /api/v1/${name}/health`),
  "GET /api/v1/transfers/health",
  "GET /api/v1/stock/health",
]);

const passwordChangeRoutes = new Set([
  "GET /api/v1/auth/me",
  "POST /api/v1/auth/change-password",
]);

function sendJSON(response, statusCode, body) {
  response.writeHead(statusCode, { "content-type": "application/json; charset=utf-8" });
  response.end(JSON.stringify(body));
}

async function readBody(request, maxBytes) {
  const chunks = [];
  let size = 0;
  for await (const chunk of request) {
    size += chunk.length;
    if (size > maxBytes) throw new RangeError("request body too large");
    chunks.push(chunk);
  }
  return Buffer.concat(chunks);
}

export function createLocalAPIGatewayServer({
  secret = Buffer.from(process.env.JWT_SECRET || "", "utf8"),
  proxy = proxyRequest,
  maxBodyBytes = 1024 * 1024,
} = {}) {
  if (!Buffer.isBuffer(secret) || secret.length < 32) {
    throw new Error("JWT_SECRET must be set to at least 32 bytes; load it from the ignored local .env file.");
  }

  return createHTTPServer(async (request, response) => {
    const url = new URL(request.url || "/", `http://${host}`);
    const method = (request.method || "GET").toUpperCase();
    const path = url.pathname;

    if (method === "OPTIONS") {
      response.writeHead(204);
      response.end();
      return;
    }

    const routeKey = `${method} ${path}`;
    let claims;
    if (!publicRoutes.has(routeKey)) {
      const authorization = request.headers.authorization || "";
      const match = /^Bearer\s+([^\s]+)$/i.exec(authorization.trim());
      claims = match ? parseAndVerify(match[1], secret) : null;
      if (!claims) {
        sendJSON(response, 401, { error: { code: "UNAUTHORIZED", message: "authentication required" } });
        return;
      }
      if (claims.mcp && !passwordChangeRoutes.has(routeKey)) {
        sendJSON(response, 403, { error: { code: "PASSWORD_CHANGE_REQUIRED", message: "change password before continuing" } });
        return;
      }
    }

    let body;
    try {
      body = await readBody(request, maxBodyBytes);
    } catch (error) {
      const tooLarge = error instanceof RangeError;
      sendJSON(response, tooLarge ? 413 : 400, { error: { code: tooLarge ? "BODY_TOO_LARGE" : "INVALID_REQUEST", message: tooLarge ? `request body exceeds ${maxBodyBytes} bytes` : "unable to read request body" } });
      return;
    }

    const event = {
      rawPath: path,
      rawQueryString: url.search.slice(1),
      headers: request.headers,
      body: body.length ? body.toString("utf8") : undefined,
      isBase64Encoded: false,
      requestContext: {
        stage: "$default",
        requestId: randomUUID(),
        http: { method },
        authorizer: claims ? { lambda: claims } : undefined,
      },
    };

    try {
      const result = await proxy(event);
      const headers = { ...result.headers };
      if (result.isBase64Encoded && result.body) {
        response.writeHead(result.statusCode, headers);
        response.end(Buffer.from(result.body, "base64"));
      } else {
        response.writeHead(result.statusCode, headers);
        response.end(result.body || "");
      }
      console.log(`${method} ${path} ${result.statusCode}`);
    } catch {
      sendJSON(response, 502, { error: { code: "UPSTREAM_UNAVAILABLE", message: "local backend service unavailable" } });
      console.log(`${method} ${path} 502`);
    }
  });
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  const port = Number.parseInt(process.env.LOCAL_API_GATEWAY_PORT || "8000", 10);
  process.env.BACKEND_PRIVATE_IP = "127.0.0.1";
  const server = createLocalAPIGatewayServer();
  server.listen(port, host, () => {
    console.log(`RAS local API gateway listening on http://${host}:${port}`);
  });
}
