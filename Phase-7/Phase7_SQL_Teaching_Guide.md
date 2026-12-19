# SQL Made Easy

## A Friendly Teaching Guide for Phase 7

**Database:** Git Hosting Service DBMS  
**DBMS:** PostgreSQL 15 or newer  
**Schemas and data:** `Phase-6/schema.sql` and `Phase-6/sample_data.sql`  
**Companion document:** `Phase-7/Phase7_Queries_Views.md`

---

## How to use this guide

This guide teaches the SQL used in Phase 7 in **simple English**. You do not
need to memorise long definitions first. Each idea is explained with an
everyday comparison, followed by a real query on the Git hosting database and
its real output.

> **Golden rule:** SQL is just a way of asking a question about tables. A query
> is the question, and the result is the answer in table form.

### What you will learn

| Lesson | Topic | Main Phase 7 queries |
|---|---|---|
| 1 | Basic `SELECT`, `WHERE`, `ORDER BY`, `CASE` | Q17, Q19 |
| 2 | Joining tables (`JOIN`, `LEFT JOIN`, multi-table joins) | Q1–Q5, Q18, Q20 |
| 3 | Grouping rows (`GROUP BY`, `HAVING`, `string_agg`) | Q6–Q8, Q16 |
| 4 | Subqueries (normal and correlated) | Q9–Q11 |
| 5 | CTEs and recursive CTEs | Q12–Q13 |
| 6 | Window functions (`RANK`, `SUM() OVER`) | Q13 |
| 7 | Set operations (`UNION`, `INTERSECT`, `EXCEPT`) | Q14–Q15 |
| 8 | Views (security, reporting, operational) | V1–V3 |

---

## 1. First, meet the database in plain English

Think of the database as a set of connected spreadsheets. Each spreadsheet is
a **table**. Each row is one record (one user, one repository, one issue).

Here are the tables you will meet most often in Phase 7:

| Table | What it stores in simple words |
|---|---|
| `users` | People who have accounts (username, email, bio) |
| `organizations` | Companies or groups that can own repositories |
| `organization_members` | Which users belong to which organization, and their role |
| `teams` | Teams inside organizations (`platform`, `frontend`, `security`) |
| `team_members` | Which users are in which team |
| `repositories` | Git projects (owned by one user or one organization) |
| `branches` | Branch names inside repositories (`main`, `develop`) |
| `commits` | Saved changes with message, author, date, and line counts |
| `issues` | Bug reports and tasks with state `open` or `closed` |
| `pull_requests` | Proposals to merge a source branch into a target branch |
| `reviews` | Review verdicts on pull requests |
| `comments` | Discussion attached to an issue, PR, review, or commit |
| `labels`, `milestones` | Organization helpers for issues and PRs |
| `release_assets`, `releases`, `tags` | Release information and downloadable files |
| `stars`, `watches`, `follows` | Social features: starring, watching, following |
| `notifications` | Alerts sent to users |

### Keys: how tables are connected

- A **primary key** uniquely identifies a row. Example: `users.user_id`.
- A **foreign key** points to a primary key in another table. Example:
  `repositories.owner_user_id` points to `users.user_id`.

You can read `repositories.owner_user_id -> users.user_id` as: *"the owner of
this repository is the user whose ID appears here."* JOINs follow these links.

### Try it on your computer

```bash
psql -U postgres -d githost -f Phase-6/schema.sql
psql -U postgres -d githost -f Phase-6/sample_data.sql
psql -U postgres -d githost -f Phase-7/queries_and_views.sql
```

You can also open an interactive session with `psql -U postgres -d githost`.
Useful psql commands: `\dt` lists tables, `\d repositories` describes a table,
and `\q` quits.

---

## 2. The shape of a SELECT query

Almost every query in Phase 7 follows this pattern:

```sql
SELECT   columns_you_want
FROM     table_name
JOIN     another_table ON matching_condition
WHERE    row_filter
GROUP BY grouping_columns
HAVING   group_filter
ORDER BY sorting_columns
LIMIT    number_of_rows;
```

You **write** `SELECT` first, but the database **thinks** in this order:

```text
FROM -> JOIN -> WHERE -> GROUP BY -> HAVING -> SELECT -> ORDER BY -> LIMIT
```

| Clause | Plain-English meaning |
|---|---|
| `SELECT` | Which columns should appear in the answer? |
| `FROM` | Which table do we start from? |
| `JOIN ... ON` | Which rows from another table belong with each row? |
| `WHERE` | Which individual rows should we keep? |
| `GROUP BY` | Should rows be grouped into summaries? |
| `HAVING` | Which groups should we keep after counting? |
| `ORDER BY` | How should the answer be sorted? |
| `LIMIT` | How many rows should we show? |

---

## Lesson 1 — Basic `SELECT`, `WHERE`, and `CASE`

A basic query picks columns from one table and filters rows. You can think of
it as: *"Go to this spreadsheet, keep the rows I want, show these columns, and
sort them."*

> **Tip:** `SELECT *` means "all columns". It is fine while exploring, but in
> real reports list the columns you need. It avoids showing sensitive data and
> makes the result easier to read.

### The first five users

**Question:** Show the first five user accounts with their ID, username, full name, and creation time.

```sql
SELECT user_id, username, full_name, created_at
FROM users
ORDER BY user_id
LIMIT 5;
```

**How to read it:** SELECT chooses the columns we want. FROM names the table. ORDER BY user_id sorts the rows from smallest ID to largest. LIMIT 5 stops after five rows.

**Actual result:**

