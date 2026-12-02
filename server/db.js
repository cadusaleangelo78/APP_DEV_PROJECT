const Database = require("better-sqlite3");
const fs = require("node:fs");
const path = require("node:path");

const dataDirectory = process.env.TRACKFLOW_DATA_DIR || path.join(__dirname, "data");
fs.mkdirSync(dataDirectory, { recursive: true });

const db = new Database(path.join(dataDirectory, "trackflow.db"));
db.pragma("journal_mode = WAL");
db.pragma("foreign_keys = ON");

db.exec(`
  CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY,
    full_name TEXT NOT NULL,
    username TEXT NOT NULL COLLATE NOCASE UNIQUE,
    email TEXT NOT NULL COLLATE NOCASE UNIQUE,
    password_hash TEXT NOT NULL,
    date_of_birth TEXT NOT NULL,
    phone TEXT NOT NULL,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS sessions (
    token_hash TEXT PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    expires_at INTEGER NOT NULL
  );
  CREATE TABLE IF NOT EXISTS password_resets (
    user_id INTEGER PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    code_salt TEXT NOT NULL,
    code_hash TEXT NOT NULL,
    expires_at INTEGER NOT NULL,
    attempts INTEGER NOT NULL DEFAULT 0,
    verified INTEGER NOT NULL DEFAULT 0
  );
  CREATE TABLE IF NOT EXISTS categories (
    id INTEGER PRIMARY KEY,
    type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
    name TEXT NOT NULL,
    UNIQUE(type, name)
  );
  CREATE TABLE IF NOT EXISTS wallets (
    id INTEGER PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    type TEXT NOT NULL CHECK (type IN ('cash', 'debit', 'credit', 'savings')),
    initial_balance INTEGER NOT NULL DEFAULT 0,
    last_four TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS transactions (
    id INTEGER PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    wallet_id INTEGER NOT NULL REFERENCES wallets(id) ON DELETE RESTRICT,
    category_id INTEGER NOT NULL REFERENCES categories(id),
    type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
    amount INTEGER NOT NULL CHECK (amount > 0),
    description TEXT NOT NULL,
    transaction_date TEXT NOT NULL,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS user_settings (
    user_id INTEGER PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    transaction_notifications INTEGER NOT NULL DEFAULT 1,
    income_notifications INTEGER NOT NULL DEFAULT 1,
    expense_notifications INTEGER NOT NULL DEFAULT 1,
    budget_reminders INTEGER NOT NULL DEFAULT 1,
    monthly_summaries INTEGER NOT NULL DEFAULT 1,
    security_notifications INTEGER NOT NULL DEFAULT 1,
    theme TEXT NOT NULL DEFAULT 'system'
  );
  CREATE TABLE IF NOT EXISTS notifications (
    id INTEGER PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    kind TEXT NOT NULL,
    is_read INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS feedback (
    id INTEGER PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    message TEXT NOT NULL,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );
  CREATE INDEX IF NOT EXISTS sessions_expiry ON sessions(expires_at);
  CREATE INDEX IF NOT EXISTS wallets_owner ON wallets(user_id);
  CREATE INDEX IF NOT EXISTS transactions_owner_date ON transactions(user_id, transaction_date DESC);
  CREATE INDEX IF NOT EXISTS notifications_owner_date ON notifications(user_id, created_at DESC);
`);

const walletColumns = new Set(db.prepare("PRAGMA table_info(wallets)").all().map((column) => column.name));
for (const [name, definition] of [
  ["bank_name", "TEXT"],
  ["cardholder_name", "TEXT"],
  ["card_color", "TEXT NOT NULL DEFAULT '#347F71'"]
]) {
  if (!walletColumns.has(name)) db.exec(`ALTER TABLE wallets ADD COLUMN ${name} ${definition}`);
}
const userColumns = new Set(db.prepare("PRAGMA table_info(users)").all().map((column) => column.name));
if (!userColumns.has("profile_picture")) db.exec("ALTER TABLE users ADD COLUMN profile_picture TEXT");

const categories = [
  ["income", "Salary"], ["income", "Allowance"], ["income", "Business"], ["income", "Other Income"],
  ["expense", "Food"], ["expense", "Transportation"], ["expense", "Shopping"], ["expense", "Bills"],
  ["expense", "Education"], ["expense", "Entertainment"], ["expense", "Other Expenses"]
];
const insertCategory = db.prepare("INSERT OR IGNORE INTO categories (type, name) VALUES (?, ?)");
const seedCategories = db.transaction(() => categories.forEach((category) => insertCategory.run(...category)));
seedCategories();

module.exports = db;
