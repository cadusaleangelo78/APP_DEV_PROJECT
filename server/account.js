const { Router } = require("express");
const crypto = require("node:crypto");
const db = require("./db");

const router = Router();

function passwordMatches(password, storedHash) {
  const [salt, expectedHex] = storedHash.split(":");
  const expected = Buffer.from(expectedHex, "hex");
  const actual = crypto.scryptSync(password, salt, expected.length);
  return expected.length === actual.length && crypto.timingSafeEqual(expected, actual);
}

function userProfile(user) {
  return {
    id: user.id,
    fullName: user.full_name,
    username: user.username,
    email: user.email,
    phone: user.phone,
    profilePicture: user.profile_picture
  };
}

const settingColumns = [
  "transaction_notifications",
  "income_notifications",
  "expense_notifications",
  "budget_reminders",
  "monthly_summaries",
  "security_notifications"
];

function getSettings(userId) {
  db.prepare("INSERT OR IGNORE INTO user_settings (user_id) VALUES (?)").run(userId);
  const row = db.prepare("SELECT * FROM user_settings WHERE user_id = ?").get(userId);
  return {
    transactionNotifications: Boolean(row.transaction_notifications),
    incomeNotifications: Boolean(row.income_notifications),
    expenseNotifications: Boolean(row.expense_notifications),
    budgetReminders: Boolean(row.budget_reminders),
    monthlySummaries: Boolean(row.monthly_summaries),
    securityNotifications: Boolean(row.security_notifications),
    theme: row.theme
  };
}

router.get("/settings", (req, res) => res.json({
  user: userProfile(db.prepare("SELECT * FROM users WHERE id = ?").get(req.userId)),
  settings: getSettings(req.userId)
}));

router.patch("/settings", (req, res) => {
  const allowed = {
    transactionNotifications: "transaction_notifications",
    incomeNotifications: "income_notifications",
    expenseNotifications: "expense_notifications",
    budgetReminders: "budget_reminders",
    monthlySummaries: "monthly_summaries",
    securityNotifications: "security_notifications"
  };
  const updates = [];
  const values = [];
  for (const [key, column] of Object.entries(allowed)) {
    if (Object.hasOwn(req.body, key)) {
      if (typeof req.body[key] !== "boolean") {
        return res.status(400).json({ error: `Choose a valid value for ${key}.` });
      }
      updates.push(`${column} = ?`);
      values.push(Number(req.body[key]));
    }
  }
  if (Object.hasOwn(req.body, "theme")) {
    if (!["light", "dark", "system"].includes(req.body.theme)) {
      return res.status(400).json({ error: "Choose light, dark, or system appearance." });
    }
    updates.push("theme = ?");
    values.push(req.body.theme);
  }
  if (!updates.length) return res.status(400).json({ error: "There are no settings to save." });
  db.prepare("INSERT OR IGNORE INTO user_settings (user_id) VALUES (?)").run(req.userId);
  db.prepare(`UPDATE user_settings SET ${updates.join(", ")} WHERE user_id = ?`).run(...values, req.userId);
  return res.json({ settings: getSettings(req.userId) });
});

router.patch("/profile", (req, res) => {
  const { fullName, username, email, phone, profilePicture } = req.body;
  if (typeof fullName !== "string" || fullName.trim().length < 2 || fullName.trim().length > 80) {
    return res.status(400).json({ error: "Name must be between 2 and 80 characters." });
  }
  if (typeof username !== "string" || !/^[a-zA-Z0-9_]{3,24}$/.test(username)) {
    return res.status(400).json({ error: "Username must be 3–24 letters, numbers, or underscores." });
  }
  if (typeof email !== "string" || email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    return res.status(400).json({ error: "Enter a valid email address." });
  }
  if (typeof phone !== "string" || phone.trim().length < 7 || phone.trim().length > 24) {
    return res.status(400).json({ error: "Enter a valid phone number." });
  }
  if (profilePicture !== undefined && profilePicture !== null &&
      (typeof profilePicture !== "string" || profilePicture.length > 500 ||
       !/^https:\/\/\S+$/i.test(profilePicture))) {
    return res.status(400).json({ error: "Profile picture must be an HTTPS image URL." });
  }
  try {
    db.prepare(`UPDATE users SET full_name = ?, username = ?, email = ?, phone = ?, profile_picture = ?
      WHERE id = ?`).run(fullName.trim(), username.trim(), email.trim().toLowerCase(),
      phone.trim(), profilePicture || null, req.userId);
  } catch (error) {
    if (error.code === "SQLITE_CONSTRAINT_UNIQUE") {
      return res.status(409).json({ error: "That email or username is already in use." });
    }
    throw error;
  }
  return res.json({ user: userProfile(db.prepare("SELECT * FROM users WHERE id = ?").get(req.userId)) });
});

