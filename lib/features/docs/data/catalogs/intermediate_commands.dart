import 'package:dblite/features/docs/models/sql_category.dart';
import 'package:dblite/features/docs/models/sql_reference_doc.dart';

const List<SqlReferenceDoc> intermediateCommands = [
  SqlReferenceDoc(
    id: 'where',
    name: 'WHERE',
    category: SqlCategory.intermediate,
    description: 'Filter search results based on specific conditions.',
    syntax:
        'SELECT columns FROM table\nWHERE condition1 AND/OR/NOT condition2;',
    examples: [
      SqlDocExample(
        title: 'Filter using numeric comparison operators',
        code:
            'SELECT * FROM products\nWHERE price > 50.00 AND stock_quantity <= 10;',
      ),
      SqlDocExample(
        title: 'Filter using pattern matching (LIKE and wildcards)',
        code:
            "SELECT * FROM employees\nWHERE email LIKE '%@company.com' AND last_name LIKE 'S%';",
      ),
      SqlDocExample(
        title: 'Filter using ranges (BETWEEN) and lists (IN)',
        code:
            "SELECT * FROM orders\nWHERE order_date BETWEEN '2026-01-01' AND '2026-06-30'\n  AND status IN ('shipped', 'delivered');",
      ),
    ],
    tip: 'In SQLite, the LIKE operator is case-insensitive for ASCII characters by default.',
    tags: ['filter', 'conditional', 'where', 'intermediate'],
  ),
  SqlReferenceDoc(
    id: 'order_by',
    name: 'ORDER BY',
    category: SqlCategory.intermediate,
    description:
        'Sort the results of a query in ascending (default) or descending order.',
    syntax:
        'SELECT columns FROM table\nORDER BY column1 [ASC|DESC], column2 [ASC|DESC];',
    examples: [
      SqlDocExample(
        title: 'Sort by a column in descending order',
        code: 'SELECT * FROM products\nORDER BY price DESC;',
      ),
      SqlDocExample(
        title: 'Sort by multiple columns in conflicting directions',
        code:
            'SELECT * FROM employees\nORDER BY department_id ASC, salary DESC;',
      ),
    ],
    tip: 'Add an index on ordered columns if you are querying large tables with ORDER BY and LIMIT.',
    tags: ['sort', 'order', 'intermediate'],
  ),
  SqlReferenceDoc(
    id: 'group_by',
    name: 'GROUP BY',
    category: SqlCategory.intermediate,
    description:
        'Group rows that share a common value in specified columns. Usually used with aggregate functions (e.g., SUM, COUNT).',
    syntax:
        'SELECT column, aggregate_function(column)\nFROM table\nGROUP BY column;',
    examples: [
      SqlDocExample(
        title: 'Group customers by country and count them',
        code:
            'SELECT country, COUNT(id) AS customer_count\nFROM users\nGROUP BY country;',
      ),
      SqlDocExample(
        title: 'Calculate total and average salaries by department',
        code:
            'SELECT department_id, SUM(salary) AS total_payroll, AVG(salary) AS average_salary\nFROM employees\nGROUP BY department_id;',
      ),
    ],
    tip: 'Every non-aggregated column in the SELECT list should be included in the GROUP BY clause.',
    tags: ['group', 'aggregate', 'intermediate'],
  ),
  SqlReferenceDoc(
    id: 'having',
    name: 'HAVING',
    category: SqlCategory.intermediate,
    description:
        'Filter groups returned by the GROUP BY clause based on aggregate function values. (Note: WHERE filters individual rows, HAVING filters grouped rows).',
    syntax:
        'SELECT column, aggregate_function(column)\nFROM table\nGROUP BY column\nHAVING aggregate_condition;',
    examples: [
      SqlDocExample(
        title: 'Filter groups with customer counts above a threshold',
        code:
            'SELECT country, COUNT(id) AS customer_count\nFROM users\nGROUP BY country\nHAVING COUNT(id) > 5;',
      ),
      SqlDocExample(
        title:
            'Filter departments with high average salary and at least 3 employees',
        code:
            'SELECT department_id, AVG(salary) AS avg_salary\nFROM employees\nGROUP BY department_id\nHAVING AVG(salary) >= 60000 AND COUNT(id) >= 3;',
      ),
    ],
    tip: 'WHERE cannot evaluate aggregate functions like COUNT or SUM; use HAVING for aggregate conditions.',
    tags: ['having', 'filter-groups', 'intermediate'],
  ),
  SqlReferenceDoc(
    id: 'join',
    name: 'JOINs (INNER, LEFT, CROSS)',
    category: SqlCategory.intermediate,
    description:
        'Query data from multiple tables by matching corresponding key values. INNER JOIN returns matches in both. LEFT JOIN returns all left rows plus right matches.',
    syntax:
        'SELECT columns FROM table1\n[INNER|LEFT|CROSS] JOIN table2 ON table1.key = table2.key;',
    examples: [
      SqlDocExample(
        title: 'INNER JOIN - retrieve orders with user info',
        code:
            'SELECT orders.order_id, users.username, orders.amount\nFROM orders\nINNER JOIN users ON orders.user_id = users.id;',
      ),
      SqlDocExample(
        title:
            'LEFT JOIN - retrieve all users and their order IDs (even if they have no orders)',
        code:
            'SELECT users.username, orders.order_id\nFROM users\nLEFT JOIN orders ON users.id = orders.user_id;',
      ),
      SqlDocExample(
        title: 'SELF JOIN - find pairs of users living in the same country',
        code:
            'SELECT A.username AS UserA, B.username AS UserB, A.country\nFROM users A\nINNER JOIN users B ON A.country = B.country\nWHERE A.id < B.id;',
      ),
    ],
    tip: 'SQLite natively supports INNER, LEFT, and CROSS JOIN. RIGHT JOIN and FULL OUTER JOIN are supported in SQLite 3.39+.',
    tags: ['join', 'relations', 'intermediate'],
  ),
  SqlReferenceDoc(
    id: 'alter_table',
    name: 'ALTER TABLE',
    category: SqlCategory.intermediate,
    description:
        'Modify structure of an existing table: add columns, drop columns, or rename tables/columns.',
    syntax:
        'ALTER TABLE table_name ADD COLUMN column_definition;\nALTER TABLE table_name DROP COLUMN column_name;\nALTER TABLE table_name RENAME TO new_table_name;',
    examples: [
      SqlDocExample(
        title: 'Add a new column to a table',
        code: 'ALTER TABLE users\nADD COLUMN phone_number TEXT;',
      ),
      SqlDocExample(
        title: 'Rename an existing table',
        code: 'ALTER TABLE users\nRENAME TO customers;',
      ),
      SqlDocExample(
        title: 'Rename a column inside a table',
        code:
            'ALTER TABLE customers\nRENAME COLUMN phone_number TO contact_phone;',
      ),
    ],
    tip: 'SQLite 3.35.0+ supports ALTER TABLE DROP COLUMN directly.',
    tags: ['alter', 'schema', 'ddl', 'intermediate'],
  ),
  SqlReferenceDoc(
    id: 'drop_table',
    name: 'DROP TABLE',
    category: SqlCategory.intermediate,
    description:
        'Permanently delete a table and all of its records from the database.',
    syntax: 'DROP TABLE [IF EXISTS] table_name;',
    examples: [
      SqlDocExample(
        title: 'Safely delete a table only if it exists',
        code: 'DROP TABLE IF EXISTS temp_logs;',
      ),
    ],
    tip: 'Use IF EXISTS to prevent runtime errors when scripting migrations.',
    tags: ['drop', 'delete-table', 'ddl', 'intermediate'],
  ),
  SqlReferenceDoc(
    id: 'truncate_table',
    name: 'TRUNCATE TABLE',
    category: SqlCategory.intermediate,
    description:
        'Delete all rows within a table quickly without removing the table structure itself. Note: SQLite achieves this via an optimized DELETE query.',
    syntax:
        'DELETE FROM table_name;\nVACUUM; -- Optional: Reclaim unused space',
    examples: [
      SqlDocExample(
        title: 'Simulate truncate and reset auto-increment sequences',
        code:
            "DELETE FROM logs;\nDELETE FROM sqlite_sequence WHERE name = 'logs';",
      ),
    ],
    tip: 'SQLite optimizes DELETE FROM table without a WHERE clause to truncate the b-tree directly.',
    tags: ['truncate', 'empty', 'intermediate'],
  ),
  SqlReferenceDoc(
    id: 'union',
    name: 'UNION & UNION ALL',
    category: SqlCategory.intermediate,
    description:
        'Combine results of two or more SELECT statements. UNION eliminates duplicates; UNION ALL keeps duplicates.',
    syntax:
        'SELECT column FROM table1\nUNION [ALL]\nSELECT column FROM table2;',
    examples: [
      SqlDocExample(
        title: 'Combine unique names from customers and suppliers',
        code:
            'SELECT name FROM customers\nUNION\nSELECT name FROM suppliers;',
      ),
      SqlDocExample(
        title: 'Combine all transaction logs retaining duplicates',
        code:
            'SELECT amount, txn_date FROM online_sales\nUNION ALL\nSELECT amount, txn_date FROM retail_sales;',
      ),
    ],
    tip: 'UNION ALL is significantly faster than UNION because it skips sorting and deduplication.',
    tags: ['union', 'set-operations', 'intermediate'],
  ),
  SqlReferenceDoc(
    id: 'intersect_except',
    name: 'INTERSECT & EXCEPT',
    category: SqlCategory.intermediate,
    description:
        'Set operations. INTERSECT returns rows common to both queries. EXCEPT returns rows from first query not present in second query.',
    syntax:
        'SELECT column FROM table1\nINTERSECT | EXCEPT\nSELECT column FROM table2;',
    examples: [
      SqlDocExample(
        title: 'Find users who are both customers AND employees',
        code:
            'SELECT email FROM customers\nINTERSECT\nSELECT email FROM employees;',
      ),
      SqlDocExample(
        title: 'Find products in inventory that have NEVER been ordered',
        code:
            'SELECT id FROM products\nEXCEPT\nSELECT DISTINCT product_id FROM order_items;',
      ),
    ],
    tip: 'Both queries in an INTERSECT or EXCEPT must have the same number of columns with matching types.',
    tags: ['intersect', 'except', 'intermediate'],
  ),
];
