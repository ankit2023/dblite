import 'package:dblite/features/docs/models/sql_category.dart';
import 'package:dblite/features/docs/models/sql_reference_doc.dart';

const List<SqlReferenceDoc> advancedCommands = [
  SqlReferenceDoc(
    id: 'create_index',
    name: 'CREATE INDEX',
    category: SqlCategory.advanced,
    description:
        'Create search indexes on table columns to speed up query execution. Unique indexes also guarantee column values are distinct.',
    syntax: 'CREATE [UNIQUE] INDEX index_name ON table_name (columns);',
    examples: [
      SqlDocExample(
        title: 'Create index to speed up email lookups',
        code: 'CREATE INDEX idx_user_email\nON users (email);',
      ),
      SqlDocExample(
        title: 'Create composite unique index across multiple fields',
        code:
            'CREATE UNIQUE INDEX idx_first_last_dob\nON users (first_name, last_name, date_of_birth);',
      ),
      SqlDocExample(
        title: 'Delete an index when no longer required',
        code: 'DROP INDEX idx_user_email;',
      ),
    ],
    tip: 'Indexes speed up SELECT queries with WHERE and ORDER BY, but add a slight overhead to INSERT and UPDATE operations.',
    tags: ['index', 'optimization', 'advanced'],
  ),
  SqlReferenceDoc(
    id: 'create_view',
    name: 'CREATE VIEW',
    category: SqlCategory.advanced,
    description:
        'Create a virtual table defined by a saved SQL query. You query views exactly like normal tables.',
    syntax:
        'CREATE VIEW view_name AS\nSELECT columns FROM table WHERE condition;',
    examples: [
      SqlDocExample(
        title: 'Create a view representing VIP clients',
        code:
            "CREATE VIEW active_vip_users AS\nSELECT id, username, email\nFROM users\nWHERE status = 'active' AND total_spent > 1000;",
      ),
      SqlDocExample(
        title: 'Query the created view',
        code:
            "SELECT * FROM active_vip_users\nWHERE email LIKE '%@gmail.com';",
      ),
      SqlDocExample(
        title: 'Delete a view',
        code: 'DROP VIEW IF EXISTS active_vip_users;',
      ),
    ],
    tip: 'Views do not store data physically; they run the underlying query each time they are referenced.',
    tags: ['view', 'virtual-table', 'advanced'],
  ),
  SqlReferenceDoc(
    id: 'trigger',
    name: 'TRIGGERs',
    category: SqlCategory.advanced,
    description:
        'Define an automatic sequence of SQL queries that execute before or after changes (INSERT, UPDATE, DELETE) occur on a table.',
    syntax:
        'CREATE TRIGGER trigger_name\n[BEFORE|AFTER] [INSERT|UPDATE|DELETE] ON table_name\nFOR EACH ROW\nBEGIN\n    -- SQL operations;\nEND;',
    examples: [
      SqlDocExample(
        title: 'Write audit log when user changes their email address',
        code:
            "CREATE TRIGGER audit_user_email_change\nAFTER UPDATE OF email ON users\nFOR EACH ROW\nBEGIN\n    INSERT INTO audit_logs (user_id, old_value, new_value, action)\n    VALUES (OLD.id, OLD.email, NEW.email, 'UPDATE_EMAIL');\nEND;",
      ),
      SqlDocExample(
        title:
            'Prevent ordering items if stock quantity is depleted (using RAISE)',
        code:
            "CREATE TRIGGER validate_stock_before_order\nBEFORE INSERT ON order_items\nFOR EACH ROW\nBEGIN\n    SELECT RAISE(ABORT, 'Insufficient inventory stock')\n    WHERE (SELECT stock FROM products WHERE id = NEW.product_id) < NEW.quantity;\nEND;",
      ),
    ],
    tip: 'Use OLD.column to refer to values before update/delete, and NEW.column to refer to new values during insert/update.',
    tags: ['trigger', 'automation', 'advanced'],
  ),
  SqlReferenceDoc(
    id: 'cte',
    name: 'CTEs (WITH clause)',
    category: SqlCategory.advanced,
    description:
        'Common Table Expressions define temporary result sets available only within the execution scope of a single parent query. Helpful for readability and recursion.',
    syntax:
        'WITH cte_name AS (\n    SELECT columns FROM table\n)\nSELECT columns FROM cte_name;',
    examples: [
      SqlDocExample(
        title: 'Clean up subqueries with a CTE',
        code:
            'WITH total_sales_cte AS (\n    SELECT user_id, SUM(amount) AS overall_spent\n    FROM orders\n    GROUP BY user_id\n)\nSELECT users.username, total_sales_cte.overall_spent\nFROM users\nINNER JOIN total_sales_cte ON users.id = total_sales_cte.user_id\nWHERE total_sales_cte.overall_spent > 500;',
      ),
      SqlDocExample(
        title: 'Recursive CTE to build numbers sequence 1-5',
        code:
            'WITH RECURSIVE seq(n) AS (\n    VALUES(1)\n    UNION ALL\n    SELECT n+1 FROM seq WHERE n<5\n)\nSELECT n FROM seq;',
      ),
    ],
    tip: 'Recursive CTEs are ideal for hierarchical data such as organizational charts or threaded comments.',
    tags: ['cte', 'with', 'recursive', 'advanced'],
  ),
  SqlReferenceDoc(
    id: 'window_functions',
    name: 'Window Functions',
    category: SqlCategory.advanced,
    description:
        'Perform analytical calculations across rows related to the current row without compressing them into aggregated single summary outputs.',
    syntax:
        'SELECT column, function() OVER (PARTITION BY group_col ORDER BY sort_col) FROM table;',
    examples: [
      SqlDocExample(
        title:
            'Calculate ranking of employees by salary inside each department',
        code:
            'SELECT department_id, employee_name, salary,\n       RANK() OVER (PARTITION BY department_id ORDER BY salary DESC) as salary_rank\nFROM employees;',
      ),
      SqlDocExample(
        title: 'Calculate running total sum of orders over time',
        code:
            'SELECT order_date, amount,\n       SUM(amount) OVER (ORDER BY order_date) AS running_total\nFROM orders;',
      ),
      SqlDocExample(
        title: 'Fetch adjacent row values using LEAD / LAG',
        code:
            'SELECT employee_name, salary,\n       LAG(salary, 1, 0) OVER (ORDER BY salary ASC) AS next_lower_salary\nFROM employees;',
      ),
    ],
    tip: 'Window functions like ROW_NUMBER(), RANK(), DENSE_RANK(), and NTILE() require SQLite 3.25+.',
    tags: ['window', 'analytics', 'rank', 'advanced'],
  ),
  SqlReferenceDoc(
    id: 'transactions',
    name: 'Transactions (ACID)',
    category: SqlCategory.advanced,
    description:
        'Execute multiple statements as a single atomic transaction. Use COMMIT to save changes permanently. Use ROLLBACK to discard all operations if any fail.',
    syntax: 'BEGIN TRANSACTION;\n-- statements;\nCOMMIT; -- or ROLLBACK;',
    examples: [
      SqlDocExample(
        title: 'Safely transfer funds with COMMIT',
        code:
            'BEGIN TRANSACTION;\nUPDATE checking_accounts SET balance = balance - 100 WHERE id = 12;\nUPDATE savings_accounts SET balance = balance + 100 WHERE id = 45;\nCOMMIT;',
      ),
      SqlDocExample(
        title: 'Rollback changes in case of failure',
        code:
            'BEGIN TRANSACTION;\nINSERT INTO customers (id, name) VALUES (99, \'Test User\');\n-- ID conflict or constraint fail:\nROLLBACK;',
      ),
    ],
    tip: 'In SQLite, write transactions lock the database. Keep transactions short and focused for best concurrency.',
    tags: ['transactions', 'acid', 'commit', 'rollback', 'advanced'],
  ),
  SqlReferenceDoc(
    id: 'explain',
    name: 'EXPLAIN QUERY PLAN',
    category: SqlCategory.advanced,
    description:
        'Analyze how the SQL planner intends to execute a query (identifying table scans, index scans, or sorting steps). Used heavily for performance tuning.',
    syntax: 'EXPLAIN QUERY PLAN SELECT ... ;',
    examples: [
      SqlDocExample(
        title: 'Analyze search path for query',
        code:
            'EXPLAIN QUERY PLAN \nSELECT * FROM users \nWHERE email = \'alice@gmail.com\';',
      ),
    ],
    tip: 'If EXPLAIN QUERY PLAN shows "SCAN TABLE", consider adding an index to convert it to "SEARCH TABLE USING INDEX".',
    tags: ['explain', 'query-plan', 'performance', 'advanced'],
  ),
  SqlReferenceDoc(
    id: 'pragma',
    name: 'PRAGMA (SQLite Admin)',
    category: SqlCategory.advanced,
    description:
        'Modify settings and configure SQLite database engine operations internally or extract low-level catalog schemas.',
    syntax: 'PRAGMA pragma_name = value;\nPRAGMA pragma_name(arguments);',
    examples: [
      SqlDocExample(
        title:
            'Enforce Foreign Key constraints validation (Disabled by default in SQLite!)',
        code: 'PRAGMA foreign_keys = ON;',
      ),
      SqlDocExample(
        title: 'Extract meta structure schema of a specific table',
        code: "PRAGMA table_info('users');",
      ),
      SqlDocExample(
        title: 'Check database integrity for corruption',
        code: 'PRAGMA integrity_check;',
      ),
    ],
    tip: 'Set PRAGMA journal_mode = WAL for significantly improved concurrent read and write performance.',
    tags: ['pragma', 'admin', 'wal', 'advanced'],
  ),
];
