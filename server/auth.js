const { Router } = require("express");
const crypto = require("node:crypto");
const nodemailer = require("nodemailer");
const db = require("./db");

const router = Router();
const SESSION_COOKIE = "trackflow_session";
const SESSION_DURATION = 30 * 24 * 60 * 60 * 1000;

function hashPassword(password, salt = crypto.randomBytes(16).toString("hex")) {
  const hash = crypto.scryptSync(password, salt, 64).toString("hex");
  return `${salt}:${hash}`;
}

function passwordMatches(password, storedHash) {
  const [salt, expectedHex] = storedHash.split(":");
  const expected = Buffer.from(expectedHex, "hex");
  const actual = crypto.scryptSync(password, salt, expected.length);
  return expected.length === actual.length && crypto.timingSafeEqual(expected, actual);
}

function cleanUser(user) {
  return {
    id: user.id,
    fullName: user.full_name,
    username: user.username,
    email: user.email,
    dateOfBirth: user.date_of_birth,
    phone: user.phone
  };
}

function issueSession(req, res, userId) {
  const token = crypto.randomBytes(32).toString("hex");
  const expiresAt = Date.now() + SESSION_DURATION;
  db.prepare("INSERT INTO sessions (token_hash, user_id, expires_at) VALUES (?, ?, ?)")
    .run(crypto.createHash("sha256").update(token).digest("hex"), userId, expiresAt);
  const settings = db.prepare("SELECT security_notifications FROM user_settings WHERE user_id = ?")
    .get(userId);
  if (!settings || settings.security_notifications) {
    db.prepare("INSERT INTO notifications (user_id, title, message, kind) VALUES (?, ?, ?, ?)")
      .run(userId, "New sign-in", "A new TrackFlow session was started.", "security");
  }
  if (req.get("X-TrackFlow-Client") === "mobile") return token;
  res.cookie(SESSION_COOKIE, token, {
    httpOnly: true,
    sameSite: "strict",
    secure: process.env.NODE_ENV === "production",
    maxAge: SESSION_DURATION,
    path: "/"
  });
  return null;
}

function validEmail(value) {
  return typeof value === "string" && value.length <= 254 && /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value);
}

function passwordError(value) {
  if (typeof value !== "string" || value.length < 8 || value.length > 128) {
    return "Password must be between 8 and 128 characters.";
  }
  return null;
}

router.post("/register", (req, res) => {
  const { fullName, username, email, password, dateOfBirth, phone } = req.body;
  if (typeof fullName !== "string" || fullName.trim().length < 2 || fullName.trim().length > 80) {
    return res.status(400).json({ error: "Enter your full name." });
  }
  if (typeof username !== "string" || !/^[a-zA-Z0-9_]{3,24}$/.test(username)) {
    return res.status(400).json({ error: "Username must be 3–24 letters, numbers, or underscores." });
  }
  if (!validEmail(email)) return res.status(400).json({ error: "Enter a valid email address." });
  const invalidPassword = passwordError(password);
  if (invalidPassword) return res.status(400).json({ error: invalidPassword });
  const parsedDateOfBirth = typeof dateOfBirth === "string" && /^\d{4}-\d{2}-\d{2}$/.test(dateOfBirth)
    ? new Date(`${dateOfBirth}T00:00:00Z`) : null;
  if (!parsedDateOfBirth || Number.isNaN(parsedDateOfBirth.getTime()) ||
      parsedDateOfBirth.toISOString().slice(0, 10) !== dateOfBirth || dateOfBirth >= new Date().toISOString().slice(0, 10)) {
    return res.status(400).json({ error: "Enter a valid date of birth in the past." });
  }
  if (typeof phone !== "string" || phone.trim().length < 7 || phone.trim().length > 24) {
    return res.status(400).json({ error: "Enter a valid phone number." });
  }

  try {
    const createAccount = db.transaction(() => {
      const result = db.prepare(`
        INSERT INTO users (full_name, username, email, password_hash, date_of_birth, phone)
        VALUES (?, ?, ?, ?, ?, ?)
      `).run(fullName.trim(), username.trim(), email.trim().toLowerCase(), hashPassword(password), dateOfBirth, phone.trim());
      db.prepare("INSERT INTO wallets (user_id, name, type, initial_balance) VALUES (?, 'Cash', 'cash', 0)")
        .run(result.lastInsertRowid);
      return db.prepare("SELECT * FROM users WHERE id = ?").get(result.lastInsertRowid);
    });
    const user = createAccount();
    const sessionToken = issueSession(req, res, user.id);
    return res.status(201).json({ user: cleanUser(user), ...(sessionToken ? { sessionToken } : {}) });
  } catch (error) {
    if (error.code === "SQLITE_CONSTRAINT_UNIQUE") {
      return res.status(409).json({ error: "That email or username is already registered." });
    }
    throw error;
  }
});

router.post("/login", (req, res) => {
  const { login, password } = req.body;
  if (typeof login !== "string" || typeof password !== "string" || password.length > 128) {
    return res.status(400).json({ error: "Enter your email or username and password." });
  }
  const user = db.prepare("SELECT * FROM users WHERE email = ? OR username = ?").get(login.trim(), login.trim());
  if (!user || !passwordMatches(password, user.password_hash)) {
    return res.status(401).json({ error: "The email, username, or password is incorrect." });
  }
  const sessionToken = issueSession(req, res, user.id);
  return res.json({ user: cleanUser(user), ...(sessionToken ? { sessionToken } : {}) });
});