| user_id | username | full_name | created_at |
| --- | --- | --- | --- |
| 1 | ayeshakhan1 | Ayesha Khan | 2024-01-06 09:00:00 |
| 2 | bilalkhan2 | Bilal Khan | 2024-01-11 09:00:00 |
| 3 | chenkhan3 | Chen Khan | 2024-01-16 09:00:00 |
| 4 | dianakhan4 | Diana Khan | 2024-01-21 09:00:00 |
| 5 | ethankhan5 | Ethan Khan | 2024-01-26 09:00:00 |

*5 row(s) returned.*


### Keyword search for repositories

**Question:** Search for repositories whose name contains cache or proxy (ignoring upper/lower case).

```sql
SELECT repo_id, name, visibility
FROM repositories
WHERE name ILIKE '%cache%'
   OR name ILIKE '%proxy%'
ORDER BY name;
```

**How to read it:** WHERE keeps only rows that match the condition. ILIKE is a case-insensitive text match. The % sign means 'any characters here', so '%cache%' means the word cache appears anywhere in the name. OR means either pattern is enough.

**Actual result:**

| repo_id | name | visibility |
| --- | --- | --- |
| 32 | cache-warmer | public |
| 34 | db-proxy | public |
| 2 | distributed-cache | public |
| 31 | edge-proxy | public |

*4 row(s) returned.*


### Adding a friendly column with CASE

**Question:** Show the first six repositories and translate the visibility value into an easy-to-read access note.

```sql
SELECT repo_id, name, visibility,
       CASE
           WHEN visibility = 'public' THEN 'Open to everyone'
           ELSE 'Private - limited access'
       END AS access_note
FROM repositories
ORDER BY repo_id
LIMIT 6;
```

**How to read it:** CASE works like IF/ELSE inside SQL. It checks each row and returns a different text value. AS access_note gives the new column a name. CASE does not change stored data; it only changes what the query displays.

**Actual result:**

| repo_id | name | visibility | access_note |
| --- | --- | --- | --- |
| 1 | git-db | public | Open to everyone |
| 2 | distributed-cache | public | Open to everyone |
| 3 | api-gateway | public | Open to everyone |
| 4 | web-console | public | Open to everyone |
| 5 | auth-service | private | Private - limited access |
| 6 | search-indexer | public | Open to everyone |

*6 row(s) returned.*


### Lesson 1 in one sentence

Use `SELECT` to choose columns, `FROM` to choose the table, `WHERE` to filter
rows, `CASE` to create friendly labels, and `ORDER BY ... LIMIT` to present the
first few rows nicely.

---

## Lesson 2 — JOIN: connecting tables

A JOIN matches rows from two tables using a shared column, usually a primary
key and a foreign key. Imagine two lists: one list has repositories with an
`owner_user_id`, and the other has users with a `user_id`. A JOIN lines them up
where the IDs match.

### Three join types you need to know

| Join | Simple explanation | What happens when there is no match? |
|---|---|---|
| `INNER JOIN` (or just `JOIN`) | Keep only matching pairs | The row is dropped |
| `LEFT JOIN` | Keep every row from the left table, plus matches | Left row still appears; right columns are `NULL` |
| Self join | Join a table to itself using two aliases | Used when one row points to another row in the same table |

`NULL` means "no value / unknown / not applicable". It is not zero and not an
empty string.

### Join repositories to their user owners

**Question:** Show the first five user-owned repositories together with the username of the user who owns each one.

```sql
SELECT r.repo_id, r.name AS repository, u.username AS owner
FROM repositories r
JOIN users u ON u.user_id = r.owner_user_id
ORDER BY r.repo_id
LIMIT 5;
```

**How to read it:** A JOIN connects rows from two tables using a matching condition. Here ON u.user_id = r.owner_user_id says: match a user row with a repository row when the user's ID equals the repository's owner ID. r and u are short aliases for the table names, so the query is easier to read.

**Actual result:**

| repo_id | repository | owner |
| --- | --- | --- |
| 1 | git-db | ayeshakhan1 |
| 2 | distributed-cache | bilalkhan2 |
| 3 | api-gateway | chenkhan3 |
| 4 | web-console | dianakhan4 |
| 5 | auth-service | ethankhan5 |

*5 row(s) returned.*


### A multi-table join with branches

**Question:** Show five active pull requests with their repository, author, source branch, and target branch.

```sql
SELECT p.pr_number,
       r.name AS repository,
       author.username AS author,
       src.name AS source_branch,
       tgt.name AS target_branch
FROM pull_requests p
JOIN repositories r ON r.repo_id = p.repo_id
JOIN users author ON author.user_id = p.author_id
JOIN branches src ON src.branch_id = p.source_branch_id
JOIN branches tgt ON tgt.branch_id = p.target_branch_id
WHERE p.status IN ('open', 'reviewed')
ORDER BY p.pr_id
LIMIT 5;
```

**How to read it:** The query follows several links: PR -> repository, PR -> author, PR -> source branch, and PR -> target branch. The branches table is used twice with different aliases: src for the source branch and tgt for the target branch. IN ('open', 'reviewed') keeps rows whose status is one of those two values.

**Actual result:**

| pr_number | repository | author | source_branch | target_branch |
| --- | --- | --- | --- | --- |
| 2 | git-db | gabrielkhan7 | develop | main |
| 1 | distributed-cache | khalidkhan11 | develop | main |
| 2 | distributed-cache | linakhan12 | develop | main |
| 1 | web-console | umakhan21 | develop | main |
| 2 | web-console | viktorkhan22 | develop | main |

*5 row(s) returned.*


### An outer join that keeps empty milestones

**Question:** For repository 1 (git-db), show every milestone and any issue attached to it. A milestone with no issue must still appear.

```sql
SELECT r.name AS repository,
       m.title AS milestone,
       i.issue_number,
       i.title AS issue_title
FROM milestones m
JOIN repositories r ON r.repo_id = m.repo_id
LEFT JOIN issues i
       ON i.milestone_id = m.milestone_id
      AND i.repo_id = m.repo_id
WHERE m.repo_id = 1
ORDER BY m.milestone_id;
```

