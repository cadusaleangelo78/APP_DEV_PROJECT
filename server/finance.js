const { Router } = require("express");
const db = require("./db");

const router = Router();

function createNotification(userId, title, message, kind) {
  db.prepare("INSERT INTO notifications (user_id, title, message, kind) VALUES (?, ?, ?, ?)")
    .run(userId, title, message, kind);
}

function createTransactionNotification(userId, title, message, kind) {
  const settings = db.prepare(`SELECT transaction_notifications, income_notifications, expense_notifications
    FROM user_settings WHERE user_id = ?`).get(userId);
  const enabled = !settings || (settings.transaction_notifications &&
    (kind === "income" ? settings.income_notifications
      : kind === "expense" ? settings.expense_notifications : true));
  if (enabled) createNotification(userId, title, message, kind);
}

function toCents(value) {
  if (typeof value !== "number" && typeof value !== "string") return null;
  const amount = Number(value);
  if (!Number.isFinite(amount) || amount <= 0 || amount > 1_000_000_000) return null;
  return Math.round(amount * 100);
}

function parseInitialBalance(value) {
  if (value === undefined || value === null || value === "") return 0;
  if (typeof value !== "number" && typeof value !== "string") return null;
  const amount = Number(value);
  if (!Number.isFinite(amount) || Math.abs(amount) > 1_000_000_000) return null;
  return Math.round(amount * 100);
}

function validDate(value) {
  return typeof value === "string" && /^\d{4}-\d{2}-\d{2}$/.test(value) &&
    !Number.isNaN(Date.parse(`${value}T00:00:00Z`)) &&
    new Date(`${value}T00:00:00Z`).toISOString().slice(0, 10) === value;
}

function walletRow(wallet) {
  return {
    id: wallet.id,
    name: wallet.name,
    bankName: wallet.bank_name || wallet.name,
    cardholderName: wallet.cardholder_name || "",
    cardColor: wallet.card_color || "#347F71",
    createdAt: wallet.created_at,
    type: wallet.type,
    lastFour: wallet.last_four,
    balance: wallet.initial_balance + wallet.income - wallet.expenses,
    initialBalance: wallet.initial_balance
  };
}

function getWallets(userId) {
  return db.prepare(`
    SELECT w.id, w.name, w.bank_name, w.cardholder_name, w.card_color, w.created_at,
      w.type, w.last_four, w.initial_balance,
      COALESCE(SUM(CASE WHEN t.type = 'income' THEN t.amount ELSE 0 END), 0) AS income,
      COALESCE(SUM(CASE WHEN t.type = 'expense' THEN t.amount ELSE 0 END), 0) AS expenses
    FROM wallets w
    LEFT JOIN transactions t ON t.wallet_id = w.id AND t.user_id = w.user_id
    WHERE w.user_id = ?
    GROUP BY w.id
    ORDER BY w.created_at DESC, w.id DESC
  `).all(userId).map(walletRow);
}

function getTransaction(id, userId) {
  return db.prepare(`
    SELECT t.id, t.wallet_id AS walletId, t.type, t.amount, t.description,
      t.transaction_date AS date, c.name AS category, w.name AS walletName
    FROM transactions t
    JOIN categories c ON c.id = t.category_id
    JOIN wallets w ON w.id = t.wallet_id
    WHERE t.id = ? AND t.user_id = ?
  `).get(id, userId);
}

function validWallet(userId, walletId) {
  return Number.isInteger(Number(walletId)) &&
    Boolean(db.prepare("SELECT id FROM wallets WHERE id = ? AND user_id = ?").get(Number(walletId), userId));
}

function validateWallet(req, res, next) {
  const { name, bankName, cardholderName, cardColor, type, initialBalance, lastFour } = req.body;
  if (typeof name !== "string" || name.trim().length < 2 || name.trim().length > 40) {
    return res.status(400).json({ error: "Wallet name must be between 2 and 40 characters." });
  }
  if (!["cash", "debit", "credit", "savings"].includes(type)) {
    return res.status(400).json({ error: "Choose a valid wallet type." });
  }
  const cents = parseInitialBalance(initialBalance);
  if (cents === null) return res.status(400).json({ error: "Enter a valid starting balance." });
  if (lastFour !== undefined && lastFour !== null && lastFour !== "" && !/^\d{4}$/.test(String(lastFour))) {
    return res.status(400).json({ error: "Card details should include only the last four digits." });
  }
  if (bankName !== undefined && (typeof bankName !== "string" || bankName.trim().length > 50)) {
    return res.status(400).json({ error: "Bank name must be 50 characters or fewer." });
  }
  if (cardholderName !== undefined && (typeof cardholderName !== "string" || cardholderName.trim().length > 80)) {
    return res.status(400).json({ error: "Cardholder name must be 80 characters or fewer." });
  }
  if (cardColor !== undefined && !/^#[0-9a-fA-F]{6}$/.test(cardColor)) {
    return res.status(400).json({ error: "Choose a valid card color." });
  }
  req.walletInput = {
    name: name.trim(),
    bankName: bankName?.trim() || name.trim(),
    cardholderName: cardholderName?.trim() || "",
    cardColor: cardColor || "#347F71",
    type,
    cents,
    lastFour: lastFour ? String(lastFour) : null
  };
  return next();
}

