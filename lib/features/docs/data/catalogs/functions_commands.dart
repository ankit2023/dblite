import 'package:dblite/features/docs/models/sql_category.dart';
import 'package:dblite/features/docs/models/sql_reference_doc.dart';

const List<SqlReferenceDoc> functionCommands = [
  SqlReferenceDoc(
    id: 'fn_aggregate',
    name: 'Aggregate Functions',
    category: SqlCategory.functions,
    description:
        'Perform mathematical operations on multiple rows to compute single values. Includes COUNT (size), SUM (total), AVG (mean), MIN (lowest), and MAX (highest).',
    syntax:
        'COUNT(column), SUM(column), AVG(column), MIN(column), MAX(column)',
    examples: [
      SqlDocExample(
        title: 'Count total rows and calculate salary statistics',
        code:
            'SELECT COUNT(*) as employee_count,\n       SUM(salary) as total_payroll,\n       AVG(salary) as average_salary,\n       MIN(salary) as lowest_salary,\n       MAX(salary) as highest_salary\nFROM employees;',
      ),
      SqlDocExample(
        title: 'Perform aggregates only on unique values using DISTINCT',
        code: 'SELECT COUNT(DISTINCT country) FROM users;',
      ),
    ],
    tip: 'COUNT(*) counts all rows including NULLs, while COUNT(column) ignores rows where column IS NULL.',
    tags: ['count', 'sum', 'avg', 'min', 'max', 'functions'],
  ),
  SqlReferenceDoc(
    id: 'fn_group_concat',
    name: 'GROUP_CONCAT()',
    category: SqlCategory.functions,
    description:
        'Concatenate non-null values from multiple rows into a single string separator-delimited string.',
    syntax: 'GROUP_CONCAT(column, separator)',
    examples: [
      SqlDocExample(
        title:
            'Concatenate all product names in each category comma-separated',
        code:
            "SELECT category, GROUP_CONCAT(name, ', ') AS products\nFROM inventory\nGROUP BY category;",
      ),
    ],
    tip: 'The default delimiter in SQLite is a comma (,). You can pass a custom string like ", " as the second argument.',
    tags: ['group-concat', 'string-aggregation', 'functions'],
  ),
  SqlReferenceDoc(
    id: 'fn_string_case',
    name: 'UPPER() & LOWER()',
    category: SqlCategory.functions,
    description:
        'Transform string character casings into uppercase or lowercase.',
    syntax: 'UPPER(string_column) | LOWER(string_column)',
    examples: [
      SqlDocExample(
        title: 'Enforce case matching in comparisons',
        code: "SELECT * FROM users\nWHERE LOWER(username) = 'john_doe';",
      ),
      SqlDocExample(
        title: 'Format names to standard uppercase output',
        code: 'SELECT UPPER(first_name), LOWER(email) FROM users;',
      ),
    ],
    tip: 'UPPER and LOWER in SQLite only convert ASCII characters unless ICU extensions are enabled.',
    tags: ['upper', 'lower', 'case', 'functions'],
  ),
  SqlReferenceDoc(
    id: 'fn_string_substr',
    name: 'LENGTH() & SUBSTR()',
    category: SqlCategory.functions,
    description:
        'LENGTH returns the number of characters in a string. SUBSTR extracts a segment of a string starting at index N with length L.',
    syntax: 'LENGTH(string) | SUBSTR(string, start_position, length)',
    examples: [
      SqlDocExample(
        title: 'Find users with usernames shorter than 5 characters',
        code: 'SELECT username FROM users\nWHERE LENGTH(username) < 5;',
      ),
      SqlDocExample(
        title: 'Extract area codes (first 3 characters) from phone numbers',
        code: 'SELECT SUBSTR(phone_number, 1, 3) as area_code FROM profiles;',
      ),
    ],
    tip: 'In SQLite, SUBSTR uses 1-based indexing (the first character is position 1).',
    tags: ['length', 'substr', 'string', 'functions'],
  ),
  SqlReferenceDoc(
    id: 'fn_string_replace',
    name: 'REPLACE() & INSTR()',
    category: SqlCategory.functions,
    description:
        'REPLACE substitutes sub-strings within a target text. INSTR returns the character position index (1-based) where a substring matches (or 0 if not found).',
    syntax: 'REPLACE(string, search, substitute) | INSTR(string, substring)',
    examples: [
      SqlDocExample(
        title: 'Update domain name extensions in emails',
        code:
            "SELECT REPLACE(email, '@oldcompany.com', '@newcompany.com')\nFROM employees;",
      ),
      SqlDocExample(
        title: 'Locate character positions',
        code: "SELECT INSTR('admin@company.com', '@') AS at_sign_position;",
      ),
    ],
    tip: 'INSTR returns 0 if the substring is not found, making it useful in WHERE clauses (e.g. WHERE INSTR(email, "@") > 0).',
    tags: ['replace', 'instr', 'search', 'functions'],
  ),
  SqlReferenceDoc(
    id: 'fn_string_trim',
    name: 'TRIM(), LTRIM() & RTRIM()',
    category: SqlCategory.functions,
    description:
        'Remove leading and/or trailing whitespace spacing. Can optionally specify specific characters to strip.',
    syntax: "TRIM(string) | TRIM(string, characters_to_remove)",
    examples: [
      SqlDocExample(
        title: 'Clean user search terms input of bounding spaces',
        code: "SELECT * FROM products\nWHERE name = TRIM('  iPhone Pro  ');",
      ),
      SqlDocExample(
        title: 'Trim customized characters (like trailing punctuation)',
        code: "SELECT TRIM('...Title Text...', '.');",
      ),
    ],
    tip: 'Use TRIM(column) on user inputs before inserting into the database to keep data clean.',
    tags: ['trim', 'ltrim', 'rtrim', 'functions'],
  ),
  SqlReferenceDoc(
    id: 'fn_coalesce',
    name: 'COALESCE() & IFNULL()',
    category: SqlCategory.functions,
    description:
        'Evaluate list of arguments from left to right and return the first non-null value.',
    syntax: 'COALESCE(val1, val2, ...) | IFNULL(val1, fallback)',
    examples: [
      SqlDocExample(
        title: 'Fallback chain for contact information',
        code:
            "SELECT username, COALESCE(phone, mobile, email, 'No Contact Details') AS primary_contact\nFROM profiles;",
      ),
      SqlDocExample(
        title:
            'Provide a quick default value for nullable fields using IFNULL',
        code: 'SELECT item_name, IFNULL(discount_rate, 0.0) FROM inventory;',
      ),
    ],
    tip: 'IFNULL(a, b) accepts exactly 2 arguments, whereas COALESCE(a, b, c, ...) accepts unlimited arguments.',
    tags: ['coalesce', 'ifnull', 'null-safety', 'functions'],
  ),
  SqlReferenceDoc(
    id: 'fn_case',
    name: 'CASE WHEN (Control Flow)',
    category: SqlCategory.functions,
    description:
        'Evaluate conditional logic blocks in select outputs (equivalent to IF-THEN-ELSE in code).',
    syntax:
        'CASE \n    WHEN condition1 THEN output1\n    WHEN condition2 THEN output2\n    ELSE fallback_output\nEND',
    examples: [
      SqlDocExample(
        title: 'Categorize records based on values',
        code:
            'SELECT product_name, price,\n       CASE \n           WHEN price >= 100 THEN \'Premium\'\n           WHEN price >= 20 THEN \'Standard\'\n           ELSE \'Budget\'\n       END AS pricing_category\nFROM products;',
      ),
      SqlDocExample(
        title: 'Pivot logic: Sum total transactions conditionally',
        code:
            'SELECT user_id,\n       SUM(CASE WHEN type = \'DEPOSIT\' THEN amount ELSE 0 END) AS total_deposited,\n       SUM(CASE WHEN type = \'WITHDRAW\' THEN amount ELSE 0 END) AS total_withdrawn\nFROM transactions\nGROUP BY user_id;',
      ),
    ],
    tip: 'Always include an ELSE branch in CASE statements to avoid unintended NULL values.',
    tags: ['case', 'when', 'control-flow', 'conditional', 'functions'],
  ),
  SqlReferenceDoc(
    id: 'fn_math',
    name: 'ABS() & ROUND()',
    category: SqlCategory.functions,
    description:
        'ABS returns the absolute positive magnitude of numeric values. ROUND rounds numbers to N decimal points.',
    syntax: 'ABS(number) | ROUND(number, decimals)',
    examples: [
      SqlDocExample(
        title: 'Calculate distance using absolute values',
        code: 'SELECT ABS(account_balance) as outstanding_debt FROM ledger;',
      ),
      SqlDocExample(
        title: 'Round floats to 2 decimal places (common for currency)',
        code: 'SELECT ROUND(AVG(price), 2) AS average_price FROM inventory;',
      ),
    ],
    tip: 'ROUND(x, y) rounds x to y digits right of the decimal point. If y is omitted, it rounds to 0 digits.',
    tags: ['abs', 'round', 'math', 'functions'],
  ),
  SqlReferenceDoc(
    id: 'fn_datetime',
    name: 'DATE(), TIME() & DATETIME()',
    category: SqlCategory.functions,
    description:
        'Retrieve current timestamps or parse/manipulate dates with modifier string flags.',
    syntax:
        "DATE(timestring, modifier, modifier, ...) | DATETIME(timestring, modifiers)",
    examples: [
      SqlDocExample(
        title: 'Retrieve current date and time',
        code:
            "SELECT DATE('now') AS today, TIME('now') AS current_time, DATETIME('now') AS timestamp;",
      ),
      SqlDocExample(
        title:
            'Compute dates relative to past or future moments using modifiers',
        code:
            "SELECT DATE('now', '+3 months') AS renewal_date,\n       DATE('now', 'start of year', '+10 days') AS check_date;",
      ),
    ],
    tip: "Use 'now', 'localtime' to convert UTC timestamps stored in SQLite to the device's local timezone.",
    tags: ['date', 'time', 'datetime', 'functions'],
  ),
  SqlReferenceDoc(
    id: 'fn_strftime',
    name: 'STRFTIME()',
    category: SqlCategory.functions,
    description:
        'Format dates and times using standard formatting substitution operators (e.g. %Y=year, %m=month, %d=day, %H=hour).',
    syntax: "STRFTIME(format, timestring, modifier, ...)",
    examples: [
      SqlDocExample(
        title: 'Extract month and year segments',
        code: "SELECT STRFTIME('%m-%Y', 'now') AS current_month_year;",
      ),
      SqlDocExample(
        title: 'Calculate employee age dynamically based on date of birth',
        code:
            "SELECT name,\n       (STRFTIME('%Y', 'now') - STRFTIME('%Y', dob)) AS age_years\nFROM employees;",
      ),
    ],
    tip: '%w represents day of week (0=Sunday to 6=Saturday), and %j represents day of year (001-366).',
    tags: ['strftime', 'date-formatting', 'functions'],
  ),
];