**How to read it:** A normal (inner) JOIN would drop the v2.0 milestone because it has no matching issue. LEFT JOIN keeps every row from the left table (milestones) and puts NULLs in the issue columns when there is no match. That is why the v2.0 row still appears with empty issue fields.

**Actual result:**

| repository | milestone | issue_number | issue_title |
| --- | --- | --- | --- |
| git-db | v1.0 | 1 | Normalize issue label storage |
| git-db | v2.0 |  |  |

*2 row(s) returned.*


### LEFT JOIN shows missing owners clearly

**Question:** Show users 19 to 23 and the repository each one owns. If a user owns nothing, the repository column should be empty.

```sql
SELECT u.user_id, u.username, r.name AS owned_repository
FROM users u
LEFT JOIN repositories r ON r.owner_user_id = u.user_id
WHERE u.user_id BETWEEN 19 AND 23
ORDER BY u.user_id;
```

**How to read it:** Users 19 and 20 own repositories, so those columns are filled. Users 21, 22, and 23 do not own any repository, but they still appear because users is the left table of the LEFT JOIN. The empty value is NULL, which means 'unknown or not present'.

**Actual result:**

| user_id | username | owned_repository |
| --- | --- | --- |
| 19 | samikhan19 | docs-portal |
| 20 | tariqkhan20 | test-harness |
| 21 | umakhan21 |  |
| 22 | viktorkhan22 |  |
| 23 | wenkhan23 |  |

*5 row(s) returned.*


> **Very common mistake:** If you use `LEFT JOIN` and then put a condition on
> the right-hand table in the `WHERE` clause, you can accidentally remove the
> empty rows. Put conditions for the optional table in the `ON` clause instead.
> That is why the issue condition in the milestone example sits with `ON`, not
> with `WHERE`.

### Lesson 2 in one sentence

`JOIN` connects tables through keys; `LEFT JOIN` protects rows from the left
table even when no match exists on the right.

---

## Lesson 3 — GROUP BY, HAVING, and aggregate functions

Sometimes we do not want every row. We want a summary: *how many? what is the
total? what is the average?*

**Aggregate functions** take many rows and produce one number:

| Function | Question it answers |
|---|---|
| `COUNT(*)` | How many rows are in this group? |
| `COUNT(column)` | How many non-NULL values are in this column? |
| `SUM(column)` | What is the total? |
| `AVG(column)` | What is the average? |
| `MIN(column)` / `MAX(column)` | Smallest / largest value? |
| `string_agg(column, ', ')` | Join text values into one string |

**Grouping** works like sorting cards into piles:

1. `WHERE` removes rows you do not want **before** making piles.
2. `GROUP BY` makes piles (groups) where all rows share the same group value.
3. Aggregate functions calculate one answer per pile.
4. `HAVING` removes whole piles that do not meet a condition.

> **WHERE vs HAVING:** `WHERE` filters single rows before grouping. `HAVING`
> filters groups after aggregation. If the condition contains `COUNT`, `SUM`,
> or `AVG`, it usually belongs in `HAVING`.

### Count repositories per visibility

**Question:** Count how many repositories are public and how many are private.

```sql
SELECT visibility, COUNT(*) AS repository_count
FROM repositories
GROUP BY visibility
ORDER BY visibility;
```

**How to read it:** GROUP BY puts rows with the same visibility into one group: public in one group, private in another. COUNT(*) counts how many rows are in each group. So we get two summary rows instead of 40 raw rows.

**Actual result:**

| visibility | repository_count |
| --- | --- |
| private | 8 |
| public | 32 |

*2 row(s) returned.*


### HAVING filters groups

**Question:** Find users who have authored at least 15 commits, showing their username and commit count.

```sql
SELECT u.username, COUNT(*) AS commit_count
FROM commits c
JOIN users u ON u.user_id = c.author_id
GROUP BY u.user_id, u.username
HAVING COUNT(*) >= 15
ORDER BY commit_count DESC, u.username;
```

**How to read it:** Rows are grouped by author, and COUNT(*) counts each author's commits. WHERE filters individual rows before grouping; HAVING filters whole groups after grouping. We want authors whose group total is at least 15, so we use HAVING.

**Actual result:**

| username | commit_count |
| --- | --- |
| priyakhan16 | 15 |
| quentinkhan17 | 15 |
| raniakhan18 | 15 |
| samikhan19 | 15 |
| tariqkhan20 | 15 |
| umakhan21 | 15 |
| viktorkhan22 | 15 |
| wenkhan23 | 15 |

*8 row(s) returned.*


### Counting a condition with CASE inside SUM

**Question:** Show five repositories that have at least one closed issue, with total issues and closed issues.

```sql
SELECT r.name AS repository,
       COUNT(i.issue_id) AS total_issues,
       SUM(CASE WHEN i.state = 'closed' THEN 1 ELSE 0 END) AS closed_issues
FROM repositories r
JOIN issues i ON i.repo_id = r.repo_id
GROUP BY r.repo_id, r.name
HAVING SUM(CASE WHEN i.state = 'closed' THEN 1 ELSE 0 END) > 0
ORDER BY r.repo_id
LIMIT 5;
```

**How to read it:** For every issue, CASE gives 1 if it is closed and 0 otherwise. SUM then adds those 1s and 0s, giving the number of closed issues in the group. HAVING > 0 removes repositories with no closed issue.

**Actual result:**

| repository | total_issues | closed_issues |
| --- | --- | --- |
| api-gateway | 2 | 1 |
| auth-service | 2 | 1 |
| storage-engine | 2 | 1 |
| schema-migrator | 2 | 1 |
| container-runtime | 1 | 1 |