router.post("/logout", (req, res) => {
  const token = req.sessionToken || req.cookies[SESSION_COOKIE];
  if (token) db.prepare("DELETE FROM sessions WHERE token_hash = ?")
    .run(crypto.createHash("sha256").update(token).digest("hex"));
  res.clearCookie(SESSION_COOKIE, {
    httpOnly: true,
    sameSite: "strict",
    secure: process.env.NODE_ENV === "production",
    path: "/"
  });
  return res.json({ ok: true });
});

router.get("/me", (req, res) => {
  if (!req.userId) return res.status(401).json({ error: "Please sign in to continue." });
  const user = db.prepare("SELECT * FROM users WHERE id = ?").get(req.userId);
  return res.json({ user: cleanUser(user) });
});

router.post("/forgot", async (req, res, next) => {
  const email = typeof req.body.email === "string" ? req.body.email.trim().toLowerCase() : "";
  if (!validEmail(email)) return res.status(400).json({ error: "Enter a valid email address." });
  const smtpConfigured = Boolean(process.env.SMTP_HOST && process.env.SMTP_USER && process.env.SMTP_PASS);
  if (process.env.NODE_ENV === "production" && !smtpConfigured) {
    return res.status(503).json({ error: "Password reset email is not configured. Please contact the administrator." });
  }
  const user = db.prepare("SELECT id, email FROM users WHERE email = ?").get(email);
  const response = { message: "If an account exists for that email, a verification code has been sent." };
  if (!user) return res.json(response);

  try {
    const code = crypto.randomInt(0, 1_000_000).toString().padStart(6, "0");
    const salt = crypto.randomBytes(16).toString("hex");
    const codeHash = crypto.scryptSync(code, salt, 32).toString("hex");
    db.prepare(`
      INSERT INTO password_resets (user_id, code_salt, code_hash, expires_at, attempts, verified)
      VALUES (?, ?, ?, ?, 0, 0)
      ON CONFLICT(user_id) DO UPDATE SET code_salt = excluded.code_salt,
        code_hash = excluded.code_hash, expires_at = excluded.expires_at, attempts = 0, verified = 0
    `).run(user.id, salt, codeHash, Date.now() + 10 * 60 * 1000);

    if (smtpConfigured) {
      const transport = nodemailer.createTransport({
        host: process.env.SMTP_HOST,
        port: Number(process.env.SMTP_PORT || 587),
        secure: process.env.SMTP_SECURE === "true",
        auth: { user: process.env.SMTP_USER, pass: process.env.SMTP_PASS }
      });
      await transport.sendMail({
        from: process.env.SMTP_FROM || process.env.SMTP_USER,
        to: user.email,
        subject: "Your TrackFlow verification code",
        text: `Your TrackFlow password reset code is ${code}. It expires in 10 minutes.`
      });
    } else {
      response.devCode = code;
      console.info(`[TrackFlow] Local password reset code for ${email}: ${code}`);
    }
    return res.json(response);
  } catch (error) {
    return next(error);
  }
});

router.post("/verify-code", (req, res) => {
  const email = typeof req.body.email === "string" ? req.body.email.trim().toLowerCase() : "";
  const code = typeof req.body.code === "string" ? req.body.code.trim() : "";
  if (!validEmail(email) || !/^\d{6}$/.test(code)) {
    return res.status(400).json({ error: "Enter the email address and six-digit code." });
  }
  const user = db.prepare("SELECT id FROM users WHERE email = ?").get(email);
  const reset = user && db.prepare("SELECT * FROM password_resets WHERE user_id = ?").get(user.id);
  if (!reset || reset.expires_at < Date.now() || reset.attempts >= 5 || reset.verified) {
    return res.status(400).json({ error: "That code is invalid or expired. Request a new one." });
  }
  const actual = crypto.scryptSync(code, reset.code_salt, 32);
  const expected = Buffer.from(reset.code_hash, "hex");
  if (!crypto.timingSafeEqual(actual, expected)) {
    db.prepare("UPDATE password_resets SET attempts = attempts + 1 WHERE user_id = ?").run(user.id);
    return res.status(400).json({ error: "That code is incorrect. Check it and try again." });
  }
  db.prepare("UPDATE password_resets SET verified = 1 WHERE user_id = ?").run(user.id);
  return res.json({ ok: true });
});

router.post("/reset-password", (req, res) => {
  const email = typeof req.body.email === "string" ? req.body.email.trim().toLowerCase() : "";
  const password = req.body.password;
  const invalidPassword = passwordError(password);
  if (!validEmail(email)) return res.status(400).json({ error: "Enter a valid email address." });
  if (invalidPassword) return res.status(400).json({ error: invalidPassword });
  const user = db.prepare("SELECT id FROM users WHERE email = ?").get(email);
  const reset = user && db.prepare("SELECT * FROM password_resets WHERE user_id = ?").get(user.id);
  if (!reset || reset.expires_at < Date.now() || !reset.verified) {
    return res.status(400).json({ error: "Verify a current code before choosing a new password." });
  }
  const updatePassword = db.transaction(() => {
    db.prepare("UPDATE users SET password_hash = ? WHERE id = ?").run(hashPassword(password), user.id);
    db.prepare("DELETE FROM password_resets WHERE user_id = ?").run(user.id);
    db.prepare("DELETE FROM sessions WHERE user_id = ?").run(user.id);
  });
  updatePassword();
  return res.json({ ok: true, message: "Your password has been updated. Please sign in." });
});

module.exports = { router, SESSION_COOKIE, SESSION_DURATION };
