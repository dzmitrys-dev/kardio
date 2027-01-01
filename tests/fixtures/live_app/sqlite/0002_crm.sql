CREATE TABLE customers (id INTEGER PRIMARY KEY, name TEXT NOT NULL, email TEXT NOT NULL, active INTEGER NOT NULL, note TEXT);
CREATE UNIQUE INDEX unique_customers_name ON customers (name);
CREATE TABLE deals (id INTEGER PRIMARY KEY, customer_id INTEGER NOT NULL REFERENCES customers (id) ON DELETE CASCADE, title TEXT NOT NULL, stage TEXT NOT NULL DEFAULT 'new' CHECK (stage IN ('new', 'won', 'lost')), amount TEXT NOT NULL, closes_at TEXT);
CREATE TABLE deal_tags (deal_id INTEGER NOT NULL REFERENCES deals (id) ON DELETE CASCADE, tag TEXT NOT NULL, weight INTEGER NOT NULL, PRIMARY KEY (deal_id, tag));