*5 row(s) returned.*


### Putting many labels into one string

**Question:** For the two issues in repository 1, show each issue's labels on one line separated by commas.

```sql
SELECT i.issue_number,
       i.title,
       string_agg(l.name, ', ' ORDER BY l.name) AS labels
FROM issues i
JOIN issue_labels il ON il.issue_id = i.issue_id
JOIN labels l ON l.label_id = il.label_id
WHERE i.repo_id = 1
GROUP BY i.issue_id, i.issue_number, i.title
ORDER BY i.issue_number;
```

**How to read it:** One issue can have many labels, so after joining we have several rows for the same issue. GROUP BY brings them back to one row per issue. string_agg joins the label names with a comma and space instead of making extra rows.

**Actual result:**

| issue_number | title | labels |
| --- | --- | --- |
| 1 | Normalize issue label storage | bug, enhancement |
| 2 | Improve error message for missing configuration | bug, enhancement |

*2 row(s) returned.*


> **Tip:** In PostgreSQL, `COUNT(*) FILTER (WHERE condition)` is a neat
> shortcut for counting only rows that satisfy a condition. The Phase 7
> reporting view uses it. The `SUM(CASE ... END)` style shown above works in
> almost every database and is easy to understand.

### Lesson 3 in one sentence

`GROUP BY` turns many rows into piles, aggregates summarise each pile, and
`HAVING` keeps only the piles you want.

---

## Lesson 4 — Subqueries: a question inside a question

A **subquery** is a query nested inside another query. There are two main
flavours:

- **Non-correlated subquery:** the inner query is independent of the outer
  query. It runs once and gives one value or one list.
- **Correlated subquery:** the inner query uses a value from the current outer
  row. The database effectively runs it once for every outer row.

### Where can a subquery appear?

| Place | Example use |
|---|---|
| `FROM ( ... ) AS alias` | Treat a query result as a temporary table |
| `WHERE column > ( ... )` | Compare against one value from a subquery |
| `WHERE column IN ( ... )` | Check whether a value is in a list |
| `WHERE EXISTS ( ... )` | Check whether any matching row exists |
| `SELECT ( ... ) AS column` | Add a single calculated value as a column |

### A subquery that runs once

**Question:** Find the average number of comments per issue, rounded to two decimals.

```sql
SELECT ROUND(AVG(comment_count), 2) AS avg_comments_per_issue
FROM (
    SELECT COUNT(*) AS comment_count
    FROM comments
    WHERE issue_id IS NOT NULL
    GROUP BY issue_id
) AS per_issue;
```

**How to read it:** The inner query (inside FROM) counts comments for each issue. The outer query treats that result like a small temporary table and calculates the average of the counts. This subquery does not depend on the outer query, so it is called non-correlated.

**Actual result:**

| avg_comments_per_issue |
| --- |
| 2.48 |

*1 row(s) returned.*


### Compare rows with a subquery in HAVING

**Question:** Show five issues that have more comments than the average issue.

```sql
SELECT i.issue_id, i.title,
       COUNT(c.comment_id) AS comment_count
FROM issues i
JOIN comments c ON c.issue_id = i.issue_id
GROUP BY i.issue_id, i.title
HAVING COUNT(c.comment_id) > (
    SELECT AVG(cnt)
    FROM (
        SELECT COUNT(*) AS cnt
        FROM comments
        WHERE issue_id IS NOT NULL
        GROUP BY issue_id
    ) AS per_issue
)
ORDER BY i.issue_id
LIMIT 5;
```

**How to read it:** The subquery inside HAVING calculates one number: the average comment count (2.48). Then every issue group is compared with that number. Only groups with more comments than the average survive. The subquery is independent of the current issue row.

**Actual result:**

| issue_id | title | comment_count |
| --- | --- | --- |
| 4 | Document the deployment workflow | 3 |
| 8 | Fix broken link in contributor guide | 3 |
| 12 | Improve error message for missing configuration | 3 |
| 16 | Support multiple reviewers per pull request | 3 |
| 20 | Add regression test for closed milestones | 3 |

*5 row(s) returned.*


### A correlated scalar subquery

**Question:** For five repositories, show the latest commit timestamp using a subquery that looks at that repository's commits.

```sql
SELECT r.repo_id, r.name AS repository,
       (SELECT MAX(c.committed_at)
        FROM commits c
        WHERE c.repo_id = r.repo_id) AS latest_commit
FROM repositories r
ORDER BY r.repo_id
LIMIT 5;
```

**How to read it:** The inner query mentions r.repo_id from the outer query. That makes it correlated: for each repository row, the database runs the inner query again with that repository's ID. The subquery returns one value (the newest timestamp), which becomes a column in the result.

**Actual result:**

| repo_id | repository | latest_commit |
| --- | --- | --- |
| 1 | git-db | 2024-05-10 02:00:00 |
| 2 | distributed-cache | 2024-05-15 02:00:00 |
| 3 | api-gateway | 2024-05-20 02:00:00 |
| 4 | web-console | 2024-05-25 02:00:00 |
| 5 | auth-service | 2024-05-30 02:00:00 |

*5 row(s) returned.*


### A correlated EXISTS subquery

**Question:** Show five repositories that have at least one open issue.

```sql
SELECT r.repo_id, r.name AS repository
FROM repositories r
WHERE EXISTS (
    SELECT 1
    FROM issues i
    WHERE i.repo_id = r.repo_id
      AND i.state = 'open'
)
ORDER BY r.repo_id
LIMIT 5;
```

**How to read it:** EXISTS asks a yes/no question: does the inner query find at least one row for this repository? It does not matter what columns the inner query selects, so SELECT 1 is a common shortcut. It is correlated because the inner query checks i.repo_id = r.repo_id for each outer row.