router.get("/summary", (req, res) => {
  const aggregate = db.prepare(`
    SELECT
      COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS income,
      COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS expenses
    FROM transactions WHERE user_id = ?
  `).get(req.userId);
  const wallets = getWallets(req.userId);
  const recent = db.prepare(`
    SELECT t.id, t.wallet_id AS walletId, t.type, t.amount, t.description,
      t.transaction_date AS date, c.name AS category, w.name AS walletName
    FROM transactions t
    JOIN categories c ON c.id = t.category_id
    JOIN wallets w ON w.id = t.wallet_id
    WHERE t.user_id = ?
    ORDER BY t.transaction_date DESC, t.id DESC LIMIT 6
  `).all(req.userId);
  return res.json({
    income: aggregate.income,
    expenses: aggregate.expenses,
    balance: wallets.reduce((total, wallet) => total + wallet.balance, 0),
    wallets,
    recent
  });
});

router.get("/wallets", (req, res) => res.json({ wallets: getWallets(req.userId) }));

router.post("/wallets", validateWallet, (req, res) => {
  const { name, bankName, cardholderName, cardColor, type, cents, lastFour } = req.walletInput;
  const result = db.prepare(`
    INSERT INTO wallets
      (user_id, name, bank_name, cardholder_name, card_color, type, initial_balance, last_four)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
  `).run(req.userId, name, bankName, cardholderName, cardColor, type, cents, lastFour);
  if (type === "debit" || type === "credit") {
    createNotification(req.userId, "Bank card added", `${bankName} was added to your accounts.`, "card");
  }
  return res.status(201).json({ wallet: getWallets(req.userId).find((wallet) => wallet.id === Number(result.lastInsertRowid)) });
});

router.patch("/wallets/:id", validateWallet, (req, res) => {
  const walletId = Number(req.params.id);
  if (!Number.isInteger(walletId) || !validWallet(req.userId, walletId)) {
    return res.status(404).json({ error: "Wallet not found." });
  }
  const { name, bankName, cardholderName, cardColor, type, cents, lastFour } = req.walletInput;
  db.prepare(`
    UPDATE wallets SET name = ?, bank_name = ?, cardholder_name = ?, card_color = ?,
      type = ?, initial_balance = ?, last_four = ?
    WHERE id = ? AND user_id = ?
  `).run(name, bankName, cardholderName, cardColor, type, cents, lastFour, walletId, req.userId);
  return res.json({ wallet: getWallets(req.userId).find((wallet) => wallet.id === walletId) });
});

router.delete("/wallets/:id", (req, res) => {
  const walletId = Number(req.params.id);
  if (!Number.isInteger(walletId) || !validWallet(req.userId, walletId)) {
    return res.status(404).json({ error: "Wallet not found." });
  }
  const count = db.prepare("SELECT COUNT(*) AS count FROM transactions WHERE wallet_id = ? AND user_id = ?")
    .get(walletId, req.userId).count;
  if (count > 0) return res.status(409).json({ error: "This wallet has transaction history. Remove or move its transactions first." });
  db.prepare("DELETE FROM wallets WHERE id = ? AND user_id = ?").run(walletId, req.userId);
  return res.json({ ok: true });
});

router.get("/transactions", (req, res) => {
  const transactions = db.prepare(`
    SELECT t.id, t.wallet_id AS walletId, t.type, t.amount, t.description,
      t.transaction_date AS date, c.name AS category, w.name AS walletName
    FROM transactions t
    JOIN categories c ON c.id = t.category_id
    JOIN wallets w ON w.id = t.wallet_id
    WHERE t.user_id = ?
    ORDER BY t.transaction_date DESC, t.id DESC
  `).all(req.userId);
  return res.json({ transactions });
});

function validateTransaction(req, res, next) {
  const { type, amount, description, date, category, walletId } = req.body;
  const cents = toCents(amount);
  if (!["income", "expense"].includes(type)) return res.status(400).json({ error: "Choose income or expense." });
  if (!cents) return res.status(400).json({ error: "Enter an amount greater than zero." });
  if (typeof description !== "string" || description.trim().length < 2 || description.trim().length > 120) {
    return res.status(400).json({ error: "Description must be between 2 and 120 characters." });
  }
  if (!validDate(date)) return res.status(400).json({ error: "Choose a valid transaction date." });
  if (typeof category !== "string" || category.length > 40) return res.status(400).json({ error: "Choose a category." });
  const categoryRow = db.prepare("SELECT id FROM categories WHERE type = ? AND name = ?").get(type, category);
  if (!categoryRow) return res.status(400).json({ error: "Choose a category for this transaction type." });
  if (!validWallet(req.userId, walletId)) return res.status(400).json({ error: "Choose one of your wallets." });
  req.transactionInput = {
    type, cents, description: description.trim(), date, categoryId: categoryRow.id, walletId: Number(walletId)
  };
  return next();
}

