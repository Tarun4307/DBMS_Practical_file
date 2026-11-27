-- EXPERIMENT 8: TRANSACTIONS, SAVEPOINTS AND ISOLATION LEVELS
-- MySQL / InnoDB
-- Run in the Experiment 3 database.
-- Concurrency demonstrations require two separate sessions connected to the same database.

-- 1. Create and populate bank accounts table (run setup only once)
CREATE TABLE bank_accounts (
    account_id INT PRIMARY KEY,
    account_holder VARCHAR(60),
    balance DECIMAL(12,2) NOT NULL
);

INSERT INTO bank_accounts VALUES
(101,'Aarav Sharma',50000.00),
(102,'Diya Verma',30000.00),
(103,'Kabir Singh',20000.00);

SELECT * FROM bank_accounts ORDER BY account_id;

-- 2. Successful transaction using BEGIN and COMMIT
BEGIN;

UPDATE bank_accounts
SET balance = balance - 5000
WHERE account_id = 101;

UPDATE bank_accounts
SET balance = balance + 5000
WHERE account_id = 102;

COMMIT;

SELECT * FROM bank_accounts ORDER BY account_id;

-- 3. Rollback when a failure occurs
BEGIN;

UPDATE bank_accounts
SET balance = balance - 4000
WHERE account_id = 101;

-- Simulate a failure before crediting (duplicate primary key)
INSERT INTO bank_accounts
VALUES (101,'Duplicate Account',0);

-- Execute ROLLBACK after the failed statement
ROLLBACK;

SELECT * FROM bank_accounts
WHERE account_id = 101;

-- 4. Partial rollback using SAVEPOINT
BEGIN;

UPDATE bank_accounts
SET balance = balance - 1000
WHERE account_id = 101;

SAVEPOINT before_optional_change;

UPDATE bank_accounts
SET balance = balance + 1000
WHERE account_id = 103;

ROLLBACK TO SAVEPOINT before_optional_change;
COMMIT;

SELECT * FROM bank_accounts ORDER BY account_id;

-- 5. Transaction isolation levels
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT @@transaction_isolation;

-- 6. Dirty read using TWO SESSIONS
-- SESSION A:
SET SESSION TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
BEGIN;

SELECT balance
FROM bank_accounts
WHERE account_id = 101;

-- SESSION B (while Session A is still open):
BEGIN;

UPDATE bank_accounts
SET balance = 39000
WHERE account_id = 101;

-- Do not commit yet.
-- SESSION A: run the same SELECT again; it may see the uncommitted value.
SELECT balance
FROM bank_accounts
WHERE account_id = 101;

-- SESSION B: undo the uncommitted update.
ROLLBACK;

-- SESSION A:
COMMIT;

-- 7. Non-repeatable read using READ COMMITTED (TWO SESSIONS)
-- SESSION A:
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
BEGIN;

SELECT balance FROM bank_accounts
WHERE account_id = 101;

-- SESSION B:
BEGIN;

UPDATE bank_accounts
SET balance=42000
WHERE account_id=101;

COMMIT;

-- SESSION A: repeat the read; it sees the newly committed value.
SELECT balance FROM bank_accounts
WHERE account_id = 101;

COMMIT;

-- 8. Repeatable read (TWO SESSIONS)
-- SESSION A:
SET SESSION TRANSACTION ISOLATION LEVEL REPEATABLE READ;
BEGIN;

SELECT balance FROM bank_accounts
WHERE account_id = 101;

-- SESSION B:
BEGIN;

UPDATE bank_accounts
SET balance=40000
WHERE account_id=101;

COMMIT;

-- SESSION A: repeat the read; it retains its consistent snapshot.
SELECT balance FROM bank_accounts
WHERE account_id = 101;

COMMIT;

-- 9. Serializable isolation
SET SESSION TRANSACTION ISOLATION LEVEL SERIALIZABLE;
BEGIN;

SELECT * FROM bank_accounts
WHERE account_id = 101;

COMMIT;