**Actual result:**

| repo_id | repository |
| --- | --- |
| 1 | git-db |
| 2 | distributed-cache |
| 3 | api-gateway |
| 4 | web-console |
| 5 | auth-service |

*5 row(s) returned.*


> **Tip:** `EXISTS` only cares whether at least one row exists, so it can stop
> early. It is often faster and safer than `IN` when the subquery might contain
> `NULL` values.

### Lesson 4 in one sentence

A subquery answers a smaller question first; a correlated subquery answers a
smaller question separately for each row of the outer query.

---

## Lesson 5 — CTEs and recursive CTEs

### Normal CTE: a nickname for a query

`WITH name AS ( query )` creates a **common table expression** (CTE). It is
like saying: *"First calculate this result and call it `repo_stars`; then use
it in the main query."* It makes long queries easier to read and organise.

### A CTE gives a subquery a name

**Question:** Use a CTE to count stars per repository, then show repositories with exactly 6 stars.

```sql
WITH repo_stars AS (
    SELECT r.repo_id, r.name AS repository, COUNT(s.user_id) AS star_count
    FROM repositories r
    LEFT JOIN stars s ON s.repo_id = r.repo_id
    GROUP BY r.repo_id, r.name
)
SELECT repository, star_count
FROM repo_stars
WHERE star_count = 6
ORDER BY repo_id
LIMIT 5;
```

**How to read it:** WITH starts a common table expression (CTE). Think of it as giving a temporary result a name: repo_stars. After the closing parenthesis, the main query can use repo_stars like a table. This makes a long query easier to read and lets us reuse the same summary.

**Actual result:**

| repository | star_count |
| --- | --- |
| storage-engine | 6 |
| query-planner | 6 |
| schema-migrator | 6 |
| container-runtime | 6 |
| packet-analyzer | 6 |

*5 row(s) returned.*


### Recursive CTE: following a chain of parent links

The `teams` table has a column `parent_team_id` that points to another team in
the **same table**. This creates a tree: `platform` is the parent, and
`frontend` and `security` are children. A recursive CTE walks down that tree.

Read the query in three pieces:

1. **Anchor query** — find the starting rows: teams with `parent_team_id IS NULL`
   (top-level teams). Give them `level = 1` and `path = team name`.
2. **Recursive query** — join child teams to the rows already found, increase
   `level` by 1, and append `' > ' || child.name` to the path.
3. **`UNION ALL`** — keep adding the new child rows to the result. The database
   repeats step 2 until no new children are found.

### Recursive CTE: walking a team hierarchy

**Question:** Show the team hierarchy inside organization 1 (OpenForge Labs), starting from the top-level team and listing each sub-team below it.

```sql
WITH RECURSIVE team_tree AS (
    SELECT t.team_id, t.org_id, t.name, t.parent_team_id,
           1 AS level, t.name::text AS path
    FROM teams t
    WHERE t.parent_team_id IS NULL

    UNION ALL

    SELECT c.team_id, c.org_id, c.name, c.parent_team_id,
           p.level + 1, p.path || ' > ' || c.name
    FROM teams c
    JOIN team_tree p
      ON c.parent_team_id = p.team_id
     AND c.org_id = p.org_id
)
SELECT level, path
FROM team_tree
WHERE org_id = 1
ORDER BY level, path;
```

**How to read it:** A recursive CTE is used when a table points to itself, like teams.parent_team_id pointing to another team's team_id. Step 1 (the anchor query) finds top-level teams where parent_team_id is NULL. Step 2 joins child teams to the rows already in team_tree. UNION ALL adds the children to the result. The database repeats Step 2 until no new child rows are found.

**Actual result:**

| level | path |
| --- | --- |
| 1 | platform |
| 2 | platform > frontend |
| 2 | platform > security |

*3 row(s) returned.*


> **Why `UNION ALL`?** The anchor row and the recursive rows are different
> teams, so we want to keep them all. `UNION ALL` also avoids the cost of
> duplicate checking. The rule that a team cannot be its own ancestor keeps
> this recursion safe.

### Lesson 5 in one sentence

A CTE names a temporary query result; a recursive CTE uses that name repeatedly
to walk through a parent-child hierarchy.

---

## Lesson 6 — Window functions

A window function is like a report card that keeps every row visible while
also showing information about related rows. Compare:

- `GROUP BY` **collapses** many rows into one summary row.
- A window function **keeps all rows** and adds a calculated column to each row.

The special word is `OVER (...)`. It describes the "window" of rows the
function should look at.

| Function | What it does |
|---|---|
| `RANK() OVER (ORDER BY ...)` | Gives a rank; ties share the same rank |
| `ROW_NUMBER() OVER (ORDER BY ...)` | Gives 1, 2, 3... even for ties |
| `DENSE_RANK() OVER (ORDER BY ...)` | Like RANK, but no gaps after ties |
| `SUM(x) OVER ()` | Total of `x` across all rows |
| `SUM(x) OVER (PARTITION BY group)` | Total within each group |
| `PARTITION BY` | Splits rows into separate windows before calculating |

### Ranking rows with a window function

**Question:** Rank repositories by star count and show each repository's percentage of all stars. Show the top eight rows.

```sql
WITH repo_stars AS (
    SELECT r.repo_id, r.name AS repository, COUNT(s.user_id) AS star_count
    FROM repositories r
    LEFT JOIN stars s ON s.repo_id = r.repo_id
    GROUP BY r.repo_id, r.name
)
SELECT repository,
       star_count,
       RANK() OVER (ORDER BY star_count DESC) AS star_rank,
       ROUND(star_count * 100.0 / SUM(star_count) OVER (), 1) AS pct_of_all_stars
FROM repo_stars
ORDER BY star_count DESC, repo_id
LIMIT 8;
```

