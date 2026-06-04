class SqlDocModel {
  final String id;
  final String title;
  final String category;
  final String syntax;
  final String description;
  final String explanation;
  final List<SqlDocExample> examples;
  final List<String> tips;
  final List<String> warnings;
  final List<String> relatedCommands;

  const SqlDocModel({
    required this.id,
    required this.title,
    required this.category,
    required this.syntax,
    required this.description,
    required this.explanation,
    required this.examples,
    required this.tips,
    required this.warnings,
    required this.relatedCommands,
  });
}

class SqlDocExample {
  final String title;
  final String code;
  final String expectedResult;

  const SqlDocExample({
    required this.title,
    required this.code,
    required this.expectedResult,
  });
}

class SqlDocs {
  static const List<SqlDocModel> allDocs = [
    SqlDocModel(
      id: 'select',
      title: 'SELECT',
      category: 'Basic Queries',
      syntax: 'SELECT column1, column2, ... FROM table_name;',
      description: 'Used to retrieve data from one or more tables in the database.',
      explanation: 'The SELECT statement is the primary way to query data. You can select specific columns, or retrieve all columns using the asterisk (*) wildcard.',
      examples: [
        SqlDocExample(
          title: 'Select All Columns',
          code: 'SELECT * FROM users;',
          expectedResult: 'Returns all rows and columns from the "users" table.',
        ),
        SqlDocExample(
          title: 'Select Specific Columns',
          code: 'SELECT id, name, email FROM users;',
          expectedResult: 'Returns only the "id", "name", and "email" columns for all users.',
        ),
      ],
      tips: [
        'Always try to select only the specific columns you need to save memory and processing time.',
        'Use alias (AS) to rename result columns for readability, e.g., "SELECT name AS full_name".',
      ],
      warnings: [
        'Avoid using "SELECT *" in production code, as table schema changes can break application logic.',
      ],
      relatedCommands: ['WHERE', 'LIMIT', 'JOIN'],
    ),
    SqlDocModel(
      id: 'insert',
      title: 'INSERT',
      category: 'Data Manipulation',
      syntax: 'INSERT INTO table_name (column1, column2, ...) VALUES (value1, value2, ...);',
      description: 'Inserts new rows of data into an existing table.',
      explanation: 'The INSERT statement adds new records. If you specify column names, you only need to provide values for those columns. Non-specified columns will receive default values or NULL.',
      examples: [
        SqlDocExample(
          title: 'Insert Complete Row',
          code: "INSERT INTO users (name, email, age) VALUES ('John Doe', 'john@example.com', 28);",
          expectedResult: 'Inserts a new user John Doe and returns the auto-incremented ID.',
        ),
      ],
      tips: [
        'You can insert multiple rows at once: "VALUES (val1, val2), (val3, val4)".',
        'Use "INSERT OR IGNORE" to skip insertion if a unique constraint conflict occurs.',
      ],
      warnings: [
        'If a table has non-nullable columns without defaults, they MUST be specified in the INSERT query.',
      ],
      relatedCommands: ['UPDATE', 'DELETE'],
    ),
    SqlDocModel(
      id: 'update',
      title: 'UPDATE',
      category: 'Data Manipulation',
      syntax: 'UPDATE table_name SET column1 = value1, column2 = value2, ... WHERE condition;',
      description: 'Modifies existing records in a table.',
      explanation: 'The UPDATE statement updates columns for rows matching the WHERE clause. If you omit the WHERE clause, all rows in the table will be updated!',
      examples: [
        SqlDocExample(
          title: 'Update Specific User',
          code: "UPDATE users SET email = 'john.doe@newdomain.com', age = 29 WHERE id = 1;",
          expectedResult: 'Updates user #1 and returns the number of affected rows (typically 1).',
        ),
      ],
      tips: [
        'You can increment values directly: "SET age = age + 1".',
        'Always run a SELECT with the same WHERE clause first to verify which rows will be modified.',
      ],
      warnings: [
        'Be extremely careful! Omitting the WHERE clause updates EVERY single row in the table.',
      ],
      relatedCommands: ['INSERT', 'DELETE', 'WHERE'],
    ),
    SqlDocModel(
      id: 'delete',
      title: 'DELETE',
      category: 'Data Manipulation',
      syntax: 'DELETE FROM table_name WHERE condition;',
      description: 'Removes existing records from a table.',
      explanation: 'The DELETE statement removes rows matching the WHERE clause. Similar to UPDATE, if you omit the WHERE clause, all rows in the table will be deleted!',
      examples: [
        SqlDocExample(
          title: 'Delete Specific User',
          code: 'DELETE FROM users WHERE id = 5;',
          expectedResult: 'Deletes user #5 and returns the number of affected rows (typically 1).',
        ),
        SqlDocExample(
          title: 'Delete All Inactive Users',
          code: "DELETE FROM users WHERE status = 'inactive';",
          expectedResult: 'Deletes all records matching status = "inactive".',
        ),
      ],
      tips: [
        'If you want to clear the entire table, "DELETE FROM table_name" is simple and fast.',
        'Use foreign key cascades to automatically delete related rows in child tables.',
      ],
      warnings: [
        'OMITTING the WHERE clause will wipe out all records from the table. This action is irreversible without a database backup.',
      ],
      relatedCommands: ['INSERT', 'UPDATE', 'WHERE'],
    ),
    SqlDocModel(
      id: 'create_table',
      title: 'CREATE TABLE',
      category: 'Table Operations',
      syntax: 'CREATE TABLE table_name (\n  column1 datatype PRIMARY KEY,\n  column2 datatype,\n  ...\n);',
      description: 'Creates a new table in the database schema.',
      explanation: 'Defines the table structure, column names, data types (INTEGER, TEXT, REAL, BLOB, NUMERIC), and constraints like PRIMARY KEY, NOT NULL, UNIQUE, or FOREIGN KEY.',
      examples: [
        SqlDocExample(
          title: 'Create Simple Users Table',
          code: 'CREATE TABLE users (\n  id INTEGER PRIMARY KEY AUTOINCREMENT,\n  name TEXT NOT NULL,\n  email TEXT UNIQUE,\n  age INTEGER DEFAULT 18\n);',
          expectedResult: 'Creates a table named "users" with 4 columns and automatic ID generation.',
        ),
      ],
      tips: [
        'Use "CREATE TABLE IF NOT EXISTS" to prevent errors if the table already exists.',
        'SQLite uses dynamic typing, but defining proper types is highly recommended for compatibility.',
      ],
      warnings: [
        'Once a table is created, adding foreign keys or renaming columns via ALTER TABLE in SQLite has limitations compared to other SQL databases.',
      ],
      relatedCommands: ['ALTER TABLE', 'DROP TABLE'],
    ),
    SqlDocModel(
      id: 'alter_table',
      title: 'ALTER TABLE',
      category: 'Table Operations',
      syntax: 'ALTER TABLE table_name ADD COLUMN column_name datatype;\nALTER TABLE table_name RENAME TO new_table_name;',
      description: 'Modifies an existing table structure (rename or add columns).',
      explanation: 'SQLite ALTER TABLE allows you to rename a table or add a new column. SQLite does not support directly dropping or modifying columns through ALTER TABLE. To do that, you must create a new table, copy data, and drop the old one.',
      examples: [
        SqlDocExample(
          title: 'Add New Column',
          code: 'ALTER TABLE users ADD COLUMN created_at TEXT;',
          expectedResult: 'Adds a "created_at" column of type TEXT to the users table.',
        ),
        SqlDocExample(
          title: 'Rename Table',
          code: 'ALTER TABLE users RENAME TO app_users;',
          expectedResult: 'Renames the "users" table to "app_users".',
        ),
      ],
      tips: [
        'Newly added columns always allow NULL values unless specified with a default value.',
      ],
      warnings: [
        'SQLite does NOT support dropping columns directly in versions below 3.35.0. Be prepared to copy data to a temp table if modifying schemas.',
      ],
      relatedCommands: ['CREATE TABLE', 'DROP TABLE'],
    ),
    SqlDocModel(
      id: 'drop_table',
      title: 'DROP TABLE',
      category: 'Table Operations',
      syntax: 'DROP TABLE table_name;',
      description: 'Permanently deletes a table and all its data, indexes, and triggers.',
      explanation: 'Removes the table definition and all row data from the database. This action cannot be undone.',
      examples: [
        SqlDocExample(
          title: 'Drop Table',
          code: 'DROP TABLE IF EXISTS old_logs;',
          expectedResult: 'Deletes the table "old_logs" if it exists, without raising an error.',
        ),
      ],
      tips: [
        'Use "IF EXISTS" to avoid crashing the app if the table was already deleted.',
      ],
      warnings: [
        'This removes the schema AND all data permanently! Make sure to take a backup first.',
      ],
      relatedCommands: ['CREATE TABLE', 'ALTER TABLE'],
    ),
    SqlDocModel(
      id: 'where',
      title: 'WHERE',
      category: 'Filtering',
      syntax: 'SELECT columns FROM table WHERE condition;',
      description: 'Filters records based on specific criteria.',
      explanation: 'The WHERE clause restricts query results to rows matching conditions. Supports operators: =, !=, <, >, <=, >=, LIKE, IN, BETWEEN, AND, OR, and NOT.',
      examples: [
        SqlDocExample(
          title: 'Filter with Operator',
          code: 'SELECT * FROM users WHERE age >= 21;',
          expectedResult: 'Returns only users who are 21 or older.',
        ),
        SqlDocExample(
          title: 'Pattern Matching (LIKE)',
          code: "SELECT * FROM users WHERE email LIKE '%@gmail.com';",
          expectedResult: 'Returns users with Gmail addresses.',
        ),
      ],
      tips: [
        'Use LIKE with "%" as a wildcard for zero/more characters, or "_" for exactly one character.',
        'Use "WHERE column IS NULL" to check for null values; "WHERE column = NULL" does not work.',
      ],
      warnings: [
        'LIKE queries starting with a wildcard, e.g. "%gmail.com", cannot use indexes and require full table scans.',
      ],
      relatedCommands: ['SELECT', 'ORDER BY'],
    ),
    SqlDocModel(
      id: 'order_by',
      title: 'ORDER BY',
      category: 'Sorting',
      syntax: 'SELECT columns FROM table ORDER BY column1 [ASC|DESC], ...;',
      description: 'Sorts query results in ascending or descending order.',
      explanation: 'Used to sort the result set. Ascending (ASC) is default. You can sort by multiple columns, where sorting evaluates left-to-right.',
      examples: [
        SqlDocExample(
          title: 'Sort by Age Descending',
          code: 'SELECT * FROM users ORDER BY age DESC;',
          expectedResult: 'Returns users sorted from oldest to youngest.',
        ),
        SqlDocExample(
          title: 'Sort by Multiple Columns',
          code: 'SELECT * FROM users ORDER BY name ASC, age DESC;',
          expectedResult: 'Returns users sorted alphabetically; users with the same name are sorted by age (oldest first).',
        ),
      ],
      tips: [
        'You can sort by columns that are not included in the SELECT column list.',
        'To sort NULL values, keep in mind SQLite places NULL values before any other values in ASC order.',
      ],
      warnings: [],
      relatedCommands: ['SELECT', 'LIMIT'],
    ),
    SqlDocModel(
      id: 'group_by',
      title: 'GROUP BY',
      category: 'Aggregation',
      syntax: 'SELECT column, aggregate_function(column) FROM table GROUP BY column;',
      description: 'Groups rows that have the same values into summary rows.',
      explanation: 'Typically used with aggregate functions (COUNT, SUM, AVG, MIN, MAX) to calculate values per group (e.g., number of users in each age group).',
      examples: [
        SqlDocExample(
          title: 'Count Users per Age',
          code: 'SELECT age, COUNT(id) AS user_count FROM users GROUP BY age;',
          expectedResult: 'Returns a table showing each unique age and the count of users having that age.',
        ),
      ],
      tips: [
        'Every column in SELECT that is not an aggregate function must appear in the GROUP BY clause.',
      ],
      warnings: [],
      relatedCommands: ['HAVING', 'COUNT'],
    ),
    SqlDocModel(
      id: 'having',
      title: 'HAVING',
      category: 'Filtering',
      syntax: 'SELECT column FROM table GROUP BY column HAVING condition;',
      description: 'Filters groups created by the GROUP BY clause.',
      explanation: 'The WHERE clause filters rows BEFORE grouping. The HAVING clause filters group records AFTER grouping, based on aggregate conditions.',
      examples: [
        SqlDocExample(
          title: 'Filter Groups with Count',
          code: 'SELECT age, COUNT(id) AS count FROM users GROUP BY age HAVING COUNT(id) > 5;',
          expectedResult: 'Returns age groups that contain more than 5 users.',
        ),
      ],
      tips: [
        'Use HAVING only with GROUP BY; use WHERE for individual row filtering.',
      ],
      warnings: [],
      relatedCommands: ['GROUP BY', 'WHERE'],
    ),
    SqlDocModel(
      id: 'limit',
      title: 'LIMIT & OFFSET',
      category: 'Filtering',
      syntax: 'SELECT columns FROM table LIMIT count OFFSET offset;',
      description: 'Restricts the number of rows returned, starting from an offset.',
      explanation: 'Essential for paging. LIMIT sets the maximum number of rows. OFFSET sets the starting row index (0-based).',
      examples: [
        SqlDocExample(
          title: 'Get Top 10 Records',
          code: 'SELECT * FROM users ORDER BY age DESC LIMIT 10;',
          expectedResult: 'Returns the 10 oldest users.',
        ),
        SqlDocExample(
          title: 'Paginated Query (Page 2)',
          code: 'SELECT * FROM users LIMIT 10 OFFSET 10;',
          expectedResult: 'Returns rows 11 to 20.',
        ),
      ],
      tips: [
        'An alternative shorthand: "LIMIT offset, count" (e.g. LIMIT 10, 10).',
        'Always combine LIMIT with ORDER BY for predictable results.',
      ],
      warnings: [],
      relatedCommands: ['SELECT', 'ORDER BY'],
    ),
    SqlDocModel(
      id: 'join',
      title: 'JOIN',
      category: 'Joins',
      syntax: 'SELECT columns FROM table1 JOIN table2 ON table1.column = table2.column;',
      description: 'Combines columns from two or more tables based on a related column.',
      explanation: 'Allows querying related data across tables. SQLite supports INNER JOIN, LEFT OUTER JOIN, and CROSS JOIN (full outer join is not natively supported).',
      examples: [
        SqlDocExample(
          title: 'Inner Join Users and Orders',
          code: 'SELECT orders.id, users.name, orders.amount \nFROM orders \nJOIN users ON orders.user_id = users.id;',
          expectedResult: 'Returns orders matching user details where user_id exists in both tables.',
        ),
      ],
      tips: [
        'Use table aliases (e.g. "FROM orders o JOIN users u") to write shorter, cleaner queries.',
        'LEFT JOIN returns all rows from the left table, and matching rows from the right; unmatched right values return NULL.',
      ],
      warnings: [
        'Ensure you index the join key columns (e.g. user_id) to avoid slow queries on large tables.',
      ],
      relatedCommands: ['SELECT', 'WHERE'],
    ),
    SqlDocModel(
      id: 'index',
      title: 'CREATE INDEX',
      category: 'Indexes',
      syntax: 'CREATE [UNIQUE] INDEX index_name ON table_name (column1, ...);',
      description: 'Creates a lookup index on a table to speed up query execution.',
      explanation: 'Indexes speed up data retrieval matching specific column criteria, but they make data modification (INSERT/UPDATE/DELETE) slightly slower.',
      examples: [
        SqlDocExample(
          title: 'Create Email Index',
          code: 'CREATE INDEX idx_users_email ON users (email);',
          expectedResult: 'Creates an index on the "email" column of the "users" table.',
        ),
      ],
      tips: [
        'Create indexes for columns frequently used in WHERE, JOIN, or ORDER BY statements.',
        'SQLite automatically creates indexes for PRIMARY KEY and UNIQUE columns.',
      ],
      warnings: [
        'Do not over-index! Every index consumes disk space and slows down write performance.',
      ],
      relatedCommands: ['CREATE TABLE', 'DROP TABLE'],
    ),
    SqlDocModel(
      id: 'view',
      title: 'CREATE VIEW',
      category: 'Views',
      syntax: 'CREATE VIEW view_name AS SELECT statement;',
      description: 'Creates a virtual table based on the result-set of an SQL query.',
      explanation: 'A view acts like a read-only table. It does not store actual data; it runs the SELECT query behind the scenes whenever queried.',
      examples: [
        SqlDocExample(
          title: 'Create Active Users View',
          code: "CREATE VIEW active_users AS \nSELECT id, name, email FROM users WHERE status = 'active';",
          expectedResult: 'Creates a virtual table called "active_users" containing only active users.',
        ),
      ],
      tips: [
        'Views simplify complex joins and queries into a single, clean table reference.',
        'Query a view like a regular table: "SELECT * FROM active_users;".',
      ],
      warnings: [
        'Views in SQLite are read-only; you cannot run INSERT or UPDATE statements directly on them.',
      ],
      relatedCommands: ['SELECT', 'DROP TABLE'],
    ),
    SqlDocModel(
      id: 'transaction',
      title: 'TRANSACTION',
      category: 'Transactions',
      syntax: 'BEGIN TRANSACTION;\n-- statements\nCOMMIT; -- or ROLLBACK;',
      description: 'Ensures multiple SQL statements execute atomically (all or nothing).',
      explanation: 'Transactions guarantee database integrity. If any statement fails, running ROLLBACK reverts all changes made since BEGIN TRANSACTION. Running COMMIT saves them.',
      examples: [
        SqlDocExample(
          title: 'Bank Transfer Transaction',
          code: 'BEGIN TRANSACTION;\nUPDATE accounts SET balance = balance - 100 WHERE id = 1;\nUPDATE accounts SET balance = balance + 100 WHERE id = 2;\nCOMMIT;',
          expectedResult: 'Executes both updates successfully. If either fails, the database remains unchanged.',
        ),
      ],
      tips: [
        'SQLite is ACID compliant. Wrapping batch inserts in a single transaction speeds up performance from 100x to 1000x!',
      ],
      warnings: [
        'Do not leave transactions open too long, as they lock the database and block other processes.',
      ],
      relatedCommands: ['INSERT', 'UPDATE'],
    ),
  ];

  static List<String> get categories => 
    allDocs.map((doc) => doc.category).toSet().toList();

  static List<SqlDocModel> getDocsByCategory(String category) =>
    allDocs.where((doc) => doc.category == category).toList();

  static List<SqlDocModel> searchDocs(String query) {
    if (query.isEmpty) return allDocs;
    final lowercaseQuery = query.toLowerCase();
    return allDocs.where((doc) =>
      doc.title.toLowerCase().contains(lowercaseQuery) ||
      doc.category.toLowerCase().contains(lowercaseQuery) ||
      doc.description.toLowerCase().contains(lowercaseQuery) ||
      doc.explanation.toLowerCase().contains(lowercaseQuery)
    ).toList();
  }
}