router.post("/transactions", validateTransaction, (req, res) => {
  const item = req.transactionInput;
  const result = db.prepare(`
    INSERT INTO transactions (user_id, wallet_id, category_id, type, amount, description, transaction_date)
    VALUES (?, ?, ?, ?, ?, ?, ?)
  `).run(req.userId, item.walletId, item.categoryId, item.type, item.cents, item.description, item.date);
  createTransactionNotification(req.userId,
    item.type === "income" ? "Income recorded" : "Expense recorded",
    `${item.description} · ${item.type === "income" ? "+" : "−"}$${(item.cents / 100).toFixed(2)}`,
    item.type);
  return res.status(201).json({ transaction: getTransaction(Number(result.lastInsertRowid), req.userId) });
});

router.patch("/transactions/:id", validateTransaction, (req, res) => {
  const transactionId = Number(req.params.id);
  if (!Number.isInteger(transactionId) || !getTransaction(transactionId, req.userId)) {
    return res.status(404).json({ error: "Transaction not found." });
  }
  const item = req.transactionInput;
  db.prepare(`
    UPDATE transactions SET wallet_id = ?, category_id = ?, type = ?, amount = ?, description = ?, transaction_date = ?
    WHERE id = ? AND user_id = ?
  `).run(item.walletId, item.categoryId, item.type, item.cents, item.description, item.date, transactionId, req.userId);
  createTransactionNotification(req.userId, "Transaction updated", `${item.description} was updated.`, "transaction");
  return res.json({ transaction: getTransaction(transactionId, req.userId) });
});

router.delete("/transactions/:id", (req, res) => {
  const transactionId = Number(req.params.id);
  const deleted = getTransaction(transactionId, req.userId);
  const result = db.prepare("DELETE FROM transactions WHERE id = ? AND user_id = ?").run(transactionId, req.userId);
  if (!result.changes) return res.status(404).json({ error: "Transaction not found." });
  createTransactionNotification(req.userId, "Transaction deleted", `${deleted.description} was deleted.`, "transaction");
  return res.json({ ok: true });
});

router.get("/reports", (req, res) => {
  const month = typeof req.query.month === "string" && /^\d{4}-\d{2}$/.test(req.query.month)
    ? req.query.month : new Date().toISOString().slice(0, 7);
  const totals = db.prepare(`
    SELECT type, COALESCE(SUM(amount), 0) AS amount FROM transactions
    WHERE user_id = ? AND transaction_date >= ? AND transaction_date < date(?, '+1 month')
    GROUP BY type
  `).all(req.userId, `${month}-01`, `${month}-01`);
  const categoryBreakdown = db.prepare(`
    SELECT c.name AS category, SUM(t.amount) AS amount
    FROM transactions t JOIN categories c ON c.id = t.category_id
    WHERE t.user_id = ? AND t.type = 'expense'
      AND t.transaction_date >= ? AND t.transaction_date < date(?, '+1 month')
    GROUP BY c.id ORDER BY amount DESC
  `).all(req.userId, `${month}-01`, `${month}-01`);
  const months = db.prepare(`
    SELECT substr(transaction_date, 1, 7) AS month,
      COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS income,
      COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS expenses
    FROM transactions
    WHERE user_id = ? AND transaction_date >= date('now', 'start of month', '-5 months')
    GROUP BY substr(transaction_date, 1, 7) ORDER BY month
  `).all(req.userId);
  const week = db.prepare(`
    SELECT COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS income,
      COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS expenses
    FROM transactions WHERE user_id = ? AND transaction_date >= date('now', '-6 days')
  `).get(req.userId);
  const monthTotals = { income: 0, expenses: 0 };
  totals.forEach((row) => { monthTotals[row.type] = row.amount; });
  const settings = db.prepare("SELECT monthly_summaries FROM user_settings WHERE user_id = ?").get(req.userId);
  if ((!settings || settings.monthly_summaries) &&
      !db.prepare("SELECT id FROM notifications WHERE user_id = ? AND kind = 'monthly-summary' AND message = ?")
        .get(req.userId, `Monthly summary for ${month}`)) {
    createNotification(req.userId, "Monthly financial summary",
      `Monthly summary for ${month} is ready.`, "monthly-summary");
  }
  return res.json({ month, totals: monthTotals, categoryBreakdown, months, week });
});

module.exports = router;