**How to read it:** A window function calculates across rows while keeping every row. RANK() OVER (ORDER BY star_count DESC) numbers the rows from highest star count to lowest. Tied values get the same rank; that is why several rows have rank 1. SUM(star_count) OVER () adds up star_count across the entire result, so each row can divide its stars by the total.

**Actual result:**

| repository | star_count | star_rank | pct_of_all_stars |
| --- | --- | --- | --- |
| storage-engine | 6 | 1 | 3.0 |
| query-planner | 6 | 1 | 3.0 |
| schema-migrator | 6 | 1 | 3.0 |
| container-runtime | 6 | 1 | 3.0 |
| packet-analyzer | 6 | 1 | 3.0 |
| static-site | 6 | 1 | 3.0 |
| data-connector | 6 | 1 | 3.0 |
| code-reviewer | 6 | 1 | 3.0 |

*8 row(s) returned.*


### PARTITION BY creates separate windows

**Question:** Rank repositories by stars inside each visibility group (public vs private). Show the first six rows.

```sql
SELECT r.name AS repository,
       r.visibility,
       COUNT(s.user_id) AS star_count,
       RANK() OVER (
           PARTITION BY r.visibility
           ORDER BY COUNT(s.user_id) DESC
       ) AS rank_in_visibility
FROM repositories r
LEFT JOIN stars s ON s.repo_id = r.repo_id
GROUP BY r.repo_id, r.name, r.visibility
ORDER BY r.visibility, rank_in_visibility, r.repo_id
LIMIT 6;
```

**How to read it:** PARTITION BY divides the rows into separate windows before ranking: one window for public repositories and one for private repositories. Public rank 1 is the top public repository, and private rank 1 is the top private repository. This is different from GROUP BY because no rows are merged or removed.

**Actual result:**

| repository | visibility | star_count | rank_in_visibility |
| --- | --- | --- | --- |
| schema-migrator | private | 6 | 1 |
| container-runtime | private | 6 | 1 |
| auth-service | private | 5 | 3 |
| test-harness | private | 5 | 3 |
| message-queue | private | 5 | 3 |
| deploy-bot | private | 5 | 3 |

*6 row(s) returned.*


> **Simple memory trick:** `GROUP BY` says *"give me one row per group"*.
> `PARTITION BY` inside `OVER` says *"calculate this for each row, but restart
> the calculation for each group."*

### Lesson 6 in one sentence

Window functions calculate ranks and totals across rows without merging the
rows away.

---

## Lesson 7 — Set operations: stacking result tables

Set operations combine two separate SELECT results vertically. They obey two
rules:

1. Both queries must return the **same number of columns**.
2. The columns must have **compatible data types** in the same order.

| Operation | Plain-English meaning | Duplicates? |
|---|---|---|
| `UNION` | Combine both results | Removed |
| `UNION ALL` | Combine both results | Kept (usually faster) |
| `INTERSECT` | Keep only rows that appear in both results | Removed |
| `EXCEPT` | Keep rows in the first result that are not in the second | Removed |

`ORDER BY` and `LIMIT` written after the set operation apply to the final
combined result.

### UNION combines two result sets

**Question:** Combine open issues and active pull requests into one recent-work list. Show the six newest items.

```sql
(SELECT 'issue' AS item_type,
        r.name AS repository,
        i.issue_number AS number,
        i.title,
        i.created_at
 FROM issues i
 JOIN repositories r ON r.repo_id = i.repo_id
 WHERE i.state = 'open')

UNION

(SELECT 'pull_request',
        r.name,
        p.pr_number,
        p.title,
        p.created_at
 FROM pull_requests p
 JOIN repositories r ON r.repo_id = p.repo_id
 WHERE p.status IN ('open', 'reviewed'))

ORDER BY created_at DESC
LIMIT 6;
```

**How to read it:** Both halves return five columns with compatible types. UNION stacks the rows and removes exact duplicates. The ORDER BY and LIMIT at the end work on the combined result. Use UNION ALL if you want to keep duplicates and avoid the extra duplicate-removal work.

**Actual result:**

| item_type | repository | number | title | created_at |
| --- | --- | --- | --- | --- |
| issue | image-resizer | 1 | Expose notification preferences in the API | 2024-10-26 09:00:00 |
| issue | recommendation-engine | 1 | Fix broken link in contributor guide | 2024-10-23 09:00:00 |
| issue | billing-api | 1 | Add validation for repository visibility | 2024-10-20 09:00:00 |
| issue | audit-log | 1 | Support multiple reviewers per pull request | 2024-10-17 09:00:00 |
| issue | db-proxy | 1 | Document the deployment workflow | 2024-10-11 09:00:00 |
| issue | trace-collector | 1 | Add pagination to the search endpoint | 2024-10-08 09:00:00 |

*6 row(s) returned.*


### EXCEPT subtracts one result from another

**Question:** Show six users who are organization members but do not own any repository.

```sql
SELECT u.username
FROM users u
JOIN organization_members om ON om.user_id = u.user_id

EXCEPT

SELECT u.username
FROM users u
JOIN repositories r ON r.owner_user_id = u.user_id

ORDER BY username
LIMIT 6;
```

**How to read it:** The first SELECT returns all organization members. The second SELECT returns all repository owners. EXCEPT keeps only rows that appear in the first result and not in the second. So the answer is organization members who are not repository owners.

**Actual result:**

| username |
| --- |
| ayeshaahmed26 |
| bilalahmed27 |
| chenahmed28 |
| dianaahmed29 |
| ethanahmed30 |
| fatimaahmed31 |

*6 row(s) returned.*


