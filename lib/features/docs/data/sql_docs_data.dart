import 'package:dblite/features/docs/models/sql_category.dart';
import 'package:dblite/features/docs/models/sql_commands.dart';

class SqlDocsData {
  static const List<SqlCommands> commands = [
    // ==========================================
    // --- BASIC COMMANDS ---
    // ==========================================
    SqlCommands(
      id: 'select',
      name: 'SELECT',
      category: SqlCategory.basic,
      description:
          'Retrieve data from one or more tables. This is the most frequently used SQL command.',
      syntax: 'SELECT column1, column2, ...\nFROM table_name;',
      examples: [
        SqlExample(
          title: 'Select all columns from a table',
          code: 'SELECT * FROM users;',
        ),
        SqlExample(
          title: 'Select specific columns',
          code: 'SELECT first_name, email FROM users;',
        ),
        SqlExample(
          title: 'Select unique values using DISTINCT',
          code: 'SELECT DISTINCT country FROM users;',
        ),
      ],
    ),
    SqlCommands(
      id: 'insert',
      name: 'INSERT INTO',
      category: SqlCategory.basic,
      description: 'Insert new records into a table.',
      syntax:
          'INSERT INTO table_name (column1, column2, ...)\nVALUES (value1, value2, ...);',
      examples: [
        SqlExample(
          title: 'Insert values for specific columns',
          code:
              "INSERT INTO users (first_name, email, age)\nVALUES ('Alice', 'alice@example.com', 25);",
        ),
        SqlExample(
          title:
              'Insert values without specifying column names (must match table column order)',
          code:
              "INSERT INTO users\nVALUES (1, 'Bob', 'bob@example.com', 30, 'USA');",
        ),
        SqlExample(
          title: 'Insert multiple records in a single query',
          code:
              "INSERT INTO users (first_name, email)\nVALUES \n  ('Charlie', 'charlie@example.com'),\n  ('David', 'david@example.com');",
        ),
      ],
    ),
    SqlCommands(
      id: 'update',
      name: 'UPDATE',
      category: SqlCategory.basic,
      description:
          'Modify existing records in a table. ALWAYS specify a WHERE clause, or else all rows will be updated!',
      syntax:
          'UPDATE table_name\nSET column1 = value1, column2 = value2, ...\nWHERE condition;',
      examples: [
        SqlExample(
          title: 'Update a single record by ID',
          code:
              "UPDATE users\nSET email = 'newalice@example.com', age = 26\nWHERE id = 1;",
        ),
        SqlExample(
          title: 'Update multiple records matching a condition',
          code:
              "UPDATE users\nSET status = 'active'\nWHERE last_login >= '2026-01-01';",
        ),
      ],
    ),
    SqlCommands(
      id: 'delete',
      name: 'DELETE',
      category: SqlCategory.basic,
      description:
          'Delete records from a table. ALWAYS specify a WHERE clause, or else all rows will be deleted!',
      syntax: 'DELETE FROM table_name\nWHERE condition;',
      examples: [
        SqlExample(
          title: 'Delete a single record',
          code: 'DELETE FROM users\nWHERE id = 5;',
        ),
        SqlExample(
          title: 'Delete multiple records matching a condition',
          code: "DELETE FROM users\nWHERE status = 'inactive' AND age > 60;",
        ),
        SqlExample(
          title: 'Delete all records from a table',
          code: 'DELETE FROM temp_logs;',
        ),
      ],
    ),
    SqlCommands(
      id: 'create_table',
      name: 'CREATE TABLE',
      category: SqlCategory.basic,
      description:
          'Create a new table in the database with defined columns, data types, and integrity constraints.',
      syntax:
          'CREATE TABLE table_name (\n    column1 datatype constraint,\n    column2 datatype constraint,\n    ...\n);',
      examples: [
        SqlExample(
          title:
              'Create table with auto-increment, unique, default, and check constraints',
          code:
              'CREATE TABLE users (\n    id INTEGER PRIMARY KEY AUTOINCREMENT,\n    username TEXT NOT NULL UNIQUE,\n    email TEXT UNIQUE,\n    age INTEGER CHECK(age >= 18),\n    created_at DATETIME DEFAULT CURRENT_TIMESTAMP\n);',
        ),
        SqlExample(
          title:
              'Create table with a foreign key constraint linking to another table',
          code:
              'CREATE TABLE orders (\n    order_id INTEGER PRIMARY KEY AUTOINCREMENT,\n    user_id INTEGER,\n    order_date DATE DEFAULT (date(\'now\')),\n    amount REAL NOT NULL,\n    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE\n);',
        ),
      ],
    ),

    // ==========================================
    // --- INTERMEDIATE COMMANDS ---
    // ==========================================
    SqlCommands(
      id: 'where',
      name: 'WHERE',
      category: SqlCategory.intermediate,
      description: 'Filter search results based on specific conditions.',
      syntax:
          'SELECT columns FROM table\nWHERE condition1 AND/OR/NOT condition2;',
      examples: [
        SqlExample(
          title: 'Filter using numeric comparison operators',
          code:
              'SELECT * FROM products\nWHERE price > 50.00 AND stock_quantity <= 10;',
        ),
        SqlExample(
          title: 'Filter using pattern matching (LIKE and wildcards)',
          code:
              "SELECT * FROM employees\nWHERE email LIKE '%@company.com' AND last_name LIKE 'S%';",
        ),
        SqlExample(
          title: 'Filter using ranges (BETWEEN) and lists (IN)',
          code:
              'SELECT * FROM orders\nWHERE order_date BETWEEN \'2026-01-01\' AND \'2026-06-30\'\n  AND status IN (\'shipped\', \'delivered\');',
        ),
      ],
    ),
    SqlCommands(
      id: 'order_by',
      name: 'ORDER BY',
      category: SqlCategory.intermediate,
      description:
          'Sort the results of a query in ascending (default) or descending order.',
      syntax:
          'SELECT columns FROM table\nORDER BY column1 [ASC|DESC], column2 [ASC|DESC];',
      examples: [
        SqlExample(
          title: 'Sort by a column in descending order',
          code: 'SELECT * FROM products\nORDER BY price DESC;',
        ),
        SqlExample(
          title: 'Sort by multiple columns in conflicting directions',
          code:
              'SELECT * FROM employees\nORDER BY department_id ASC, salary DESC;',
        ),
      ],
    ),
    SqlCommands(
      id: 'group_by',
      name: 'GROUP BY',
      category: SqlCategory.intermediate,
      description:
          'Group rows that share a common value in specified columns. Usually used with aggregate functions (e.g., SUM, COUNT).',
      syntax:
          'SELECT column, aggregate_function(column)\nFROM table\nGROUP BY column;',
      examples: [
        SqlExample(
          title: 'Group customers by country and count them',
          code:
              'SELECT country, COUNT(id) AS customer_count\nFROM users\nGROUP BY country;',
        ),
        SqlExample(
          title: 'Calculate total and average salaries by department',
          code:
              'SELECT department_id, SUM(salary) AS total_payroll, AVG(salary) AS average_salary\nFROM employees\nGROUP BY department_id;',
        ),
      ],
    ),
    SqlCommands(
      id: 'having',
      name: 'HAVING',
      category: SqlCategory.intermediate,
      description:
          'Filter groups returned by the GROUP BY clause based on aggregate function values. (Note: WHERE filters individual rows, HAVING filters grouped rows).',
      syntax:
          'SELECT column, aggregate_function(column)\nFROM table\nGROUP BY column\nHAVING aggregate_condition;',
      examples: [
        SqlExample(
          title: 'Filter groups with customer counts above a threshold',
          code:
              'SELECT country, COUNT(id) AS customer_count\nFROM users\nGROUP BY country\nHAVING COUNT(id) > 5;',
        ),
        SqlExample(
          title:
              'Filter departments with high average salary and at least 3 employees',
          code:
              'SELECT department_id, AVG(salary) AS avg_salary\nFROM employees\nGROUP BY department_id\nHAVING AVG(salary) >= 60000 AND COUNT(id) >= 3;',
        ),
      ],
    ),
    SqlCommands(
      id: 'join',
      name: 'JOINs (INNER, LEFT, CROSS)',
      category: SqlCategory.intermediate,
      description:
          'Query data from multiple tables by matching corresponding key values. INNER JOIN returns matches in both. LEFT JOIN returns all left rows plus right matches.',
      syntax:
          'SELECT columns FROM table1\n[INNER|LEFT|CROSS] JOIN table2 ON table1.key = table2.key;',
      examples: [
        SqlExample(
          title: 'INNER JOIN - retrieve orders with user info',
          code:
              'SELECT orders.order_id, users.username, orders.amount\nFROM orders\nINNER JOIN users ON orders.user_id = users.id;',
        ),
        SqlExample(
          title:
              'LEFT JOIN - retrieve all users and their order IDs (even if they have no orders)',
          code:
              'SELECT users.username, orders.order_id\nFROM users\nLEFT JOIN orders ON users.id = orders.user_id;',
        ),
        SqlExample(
          title: 'SELF JOIN - find pairs of users living in the same country',
          code:
              'SELECT A.username AS UserA, B.username AS UserB, A.country\nFROM users A\nINNER JOIN users B ON A.country = B.country\nWHERE A.id < B.id;',
        ),
      ],
    ),
    SqlCommands(
      id: 'alter_table',
      name: 'ALTER TABLE',
      category: SqlCategory.intermediate,
      description:
          'Modify structure of an existing table: add columns, drop columns, or rename tables/columns.',
      syntax:
          'ALTER TABLE table_name ADD COLUMN column_definition;\nALTER TABLE table_name DROP COLUMN column_name;\nALTER TABLE table_name RENAME TO new_table_name;',
      examples: [
        SqlExample(
          title: 'Add a new column to a table',
          code: 'ALTER TABLE users\nADD COLUMN phone_number TEXT;',
        ),
        SqlExample(
          title: 'Rename an existing table',
          code: 'ALTER TABLE users\nRENAME TO customers;',
        ),
        SqlExample(
          title: 'Rename a column inside a table',
          code:
              'ALTER TABLE customers\nRENAME COLUMN phone_number TO contact_phone;',
        ),
      ],
    ),
    SqlCommands(
      id: 'drop_table',
      name: 'DROP TABLE',
      category: SqlCategory.intermediate,
      description:
          'Permanently delete a table and all of its records from the database.',
      syntax: 'DROP TABLE [IF EXISTS] table_name;',
      examples: [
        SqlExample(
          title: 'Safely delete a table only if it exists',
          code: 'DROP TABLE IF EXISTS temp_logs;',
        ),
      ],
    ),
    SqlCommands(
      id: 'truncate_table',
      name: 'TRUNCATE TABLE',
      category: SqlCategory.intermediate,
      description:
          'Delete all rows within a table quickly without removing the table structure itself. Note: SQLite does not have a native TRUNCATE statement, but achieves this via an optimized DELETE query.',
      syntax:
          'DELETE FROM table_name;\nVACUUM; -- Optional: Reclaim unused space',
      examples: [
        SqlExample(
          title: 'Simulate truncate and reset auto-increment sequences',
          code:
              "DELETE FROM logs;\nDELETE FROM sqlite_sequence WHERE name = 'logs';",
        ),
      ],
    ),
    SqlCommands(
      id: 'union',
      name: 'UNION & UNION ALL',
      category: SqlCategory.intermediate,
      description:
          'Combine results of two or more SELECT statements. UNION eliminates duplicates; UNION ALL keeps duplicates.',
      syntax:
          'SELECT column FROM table1\nUNION [ALL]\nSELECT column FROM table2;',
      examples: [
        SqlExample(
          title: 'Combine unique names from customers and suppliers',
          code:
              'SELECT name FROM customers\nUNION\nSELECT name FROM suppliers;',
        ),
        SqlExample(
          title: 'Combine all transaction logs retaining duplicates',
          code:
              'SELECT amount, txn_date FROM online_sales\nUNION ALL\nSELECT amount, txn_date FROM retail_sales;',
        ),
      ],
    ),
    SqlCommands(
      id: 'intersect_except',
      name: 'INTERSECT & EXCEPT',
      category: SqlCategory.intermediate,
      description:
          'Set operations. INTERSECT returns rows common to both queries. EXCEPT returns rows from first query not present in second query.',
      syntax:
          'SELECT column FROM table1\nINTERSECT | EXCEPT\nSELECT column FROM table2;',
      examples: [
        SqlExample(
          title: 'Find users who are both customers AND employees',
          code:
              'SELECT email FROM customers\nINTERSECT\nSELECT email FROM employees;',
        ),
        SqlExample(
          title: 'Find products in inventory that have NEVER been ordered',
          code:
              'SELECT id FROM products\nEXCEPT\nSELECT DISTINCT product_id FROM order_items;',
        ),
      ],
    ),

    // ==========================================
    // --- ADVANCED COMMANDS ---
    // ==========================================
    SqlCommands(
      id: 'create_index',
      name: 'CREATE INDEX',
      category: SqlCategory.advanced,
      description:
          'Create search indexes on table columns to speed up query execution. Unique indexes also guarantee column values are distinct.',
      syntax: 'CREATE [UNIQUE] INDEX index_name ON table_name (columns);',
      examples: [
        SqlExample(
          title: 'Create index to speed up email lookups',
          code: 'CREATE INDEX idx_user_email\nON users (email);',
        ),
        SqlExample(
          title: 'Create composite unique index across multiple fields',
          code:
              'CREATE UNIQUE INDEX idx_first_last_dob\nON users (first_name, last_name, date_of_birth);',
        ),
        SqlExample(
          title: 'Delete an index when no longer required',
          code: 'DROP INDEX idx_user_email;',
        ),
      ],
    ),
    SqlCommands(
      id: 'create_view',
      name: 'CREATE VIEW',
      category: SqlCategory.advanced,
      description:
          'Create a virtual table defined by a saved SQL query. You query views exactly like normal tables.',
      syntax:
          'CREATE VIEW view_name AS\nSELECT columns FROM table WHERE condition;',
      examples: [
        SqlExample(
          title: 'Create a view representing VIP clients',
          code:
              "CREATE VIEW active_vip_users AS\nSELECT id, username, email\nFROM users\nWHERE status = 'active' AND total_spent > 1000;",
        ),
        SqlExample(
          title: 'Query the created view',
          code:
              "SELECT * FROM active_vip_users\nWHERE email LIKE '%@gmail.com';",
        ),
        SqlExample(
          title: 'Delete a view',
          code: 'DROP VIEW IF EXISTS active_vip_users;',
        ),
      ],
    ),
    SqlCommands(
      id: 'trigger',
      name: 'TRIGGERs',
      category: SqlCategory.advanced,
      description:
          'Define an automatic sequence of SQL queries that execute before or after changes (INSERT, UPDATE, DELETE) occur on a table.',
      syntax:
          'CREATE TRIGGER trigger_name\n[BEFORE|AFTER] [INSERT|UPDATE|DELETE] ON table_name\nFOR EACH ROW\nBEGIN\n    -- SQL operations;\nEND;',
      examples: [
        SqlExample(
          title: 'Write audit log when user changes their email address',
          code:
              "CREATE TRIGGER audit_user_email_change\nAFTER UPDATE OF email ON users\nFOR EACH ROW\nBEGIN\n    INSERT INTO audit_logs (user_id, old_value, new_value, action)\n    VALUES (OLD.id, OLD.email, NEW.email, 'UPDATE_EMAIL');\nEND;",
        ),
        SqlExample(
          title:
              'Prevent ordering items if stock quantity is depleted (using RAISE)',
          code:
              "CREATE TRIGGER validate_stock_before_order\nBEFORE INSERT ON order_items\nFOR EACH ROW\nBEGIN\n    SELECT RAISE(ABORT, 'Insufficient inventory stock')\n    WHERE (SELECT stock FROM products WHERE id = NEW.product_id) < NEW.quantity;\nEND;",
        ),
      ],
    ),
    SqlCommands(
      id: 'cte',
      name: 'CTEs (WITH clause)',
      category: SqlCategory.advanced,
      description:
          'Common Table Expressions define temporary result sets available only within the execution scope of a single parent query. Helpful for readability and recursion.',
      syntax:
          'WITH cte_name AS (\n    SELECT columns FROM table\n)\nSELECT columns FROM cte_name;',
      examples: [
        SqlExample(
          title: 'Clean up subqueries with a CTE',
          code:
              'WITH total_sales_cte AS (\n    SELECT user_id, SUM(amount) AS overall_spent\n    FROM orders\n    GROUP BY user_id\n)\nSELECT users.username, total_sales_cte.overall_spent\nFROM users\nINNER JOIN total_sales_cte ON users.id = total_sales_cte.user_id\nWHERE total_sales_cte.overall_spent > 500;',
        ),
        SqlExample(
          title: 'Recursive CTE to build numbers sequence 1-5',
          code:
              'WITH RECURSIVE seq(n) AS (\n    VALUES(1)\n    UNION ALL\n    SELECT n+1 FROM seq WHERE n<5\n)\nSELECT n FROM seq;',
        ),
      ],
    ),
    SqlCommands(
      id: 'window_functions',
      name: 'Window Functions',
      category: SqlCategory.advanced,
      description:
          'Perform analytical calculations across rows related to the current row without compressing them into aggregated single summary outputs.',
      syntax:
          'SELECT column, function() OVER (PARTITION BY group_col ORDER BY sort_col) FROM table;',
      examples: [
        SqlExample(
          title:
              'Calculate ranking of employees by salary inside each department',
          code:
              'SELECT department_id, employee_name, salary,\n       RANK() OVER (PARTITION BY department_id ORDER BY salary DESC) as salary_rank\nFROM employees;',
        ),
        SqlExample(
          title: 'Calculate running total sum of orders over time',
          code:
              'SELECT order_date, amount,\n       SUM(amount) OVER (ORDER BY order_date) AS running_total\nFROM orders;',
        ),
        SqlExample(
          title: 'Fetch adjacent row values using LEAD / LAG',
          code:
              'SELECT employee_name, salary,\n       LAG(salary, 1, 0) OVER (ORDER BY salary ASC) AS next_lower_salary\nFROM employees;',
        ),
      ],
    ),
    SqlCommands(
      id: 'transactions',
      name: 'Transactions (ACID)',
      category: SqlCategory.advanced,
      description:
          'Execute multiple statements as a single atomic transaction. Use COMMIT to save changes permanently. Use ROLLBACK to discard all operations if any fail.',
      syntax: 'BEGIN TRANSACTION;\n-- statements;\nCOMMIT; -- or ROLLBACK;',
      examples: [
        SqlExample(
          title: 'Safely transfer funds with COMMIT',
          code:
              'BEGIN TRANSACTION;\nUPDATE checking_accounts SET balance = balance - 100 WHERE id = 12;\nUPDATE savings_accounts SET balance = balance + 100 WHERE id = 45;\nCOMMIT;',
        ),
        SqlExample(
          title: 'Rollback changes in case of failure',
          code:
              'BEGIN TRANSACTION;\nINSERT INTO customers (id, name) VALUES (99, \'Test User\');\n-- ID conflict or constraint fail:\nROLLBACK;',
        ),
      ],
    ),
    SqlCommands(
      id: 'explain',
      name: 'EXPLAIN QUERY PLAN',
      category: SqlCategory.advanced,
      description:
          'Analyze how the SQL planner intends to execute a query (identifying table scans, index scans, or sorting steps). Used heavily for performance tuning.',
      syntax: 'EXPLAIN QUERY PLAN SELECT ... ;',
      examples: [
        SqlExample(
          title: 'Analyze search path for query',
          code:
              'EXPLAIN QUERY PLAN \nSELECT * FROM users \nWHERE email = \'alice@gmail.com\';',
        ),
      ],
    ),
    SqlCommands(
      id: 'pragma',
      name: 'PRAGMA (SQLite Admin)',
      category: SqlCategory.advanced,
      description:
          'Modify settings and configure SQLite database engine operations internally or extract low-level catalog schemas.',
      syntax: 'PRAGMA pragma_name = value;\nPRAGMA pragma_name(arguments);',
      examples: [
        SqlExample(
          title:
              'Enforce Foreign Key constraints validation (Disabled by default in SQLite!)',
          code: 'PRAGMA foreign_keys = ON;',
        ),
        SqlExample(
          title: 'Extract meta structure schema of a specific table',
          code: "PRAGMA table_info('users');",
        ),
        SqlExample(
          title: 'Check database integrity for corruption',
          code: 'PRAGMA integrity_check;',
        ),
      ],
    ),

    // ==========================================
    // --- FUNCTIONS ---
    // ==========================================
    SqlCommands(
      id: 'fn_aggregate',
      name: 'Aggregate Functions',
      category: SqlCategory.functions,
      description:
          'Perform mathematical operations on multiple rows to compute single values. Includes COUNT (size), SUM (total), AVG (mean), MIN (lowest), and MAX (highest).',
      syntax:
          'COUNT(column), SUM(column), AVG(column), MIN(column), MAX(column)',
      examples: [
        SqlExample(
          title: 'Count total rows and calculate salary statistics',
          code:
              'SELECT COUNT(*) as employee_count,\n       SUM(salary) as total_payroll,\n       AVG(salary) as average_salary,\n       MIN(salary) as lowest_salary,\n       MAX(salary) as highest_salary\nFROM employees;',
        ),
        SqlExample(
          title: 'Perform aggregates only on unique values using DISTINCT',
          code: 'SELECT COUNT(DISTINCT country) FROM users;',
        ),
      ],
    ),
    SqlCommands(
      id: 'fn_group_concat',
      name: 'GROUP_CONCAT()',
      category: SqlCategory.functions,
      description:
          'Concatenate non-null values from multiple rows into a single string separator-delimited string.',
      syntax: 'GROUP_CONCAT(column, separator)',
      examples: [
        SqlExample(
          title:
              'Concatenate all product names in each category comma-separated',
          code:
              "SELECT category, GROUP_CONCAT(name, ', ') AS products\nFROM inventory\nGROUP BY category;",
        ),
      ],
    ),
    SqlCommands(
      id: 'fn_string_case',
      name: 'UPPER() & LOWER()',
      category: SqlCategory.functions,
      description:
          'Transform string character casings into uppercase or lowercase.',
      syntax: 'UPPER(string_column) | LOWER(string_column)',
      examples: [
        SqlExample(
          title: 'Enforce case matching in comparisons',
          code: "SELECT * FROM users\nWHERE LOWER(username) = 'john_doe';",
        ),
        SqlExample(
          title: 'Format names to standard uppercase output',
          code: 'SELECT UPPER(first_name), LOWER(email) FROM users;',
        ),
      ],
    ),
    SqlCommands(
      id: 'fn_string_substr',
      name: 'LENGTH() & SUBSTR()',
      category: SqlCategory.functions,
      description:
          'LENGTH returns the number of characters in a string. SUBSTR extracts a segment of a string starting at index N with length L.',
      syntax: 'LENGTH(string) | SUBSTR(string, start_position, length)',
      examples: [
        SqlExample(
          title: 'Find users with usernames shorter than 5 characters',
          code: 'SELECT username FROM users\nWHERE LENGTH(username) < 5;',
        ),
        SqlExample(
          title: 'Extract area codes (first 3 characters) from phone numbers',
          code: 'SELECT SUBSTR(phone_number, 1, 3) as area_code FROM profiles;',
        ),
      ],
    ),
    SqlCommands(
      id: 'fn_string_replace',
      name: 'REPLACE() & INSTR()',
      category: SqlCategory.functions,
      description:
          'REPLACE substitutes sub-strings within a target text. INSTR returns the character position index (1-based) where a substring matches (or 0 if not found).',
      syntax: 'REPLACE(string, search, substitute) | INSTR(string, substring)',
      examples: [
        SqlExample(
          title: 'Update domain name extensions in emails',
          code:
              "SELECT REPLACE(email, '@oldcompany.com', '@newcompany.com')\nFROM employees;",
        ),
        SqlExample(
          title: 'Locate character positions',
          code: "SELECT INSTR('admin@company.com', '@') AS at_sign_position;",
        ),
      ],
    ),
    SqlCommands(
      id: 'fn_string_trim',
      name: 'TRIM(), LTRIM() & RTRIM()',
      category: SqlCategory.functions,
      description:
          'Remove leading and/or trailing whitespace spacing. Can optionally specify specific characters to strip.',
      syntax: "TRIM(string) | TRIM(string, characters_to_remove)",
      examples: [
        SqlExample(
          title: 'Clean user search terms input of bounding spaces',
          code: "SELECT * FROM products\nWHERE name = TRIM('  iPhone Pro  ');",
        ),
        SqlExample(
          title: 'Trim customized characters (like trailing punctuation)',
          code: "SELECT TRIM('...Title Text...', '.');",
        ),
      ],
    ),
    SqlCommands(
      id: 'fn_coalesce',
      name: 'COALESCE() & IFNULL()',
      category: SqlCategory.functions,
      description:
          'Evaluate list of arguments from left to right and return the first non-null value.',
      syntax: 'COALESCE(val1, val2, ...) | IFNULL(val1, fallback)',
      examples: [
        SqlExample(
          title: 'Fallback chain for contact information',
          code:
              "SELECT username, COALESCE(phone, mobile, email, 'No Contact Details') AS primary_contact\nFROM profiles;",
        ),
        SqlExample(
          title:
              'Provide a quick default value for nullable fields using IFNULL',
          code: 'SELECT item_name, IFNULL(discount_rate, 0.0) FROM inventory;',
        ),
      ],
    ),
    SqlCommands(
      id: 'fn_case',
      name: 'CASE WHEN (Control Flow)',
      category: SqlCategory.functions,
      description:
          'Evaluate conditional logic blocks in select outputs (equivalent to IF-THEN-ELSE in code).',
      syntax:
          'CASE \n    WHEN condition1 THEN output1\n    WHEN condition2 THEN output2\n    ELSE fallback_output\nEND',
      examples: [
        SqlExample(
          title: 'Categorize records based on values',
          code:
              'SELECT product_name, price,\n       CASE \n           WHEN price >= 100 THEN \'Premium\'\n           WHEN price >= 20 THEN \'Standard\'\n           ELSE \'Budget\'\n       END AS pricing_category\nFROM products;',
        ),
        SqlExample(
          title: 'Pivot logic: Sum total transactions conditionally',
          code:
              'SELECT user_id,\n       SUM(CASE WHEN type = \'DEPOSIT\' THEN amount ELSE 0 END) AS total_deposited,\n       SUM(CASE WHEN type = \'WITHDRAW\' THEN amount ELSE 0 END) AS total_withdrawn\nFROM transactions\nGROUP BY user_id;',
        ),
      ],
    ),
    SqlCommands(
      id: 'fn_math',
      name: 'ABS() & ROUND()',
      category: SqlCategory.functions,
      description:
          'ABS returns the absolute positive magnitude of numeric values. ROUND rounds numbers to N decimal points.',
      syntax: 'ABS(number) | ROUND(number, decimals)',
      examples: [
        SqlExample(
          title: 'Calculate distance using absolute values',
          code: 'SELECT ABS(account_balance) as outstanding_debt FROM ledger;',
        ),
        SqlExample(
          title: 'Round floats to 2 decimal places (common for currency)',
          code: 'SELECT ROUND(AVG(price), 2) AS average_price FROM inventory;',
        ),
      ],
    ),
    SqlCommands(
      id: 'fn_datetime',
      name: 'DATE(), TIME() & DATETIME()',
      category: SqlCategory.functions,
      description:
          'Retrieve current timestamps or parse/manipulate dates with modifier string flags.',
      syntax:
          "DATE(timestring, modifier, modifier, ...) | DATETIME(timestring, modifiers)",
      examples: [
        SqlExample(
          title: 'Retrieve current date and time',
          code:
              "SELECT DATE('now') AS today, TIME('now') AS current_time, DATETIME('now') AS timestamp;",
        ),
        SqlExample(
          title:
              'Compute dates relative to past or future moments using modifiers',
          code:
              "SELECT DATE('now', '+3 months') AS renewal_date,\n       DATE('now', 'start of year', '+10 days') AS check_date;",
        ),
      ],
    ),
    SqlCommands(
      id: 'fn_strftime',
      name: 'STRFTIME()',
      category: SqlCategory.functions,
      description:
          'Format dates and times using standard formatting substitution operators (e.g. %Y=year, %m=month, %d=day, %H=hour).',
      syntax: "STRFTIME(format, timestring, modifier, ...)",
      examples: [
        SqlExample(
          title: 'Extract month and year segments',
          code: "SELECT STRFTIME('%m-%Y', 'now') AS current_month_year;",
        ),
        SqlExample(
          title: 'Calculate employee age dynamically based on date of birth',
          code:
              "SELECT name,\n       (STRFTIME('%Y', 'now') - STRFTIME('%Y', dob)) AS age_years\nFROM employees;",
        ),
      ],
    ),
  ];
}
