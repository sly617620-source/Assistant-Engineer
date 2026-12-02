"""طبقة بيانات التطوير (SQLite). مخطط الإنتاج PostgreSQL في migrations/001_init.sql."""
import sqlite3, threading, json
from pathlib import Path

SCHEMA = """
CREATE TABLE IF NOT EXISTS users(id TEXT PRIMARY KEY, email TEXT UNIQUE, phone TEXT UNIQUE,
 username TEXT UNIQUE NOT NULL, password_hash TEXT NOT NULL, role TEXT NOT NULL DEFAULT 'user', plan TEXT NOT NULL DEFAULT 'free');
CREATE TABLE IF NOT EXISTS refresh_tokens(hash TEXT PRIMARY KEY, user_id TEXT NOT NULL, expires INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS blocks(id TEXT PRIMARY KEY, name_ar TEXT, name_en TEXT, category TEXT, tags TEXT, is_free INTEGER, meta TEXT);
CREATE TABLE IF NOT EXISTS projects(id TEXT PRIMARY KEY, owner_id TEXT, title TEXT, description TEXT, visibility TEXT DEFAULT 'private');
CREATE TABLE IF NOT EXISTS assets(id TEXT PRIMARY KEY, project_id TEXT, storage_key TEXT, content_type TEXT, bytes INTEGER);
CREATE TABLE IF NOT EXISTS ai_requests(id TEXT PRIMARY KEY, user_id TEXT, kind TEXT, status TEXT, month TEXT);
CREATE TABLE IF NOT EXISTS posts(id TEXT PRIMARY KEY, author_id TEXT, body TEXT, status TEXT);
CREATE TABLE IF NOT EXISTS reports(id TEXT PRIMARY KEY, reporter_id TEXT, target_type TEXT, target_id TEXT, reason TEXT,
 UNIQUE(reporter_id,target_type,target_id));
CREATE TABLE IF NOT EXISTS payment_events(id TEXT PRIMARY KEY, payload TEXT);
CREATE TABLE IF NOT EXISTS audit_logs(id INTEGER PRIMARY KEY, actor TEXT, action TEXT, target TEXT, at TEXT DEFAULT CURRENT_TIMESTAMP);
"""

class DB:
    def __init__(self, path: str):
        self.conn = sqlite3.connect(path, check_same_thread=False, isolation_level=None)
        self.conn.row_factory = sqlite3.Row
        self.lock = threading.Lock()
        self.conn.executescript(SCHEMA)
        self.seed()

    def q(self, sql: str, *args) -> list[dict]:
        with self.lock:
            return [dict(r) for r in self.conn.execute(sql, args).fetchall()]

    def seed(self):
        """بيانات تعريفية فقط (لا توجد ملفات DWG)."""
        f = Path(__file__).resolve().parents[3] / "blocks" / "metadata" / "sample_blocks.json"
        for b in json.loads(f.read_text(encoding="utf-8")):
            self.q("INSERT OR IGNORE INTO blocks VALUES(?,?,?,?,?,?,?)", b["id"], b["name_ar"], b["name_en"],
                   b["category"], ",".join(b["tags"]), int(b["is_free"]), json.dumps(b, ensure_ascii=False))