> **Quick INTERSECT example:** if you wrote the first query of the EXCEPT
> example and replaced `EXCEPT` with `INTERSECT`, you would get users who are
> organization members **and** also own a repository.

### Lesson 7 in one sentence

`UNION` stacks results, `INTERSECT` keeps common rows, and `EXCEPT` subtracts
one result from another.

---

## Lesson 8 — Views: saved queries with a name

A **view** is a saved query that behaves like a table. It does not usually copy
or store the data. Every time you query the view, PostgreSQL runs its stored
query and returns fresh results.

Why use views?

- **Security / access restriction:** hide rows and columns that some users
  should not see.
- **Reporting:** package a complicated summary query so reports become short.
- **Consistency:** every application uses the same trusted definition.
- **Simpler code:** applications select from a clean view instead of repeating
  five joins everywhere.

```sql
CREATE OR REPLACE VIEW view_name AS
SELECT columns
FROM tables
WHERE conditions;
```

After creating a view, you can query it just like a table:

```sql
SELECT * FROM view_name;
```

### V1 — Security / access-restriction view

`v_public_repository_catalog` exposes only **public** repositories and only
safe display columns. Private repositories are hidden by the WHERE clause, and
sensitive columns such as emails or internal owner IDs are not selected at all.

### Querying the security view

**Question:** Use the public repository catalog view to show six public repositories.

```sql
SELECT repo_id, repository, owner_name, owner_type, created_at
FROM v_public_repository_catalog
ORDER BY repo_id
LIMIT 6;
```

**How to read it:** The view v_public_repository_catalog already filters WHERE visibility = 'public' and selects only safe columns. We can query it like a table. Notice repo_id 5 is missing from the early rows because auth-service is private. The view protects applications from accidentally showing private repositories or sensitive columns.

**Actual result:**

| repo_id | repository | owner_name | owner_type | created_at |
| --- | --- | --- | --- | --- |
| 1 | git-db | ayeshakhan1 | user | 2024-04-04 09:00:00 |
| 2 | distributed-cache | bilalkhan2 | user | 2024-04-07 09:00:00 |
| 3 | api-gateway | chenkhan3 | user | 2024-04-10 09:00:00 |
| 4 | web-console | dianakhan4 | user | 2024-04-13 09:00:00 |
| 6 | search-indexer | fatimakhan6 | user | 2024-04-19 09:00:00 |
| 7 | metrics-agent | gabrielkhan7 | user | 2024-04-22 09:00:00 |

*6 row(s) returned.*


### V2 — Reporting view

`v_repository_activity_report` combines commit, issue, pull-request, star, and
release totals into one row per repository. Inside the view, separate CTEs
calculate each summary first and then LEFT JOIN them to `repositories` so every
repository appears, even if it has zero activity.

### Querying the reporting view

**Question:** Use the reporting view to show five repositories with the most stars and their issue/PR totals.

```sql
SELECT repository, visibility, commits, issues, open_issues,
       pull_requests, merged_prs, stars
FROM v_repository_activity_report
ORDER BY stars DESC, repo_id
LIMIT 5;
```

**How to read it:** The reporting view already did the hard work: it combined commit counts, issue counts, pull-request counts, stars, and releases into one row per repository. Now a report is just a short SELECT. If the underlying data changes, the next query on the view shows the updated numbers automatically.

**Actual result:**

| repository | visibility | commits | issues | open_issues | pull_requests | merged_prs | stars |
| --- | --- | --- | --- | --- | --- | --- | --- |
| storage-engine | public | 15 | 2 | 1 | 1 | 0 | 6 |
| query-planner | public | 15 | 2 | 2 | 1 | 0 | 6 |
| schema-migrator | private | 15 | 2 | 1 | 1 | 1 | 6 |
| container-runtime | private | 15 | 1 | 0 | 1 | 1 | 6 |
| packet-analyzer | public | 15 | 1 | 1 | 1 | 0 | 6 |

*5 row(s) returned.*


### V3 — Operational view

`v_open_issue_triage` lists only open issues and combines labels and assignees
into readable comma-separated strings. A helper application can show a triage
page with a single simple SELECT.

### Querying the operational view

**Question:** Use the open-issue triage view to show four open issues with their labels and assignees.

```sql
SELECT repository, issue_number, title, labels, assignees
FROM v_open_issue_triage
ORDER BY repository, issue_number
LIMIT 4;
```

**How to read it:** The operational view returns only open issues and already combines labels and assignees into readable strings. This is useful for a triage page that wants one clean row per open issue without repeating complex joins in application code.

**Actual result:**

| repository | issue_number | title | labels | assignees |
| --- | --- | --- | --- | --- |
| analytics-core | 1 | Expose notification preferences in the API | bug, enhancement | fatimaahmed31, yarakhan24 |
| api-gateway | 2 | Support multiple reviewers per pull request | bug, enhancement | gabrielahmed32, zainkhan25 |
| audit-log | 1 | Support multiple reviewers per pull request | bug, enhancement | bilalkhan2, tariqahmed45 |
| auth-service | 1 | Expose notification preferences in the API | bug, enhancement | ibrahimahmed34, priyaahmed41 |

*4 row(s) returned.*


> **Important:** A view is not a magic permission bypass. It controls what the
> query exposes, but database users still need permission to select from the
> view. Also, some complex views are not automatically updatable; use them
> mainly for reading and reporting.

### Lesson 8 in one sentence

A view gives a long query a reusable name, and it is a natural place to enforce
security filters and standard reporting definitions.

---

## Quick cheat sheet

