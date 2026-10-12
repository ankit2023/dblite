import 'package:dblite/features/docs/models/sql_category.dart';
import 'package:dblite/features/docs/models/sql_reference_doc.dart';

const List<SqlReferenceDoc> basicCommands = [
  SqlReferenceDoc(
    id: 'select',
    name: 'SELECT',
    category: SqlCategory.basic,
    description:
        'Retrieve data from one or more tables. This is the most frequently used SQL command.',
    syntax: 'SELECT column1, column2, ...\nFROM table_name;',
    examples: [
      SqlDocExample(
        title: 'Select all columns from a table',
        code: 'SELECT * FROM users;',
      ),
      SqlDocExample(
        title: 'Select specific columns',
        code: 'SELECT first_name, email FROM users;',
      ),
      SqlDocExample(
        title: 'Select unique values using DISTINCT',
        code: 'SELECT DISTINCT country FROM users;',
      ),
    ],
    tip: 'Avoid using SELECT * in production queries with many columns to improve performance.',
    tags: ['query', 'fetch', 'dql', 'basic'],
  ),
  SqlReferenceDoc(
    id: 'insert',
    name: 'INSERT INTO',
    category: SqlCategory.basic,
    description: 'Insert new records into a table.',
    syntax:
        'INSERT INTO table_name (column1, column2, ...)\nVALUES (value1, value2, ...);',
    examples: [
      SqlDocExample(
        title: 'Insert values for specific columns',
        code:
            "INSERT INTO users (first_name, email, age)\nVALUES ('Alice', 'alice@example.com', 25);",
      ),
      SqlDocExample(
        title:
            'Insert values without specifying column names (must match table column order)',
        code: "INSERT INTO users\nVALUES (1, 'Bob', 'bob@example.com', 30, 'USA');",
      ),
      SqlDocExample(
        title: 'Insert multiple records in a single query',
        code:
            "INSERT INTO users (first_name, email)\nVALUES \n  ('Charlie', 'charlie@example.com'),\n  ('David', 'david@example.com');",
      ),
    ],
    tip: 'Wrap bulk inserts in a transaction (BEGIN / COMMIT) to speed up execution by 100x.',
    tags: ['insert', 'add', 'dml', 'basic'],
  ),
  SqlReferenceDoc(
    id: 'update',
    name: 'UPDATE',
    category: SqlCategory.basic,
    description:
        'Modify existing records in a table. ALWAYS specify a WHERE clause, or else all rows will be updated!',
    syntax:
        'UPDATE table_name\nSET column1 = value1, column2 = value2, ...\nWHERE condition;',
    examples: [
      SqlDocExample(
        title: 'Update a single record by ID',
        code:
            "UPDATE users\nSET email = 'newalice@example.com', age = 26\nWHERE id = 1;",
      ),
      SqlDocExample(
        title: 'Update multiple records matching a condition',
        code:
            "UPDATE users\nSET status = 'active'\nWHERE last_login >= '2026-01-01';",
      ),
    ],
    tip: 'Always run a SELECT query with the same WHERE clause first to verify which rows will be modified.',
    tags: ['update', 'edit', 'dml', 'basic'],
  ),
  SqlReferenceDoc(
    id: 'delete',
    name: 'DELETE',
    category: SqlCategory.basic,
    description:
        'Delete records from a table. ALWAYS specify a WHERE clause, or else all rows will be deleted!',
    syntax: 'DELETE FROM table_name\nWHERE condition;',
    examples: [
      SqlDocExample(
        title: 'Delete a single record',
        code: 'DELETE FROM users\nWHERE id = 5;',
      ),
      SqlDocExample(
        title: 'Delete multiple records matching a condition',
        code: "DELETE FROM users\nWHERE status = 'inactive' AND age > 60;",
      ),
      SqlDocExample(
        title: 'Delete all records from a table',
        code: 'DELETE FROM temp_logs;',
      ),
    ],
    tip: 'In SQLite, DELETE FROM table deletes all rows but does not reset the AUTOINCREMENT sequence. Use DELETE FROM sqlite_sequence WHERE name="table" if needed.',
    tags: ['delete', 'remove', 'dml', 'basic'],
  ),
  SqlReferenceDoc(
    id: 'create_table',
    name: 'CREATE TABLE',
    category: SqlCategory.basic,
    description:
        'Create a new table in the database with defined columns, data types, and integrity constraints.',
    syntax:
        'CREATE TABLE table_name (\n    column1 datatype constraint,\n    column2 datatype constraint,\n    ...\n);',
    examples: [
      SqlDocExample(
        title:
            'Create table with auto-increment, unique, default, and check constraints',
        code:
            'CREATE TABLE users (\n    id INTEGER PRIMARY KEY AUTOINCREMENT,\n    username TEXT NOT NULL UNIQUE,\n    email TEXT UNIQUE,\n    age INTEGER CHECK(age >= 18),\n    created_at DATETIME DEFAULT CURRENT_TIMESTAMP\n);',
      ),
      SqlDocExample(
        title:
            'Create table with a foreign key constraint linking to another table',
        code:
            'CREATE TABLE orders (\n    order_id INTEGER PRIMARY KEY AUTOINCREMENT,\n    user_id INTEGER,\n    order_date DATE DEFAULT (date(\'now\')),\n    amount REAL NOT NULL,\n    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE\n);',
      ),
    ],
    tip: 'In SQLite, only columns defined as INTEGER PRIMARY KEY (with or without AUTOINCREMENT) become true rowids.',
    tags: ['table', 'schema', 'ddl', 'basic'],
  ),
];
