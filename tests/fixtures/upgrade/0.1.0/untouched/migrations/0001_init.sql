CREATE TABLE health_reports (id INTEGER PRIMARY KEY, status TEXT NOT NULL);
CREATE TABLE users (id INTEGER PRIMARY KEY, email TEXT NOT NULL, name TEXT NOT NULL);
CREATE UNIQUE INDEX unique_users_email ON users (email);