```sql
-- Pick rows and columns
SELECT column1, column2
FROM table_name
WHERE condition
ORDER BY column1 DESC
LIMIT 10;

-- Join tables
SELECT a.col, b.col
FROM table_a a
JOIN table_b b ON b.a_id = a.id;

-- Keep all rows from the left table
SELECT a.col, b.col
FROM table_a a
LEFT JOIN table_b b ON b.a_id = a.id;

-- Summarise groups
SELECT group_col, COUNT(*) AS total, SUM(amount) AS total_amount
FROM table_name
GROUP BY group_col
HAVING COUNT(*) > 3;

-- Subquery
SELECT *
FROM table_name
WHERE id IN (SELECT id FROM other_table WHERE condition);

-- Correlated EXISTS
SELECT *
FROM table_a a
WHERE EXISTS (
    SELECT 1 FROM table_b b
    WHERE b.a_id = a.id AND b.flag = TRUE
);

-- CTE
WITH summary AS (
    SELECT group_col, COUNT(*) AS cnt
    FROM table_name
    GROUP BY group_col
)
SELECT * FROM summary WHERE cnt > 5;

-- Window function
SELECT name, score,
       RANK() OVER (ORDER BY score DESC) AS rank
FROM scores;

-- Set operations
SELECT col FROM table_a
UNION
SELECT col FROM table_b;

-- View
CREATE OR REPLACE VIEW my_view AS
SELECT col1, col2 FROM table_name WHERE condition;
```

### Keys and NULL reminders

| Idea | Reminder |
|---|---|
| Primary key | Unique identifier of a row |
| Foreign key | A column pointing to another table's primary key |
| `NULL` | Missing/unknown value; test it with `IS NULL` or `IS NOT NULL` |
| Counting NULLs | `COUNT(*)` counts rows; `COUNT(column)` ignores NULLs in that column |
| Text pattern | `LIKE` / `ILIKE` use `%` for any characters and `_` for one character |
| Aliases | Short table aliases (`r`, `u`) and column aliases (`AS owner`) make queries readable |

---

## Common mistakes to avoid

1. **Forgetting the `ON` condition on a JOIN.** This creates a huge Cartesian
   product (every row paired with every row) instead of a meaningful join.
2. **Filtering an outer join in `WHERE`.** Put conditions on the optional
   right-hand table in the `ON` clause if you want to keep unmatched left rows.
3. **Using `WHERE` with `COUNT` or `SUM`.** Aggregate conditions belong in
   `HAVING`.
4. **Choosing a column that is not grouped.** Every selected column that is not
   inside an aggregate function should normally appear in `GROUP BY`.
5. **Confusing `=` with `LIKE`/`ILIKE`.** `=` compares exact values; `ILIKE`
   supports patterns and ignores case.
6. **Using `= NULL`.** SQL uses `IS NULL` and `IS NOT NULL` instead.
7. **Mismatched columns in a set operation.** Both SELECTs in a `UNION` or
   `EXCEPT` must have the same number of columns in the same compatible order.
8. **Using `UNION` when `UNION ALL` is intended.** `UNION` removes duplicates
   and does extra work; use `UNION ALL` when duplicates are fine.
9. **Forgetting that a recursive CTE needs a stopping condition.** Ours stops
   because the parent chain ends at top-level teams.

---

## Practice questions

Try these yourself. Suggested answers are listed at the end.

1. Show all public repositories created on or after `2024-06-01`, sorted by
   creation date.
2. Count how many repositories each organization owns. Show organization name
   and repository count, highest count first.
3. Show the issue number, title, and repository name for issues that have the
   label `bug`. (Join `issues`, `issue_labels`, `labels`, and `repositories`.)
4. Find users who have authored more than 12 commits. Show username and commit
   count.
5. Write a view `v_public_user_profiles` that exposes `user_id`, `username`,
   `full_name`, `bio`, and `created_at` from `users`, but does **not** expose
   `email`.

### Suggested answers

```sql
-- 1
SELECT repo_id, name, created_at
FROM repositories
WHERE visibility = 'public'
  AND created_at >= TIMESTAMP '2024-06-01 00:00:00'
ORDER BY created_at;
```

```sql
-- 2
SELECT o.org_name, COUNT(r.repo_id) AS repository_count
FROM organizations o
LEFT JOIN repositories r ON r.owner_org_id = o.org_id
GROUP BY o.org_id, o.org_name
ORDER BY repository_count DESC, o.org_name;
```

```sql
-- 3
SELECT i.issue_number, i.title, r.name AS repository
FROM issues i
JOIN repositories r ON r.repo_id = i.repo_id
JOIN issue_labels il ON il.issue_id = i.issue_id
JOIN labels l ON l.label_id = il.label_id
WHERE l.name = 'bug'
ORDER BY r.repo_id, i.issue_number;
```

```sql
-- 4
SELECT u.username, COUNT(*) AS commit_count
FROM commits c
JOIN users u ON u.user_id = c.author_id
GROUP BY u.user_id, u.username
HAVING COUNT(*) > 12
ORDER BY commit_count DESC, u.username;
```

```sql
-- 5
CREATE OR REPLACE VIEW v_public_user_profiles AS
SELECT user_id, username, full_name, bio, created_at
FROM users;
```

---

## Final checklist for Phase 7

- ☐ I can read a query from `SELECT` down to `LIMIT` and explain each clause.
- ☐ I can join two or more tables and choose `JOIN` vs `LEFT JOIN`.
- ☐ I know when to use `WHERE` and when to use `HAVING`.
- ☐ I can explain the difference between a normal subquery and a correlated
      subquery.
- ☐ I can explain a CTE and how a recursive CTE follows the team hierarchy.
- ☐ I understand `RANK() OVER (...)` and `SUM(...) OVER (...)`.
- ☐ I know the difference between `UNION`, `UNION ALL`, `INTERSECT`, and
      `EXCEPT`.
- ☐ I can explain why the three views are useful for security, reporting,
      and operations.

You are ready to explain Phase 7 confidently. Well done!