router.post("/change-password", (req, res) => {
  const { currentPassword, newPassword } = req.body;
  if (typeof currentPassword !== "string" || typeof newPassword !== "string" ||
      newPassword.length < 8 || newPassword.length > 128) {
    return res.status(400).json({ error: "Enter your current password and a new password of 8–128 characters." });
  }
  const user = db.prepare("SELECT password_hash FROM users WHERE id = ?").get(req.userId);
  if (!passwordMatches(currentPassword, user.password_hash)) {
    return res.status(403).json({ error: "Your current password is incorrect." });
  }
  const salt = crypto.randomBytes(16).toString("hex");
  const hash = crypto.scryptSync(newPassword, salt, 64).toString("hex");
  db.prepare("UPDATE users SET password_hash = ? WHERE id = ?").run(`${salt}:${hash}`, req.userId);
  const settings = db.prepare("SELECT security_notifications FROM user_settings WHERE user_id = ?")
    .get(req.userId);
  if (!settings || settings.security_notifications) {
    db.prepare("INSERT INTO notifications (user_id, title, message, kind) VALUES (?, ?, ?, ?)")
      .run(req.userId, "Password changed", "Your TrackFlow password was updated.", "security");
  }
  return res.json({ ok: true });
});

router.get("/sessions", (req, res) => {
  const sessions = db.prepare(`SELECT expires_at AS expiresAt FROM sessions
    WHERE user_id = ? AND expires_at > ? ORDER BY expires_at DESC`)
    .all(req.userId, Date.now());
  return res.json({ sessions });
});

router.delete("/account", (req, res) => {
  const { password } = req.body;
  const user = db.prepare("SELECT password_hash FROM users WHERE id = ?").get(req.userId);
  if (typeof password !== "string" || !passwordMatches(password, user.password_hash)) {
    return res.status(403).json({ error: "Enter your current password to delete this account." });
  }
  db.prepare("DELETE FROM users WHERE id = ?").run(req.userId);
  return res.json({ ok: true });
});

router.post("/feedback", (req, res) => {
  const message = req.body.message;
  if (typeof message !== "string" || message.trim().length < 5 || message.trim().length > 2000) {
    return res.status(400).json({ error: "Feedback must be between 5 and 2,000 characters." });
  }
  db.prepare("INSERT INTO feedback (user_id, message) VALUES (?, ?)").run(req.userId, message.trim());
  return res.status(201).json({ ok: true });
});

router.get("/notifications", (req, res) => {
  const notifications = db.prepare(`SELECT id, title, message, kind, is_read AS isRead, created_at AS createdAt
    FROM notifications WHERE user_id = ? ORDER BY created_at DESC, id DESC LIMIT 100`).all(req.userId);
  const unread = db.prepare("SELECT COUNT(*) AS count FROM notifications WHERE user_id = ? AND is_read = 0")
    .get(req.userId).count;
  return res.json({ notifications, unread });
});

router.patch("/notifications/read-all", (req, res) => {
  db.prepare("UPDATE notifications SET is_read = 1 WHERE user_id = ?").run(req.userId);
  return res.json({ ok: true });
});

router.patch("/notifications/:id/read", (req, res) => {
  const result = db.prepare("UPDATE notifications SET is_read = 1 WHERE id = ? AND user_id = ?")
    .run(Number(req.params.id), req.userId);
  return result.changes ? res.json({ ok: true }) : res.status(404).json({ error: "Notification not found." });
});

router.delete("/notifications", (req, res) => {
  db.prepare("DELETE FROM notifications WHERE user_id = ?").run(req.userId);
  return res.json({ ok: true });
});

router.delete("/notifications/:id", (req, res) => {
  const result = db.prepare("DELETE FROM notifications WHERE id = ? AND user_id = ?")
    .run(Number(req.params.id), req.userId);
  return result.changes ? res.json({ ok: true }) : res.status(404).json({ error: "Notification not found." });
});

module.exports = router;
