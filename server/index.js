const express = require("express");
const cookieParser = require("cookie-parser");
const crypto = require("node:crypto");
const db = require("./db");
const { router: authRouter, SESSION_COOKIE } = require("./auth");
const financeRouter = require("./finance");
const accountRouter = require("./account");

const app = express();
const port = Number(process.env.PORT || 3000);
const production = process.env.NODE_ENV === "production";

app.disable("x-powered-by");
app.use(express.json({ limit: "20kb" }));
app.use(cookieParser());

app.use((req, res, next) => {
  const authorization = req.get("Authorization");
  const bearer = authorization && authorization.match(/^Bearer ([a-f0-9]{64})$/);
  const token = bearer ? bearer[1] : req.cookies[SESSION_COOKIE];
  if (token && /^[a-f0-9]{64}$/.test(token)) {
    req.sessionToken = token;
    const tokenHash = crypto.createHash("sha256").update(token).digest("hex");
    const session = db.prepare("SELECT user_id, expires_at FROM sessions WHERE token_hash = ?").get(tokenHash);
    if (session && session.expires_at > Date.now()) {
      req.userId = session.user_id;
    } else if (session) {
      db.prepare("DELETE FROM sessions WHERE token_hash = ?").run(tokenHash);
      res.clearCookie(SESSION_COOKIE, { httpOnly: true, sameSite: "strict", secure: production, path: "/" });
    }
  }
  next();
});

app.get("/api/health", (_req, res) => res.json({ ok: true }));
app.use("/api/auth", authRouter);
app.use("/api", (req, res, next) => {
  if (!req.userId) return res.status(401).json({ error: "Please sign in to continue." });
  return next();
}, accountRouter, financeRouter);

app.use("/api", (_req, res) => res.status(404).json({ error: "API endpoint not found." }));

app.use((error, _req, res, _next) => {
  console.error(error);
  if (res.headersSent) return;
  res.status(500).json({ error: "Something went wrong. Please try again." });
});

const server = app.listen(port, '0.0.0.0', () => {
    console.log(`TrackFlow API listening on http://0.0.0.0:${port}`);
});

function shutdown() {
  db.close();
  server.close(() => process.exit(0));
}
process.on("SIGINT", shutdown);
process.on("SIGTERM", shutdown);
