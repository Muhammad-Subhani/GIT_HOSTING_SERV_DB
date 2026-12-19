# Phase 7 — Queries and Views

**Project:** Git Hosting Service DBMS  
**Phase:** 7 — Domain queries and views  
**Target DBMS:** PostgreSQL 15 or newer  
**Schema source:** `Phase-6/schema.sql`  
**Sample data source:** `Phase-6/sample_data.sql`

---

## Scope of this submission

This document contains **20 SQL queries** that answer real questions about the
Git hosting database, followed by **3 views** (one security/access-restriction
view, one reporting view, and one operational view). Every query was executed
against the Phase 6 schema and sample data in PostgreSQL, and the sample
results shown below are actual outputs.

> Note: The indexing/`EXPLAIN` portion of the original phase instructions is
> intentionally not included in this submission.

### How to run

```bash
psql -U postgres -d githost -f Phase-6/schema.sql
psql -U postgres -d githost -f Phase-6/sample_data.sql
psql -U postgres -d githost -f Phase-7/queries_and_views.sql
```

### Query coverage map

| Requirement | Queries | Notes |
|---|---|---|
| 5 multi-table JOIN queries (at least one outer join) | Q1–Q5 | Q1 and Q4 use LEFT (outer) joins; all five join 3+ tables |
| 3 queries using GROUP BY and HAVING | Q6–Q8 | Filters grouped results with HAVING |
| 3 queries with subqueries (at least one correlated) | Q9–Q11 | Q9 non-correlated; Q10 and Q11 correlated |
| 2 queries using window functions or CTEs | Q12–Q13 | Q12 recursive CTE for the team hierarchy; Q13 window functions |
| 2 queries using set operations | Q14–Q15 | Q14 UNION; Q15 EXCEPT |
| Additional real domain queries | Q16–Q20 | String aggregation, search, CASE/COALESCE, reporting |
| 3 views | V1–V3 | Security, reporting, and operational views |

### Database tables used

The queries use the Phase 6 tables: `users`, `organizations`,
`organization_members`, `teams`, `team_members`, `repositories`,
`repository_collaborators`, `team_repositories`, `branches`, `commits`,
`tags`, `releases`, `release_assets`, `milestones`, `labels`, `issues`,
`pull_requests`, `issue_assignees`, `issue_labels`, `pull_request_assignees`,
`review_requests`, `pull_request_labels`, `pull_request_commits`,
`pull_request_issues`, `reviews`, `comments`, `notifications`, `follows`,
`stars`, and `watches`. Table and column definitions are in
`Phase-6/data_dictionary.md`.

---


## Multi-table JOINs

### Q1. Repository ownership overview

**Type:** Outer join  
**Question:** Show every repository with the name of its owner (a user or an organization), its visibility, and its creation date. Include all repositories, whether owned by a user or an organization.

**SQL:**

```sql
SELECT r.repo_id,
       r.name AS repository,
       COALESCE(u.username, o.org_name) AS owner_name,
       CASE WHEN u.user_id IS NOT NULL THEN 'user' ELSE 'organization' END AS owner_type,
       r.visibility,
       r.created_at::date AS created_on
FROM repositories r
LEFT JOIN users u ON u.user_id = r.owner_user_id
LEFT JOIN organizations o ON o.org_id = r.owner_org_id
ORDER BY r.repo_id;
```

**How it works:** A repository is owned by either a user or an organization. The two LEFT JOINs try both links, and COALESCE picks whichever owner name is not NULL. Because LEFT JOIN is used, a repository is never lost if one side has no match.

**Sample result:**

| repo_id | repository | owner_name | owner_type | visibility | created_on |
| --- | --- | --- | --- | --- | --- |
| 1 | git-db | ayeshakhan1 | user | public | 2024-04-04 |
| 2 | distributed-cache | bilalkhan2 | user | public | 2024-04-07 |
| 3 | api-gateway | chenkhan3 | user | public | 2024-04-10 |
| 4 | web-console | dianakhan4 | user | public | 2024-04-13 |
| 5 | auth-service | ethankhan5 | user | private | 2024-04-16 |
| 6 | search-indexer | fatimakhan6 | user | public | 2024-04-19 |
| 7 | metrics-agent | gabrielkhan7 | user | public | 2024-04-22 |
| 8 | storage-engine | hanakhan8 | user | public | 2024-04-25 |
| 9 | query-planner | ibrahimkhan9 | user | public | 2024-04-28 |
| 10 | schema-migrator | juliakhan10 | user | private | 2024-05-01 |

*Showing the first 10 of 40 rows.*


---

### Q2. Merged pull requests with author and merger

**Type:** 4-table join  
**Question:** List every merged pull request with its repository, number, title, author, the user who merged it, the merge strategy, and the merge date.

**SQL:**

```sql
SELECT p.pr_id,
       r.name AS repository,
       p.pr_number,
       p.title,
       author.username AS author,
       merger.username AS merged_by,
       p.merge_way,
       p.merged_at::date AS merged_on
FROM pull_requests p
JOIN repositories r ON r.repo_id = p.repo_id
JOIN users author ON author.user_id = p.author_id
JOIN users merger ON merger.user_id = p.merged_by
WHERE p.status = 'merged'
ORDER BY p.pr_id;
```

**How it works:** This joins four tables: pull_requests, repositories, and users twice. The users table is joined twice with different aliases (author and merger), because the PR author and the merging user are two different people.

**Sample result:**

| pr_id | repository | pr_number | title | author | merged_by | merge_way | merged_on |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 5 | api-gateway | 1 | Add indexes for notification lookup | priyakhan16 | bilalahmed27 | rebase | 2024-07-13 |
| 10 | auth-service | 2 | Improve access-control query | bilalahmed27 | tariqahmed45 | squash | 2024-07-23 |
| 15 | schema-migrator | 1 | Validate same-repository branches | ayeshakhan1 | omarahmed40 | merge | 2024-08-02 |
| 20 | container-runtime | 1 | Fix merge status transition | ayeshaahmed26 | juliaahmed35 | rebase | 2024-08-12 |
| 25 | test-harness | 1 | Add schema migration for labels | ayeshakhan1 | ethanahmed30 | squash | 2024-08-22 |
| 30 | message-queue | 1 | Document the release workflow | ayeshaahmed26 | zainkhan25 | merge | 2024-09-01 |
| 35 | deploy-bot | 1 | Support pagination in review listing | ayeshakhan1 | tariqkhan20 | rebase | 2024-09-11 |
| 40 | notification-hub | 1 | Add tests for comment targets | ayeshaahmed26 | omarkhan15 | squash | 2024-09-21 |
| 45 | cron-runner | 1 | Add indexes for notification lookup | ayeshakhan1 | juliakhan10 | merge | 2024-10-01 |

*9 row(s) returned.*


---

### Q3. Active pull requests with source and target branches

**Type:** 5-table join  
**Question:** Show active pull requests (status open or reviewed) with their repository, author, source branch name, and target branch name.

**SQL:**

```sql
SELECT p.pr_id,
       r.name AS repository,
       p.pr_number,
       p.title,
       p.status,
       author.username AS author,
       src.name AS source_branch,
       tgt.name AS target_branch
FROM pull_requests p
JOIN repositories r ON r.repo_id = p.repo_id
JOIN users author ON author.user_id = p.author_id
JOIN branches src ON src.branch_id = p.source_branch_id
JOIN branches tgt ON tgt.branch_id = p.target_branch_id
WHERE p.status IN ('open', 'reviewed')
ORDER BY p.pr_id;
```

**How it works:** The branches table is joined twice: once as src (the branch containing the proposed changes) and once as tgt (the branch that would receive them). Filtering with IN keeps only open and reviewed pull requests.

**Sample result:**

| pr_id | repository | pr_number | title | status | author | source_branch | target_branch |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 2 | git-db | 2 | Improve access-control query | reviewed | gabrielkhan7 | develop | main |
| 3 | distributed-cache | 1 | Support pagination in review listing | open | khalidkhan11 | develop | main |
| 4 | distributed-cache | 2 | Fix merge status transition | open | linakhan12 | develop | main |
| 7 | web-console | 1 | Validate same-repository branches | reviewed | umakhan21 | develop | main |
| 8 | web-console | 2 | Add tests for comment targets | open | viktorkhan22 | develop | main |
| 9 | auth-service | 1 | Add schema migration for labels | open | ayeshaahmed26 | develop | main |
| 12 | metrics-agent | 1 | Fix merge status transition | reviewed | khalidahmed36 | develop | main |
| 13 | storage-engine | 1 | Add indexes for notification lookup | open | priyaahmed41 | develop | main |
| 14 | query-planner | 1 | Document the release workflow | open | umaahmed46 | develop | main |
| 17 | load-balancer | 1 | Add schema migration for labels | reviewed | khalidkhan11 | develop | main |

*Showing the first 10 of 27 rows.*


---

### Q4. Milestones and their issues, including empty milestones

**Type:** Outer join  
**Question:** For repositories 1 to 5, show every milestone, any issue assigned to it, and that issue's author. Milestones with no issues must still appear.

**SQL:**

```sql
SELECT r.name AS repository,
       m.title AS milestone,
       m.state AS milestone_state,
       i.issue_number,
       i.title AS issue_title,
       u.username AS issue_author
FROM milestones m
JOIN repositories r ON r.repo_id = m.repo_id
LEFT JOIN issues i
       ON i.milestone_id = m.milestone_id
      AND i.repo_id = m.repo_id
LEFT JOIN users u ON u.user_id = i.author_id
WHERE m.repo_id <= 5
ORDER BY m.repo_id, m.milestone_id, i.issue_id;
```

**How it works:** LEFT JOIN keeps every milestone row even when no issue matches it, so empty milestones appear with NULL issue columns. The same-repository condition is placed in the ON clause so it does not turn the outer join into an inner join.

**Sample result:**

| repository | milestone | milestone_state | issue_number | issue_title | issue_author |
| --- | --- | --- | --- | --- | --- |
| git-db | v1.0 | closed | 1 | Normalize issue label storage | hanakhan8 |
| git-db | v2.0 | open |  |  |  |
| distributed-cache | v1.0 | closed | 1 | Add pagination to the search endpoint | omarkhan15 |
| distributed-cache | v2.0 | open |  |  |  |
| api-gateway | v1.0 | closed | 1 | Investigate slow query on large repositories | viktorkhan22 |
| api-gateway | v2.0 | open |  |  |  |
| web-console | v1.0 | closed | 1 | Add validation for repository visibility | dianaahmed29 |
| web-console | v2.0 | open |  |  |  |
| auth-service | v1.0 | closed | 1 | Expose notification preferences in the API | khalidahmed36 |
| auth-service | v2.0 | open |  |  |  |

*10 row(s) returned.*


---

### Q5. Organization repositories shared with teams

**Type:** 4-table join  
**Question:** List organization-owned repositories together with the teams that have access to them and each team's permission level.

**SQL:**

```sql
SELECT o.org_name,
       r.name AS repository,
       t.name AS team,
       tr.permission
FROM repositories r
JOIN organizations o ON o.org_id = r.owner_org_id
JOIN team_repositories tr ON tr.repo_id = r.repo_id
JOIN teams t ON t.team_id = tr.team_id
ORDER BY r.repo_id, t.name;
```

**How it works:** The query starts from repositories and follows the ownership link to organizations and the access link through team_repositories to teams. It returns one row for every repository–team grant.

**Sample result:**

| org_name | repository | team | permission |
| --- | --- | --- | --- |
| OpenForge Labs | infra-modules | frontend | read |
| OpenForge Labs | infra-modules | platform | write |
| OpenForge Labs | infra-modules | security | admin |
| OpenForge Labs | data-connector | frontend | read |
| OpenForge Labs | data-connector | platform | write |
| OpenForge Labs | data-connector | security | admin |
| CloudNative Works | code-reviewer | frontend | read |
| CloudNative Works | code-reviewer | platform | write |
| CloudNative Works | code-reviewer | security | admin |
| CloudNative Works | feature-flags | frontend | read |

*Showing the first 10 of 60 rows.*


---


## GROUP BY and HAVING

### Q6. Repositories with at least six stars

**Type:** GROUP BY + HAVING  
**Question:** Show each repository that has at least six stars, together with its visibility and star count.

**SQL:**

```sql
SELECT r.repo_id,
       r.name AS repository,
       r.visibility,
       COUNT(s.user_id) AS star_count
FROM repositories r
LEFT JOIN stars s ON s.repo_id = r.repo_id
GROUP BY r.repo_id, r.name, r.visibility
HAVING COUNT(s.user_id) >= 6
ORDER BY star_count DESC, r.repo_id;
```

**How it works:** GROUP BY collapses all star rows of one repository into a single row. COUNT counts them, and HAVING filters the grouped result, keeping only groups whose star count is at least six.

**Sample result:**

| repo_id | repository | visibility | star_count |
| --- | --- | --- | --- |
| 8 | storage-engine | public | 6 |
| 9 | query-planner | public | 6 |
| 10 | schema-migrator | private | 6 |
| 15 | container-runtime | private | 6 |
| 16 | packet-analyzer | public | 6 |
| 17 | static-site | public | 6 |
| 22 | data-connector | public | 6 |
| 23 | code-reviewer | public | 6 |
| 24 | feature-flags | public | 6 |

*9 row(s) returned.*


---

### Q7. Authors with at least 15 commits

**Type:** GROUP BY + HAVING  
**Question:** Find the users who have authored at least 15 commits, showing their username and commit count.

**SQL:**

```sql
SELECT u.user_id,
       u.username,
       COUNT(*) AS commit_count
FROM commits c
JOIN users u ON u.user_id = c.author_id
GROUP BY u.user_id, u.username
HAVING COUNT(*) >= 15
ORDER BY commit_count DESC, u.user_id;
```

**How it works:** Commits are joined to their authors, then grouped by author. COUNT(*) counts the commits in each author group, and HAVING removes authors with fewer than 15 commits.

**Sample result:**

| user_id | username | commit_count |
| --- | --- | --- |
| 16 | priyakhan16 | 15 |
| 17 | quentinkhan17 | 15 |
| 18 | raniakhan18 | 15 |
| 19 | samikhan19 | 15 |
| 20 | tariqkhan20 | 15 |
| 21 | umakhan21 | 15 |
| 22 | viktorkhan22 | 15 |
| 23 | wenkhan23 | 15 |

*8 row(s) returned.*


---

### Q8. Repositories that have closed issues

**Type:** GROUP BY + HAVING  
**Question:** Show each repository that has at least one closed issue, with its total issue count and closed issue count.

**SQL:**

```sql
SELECT r.repo_id,
       r.name AS repository,
       COUNT(i.issue_id) AS total_issues,
       SUM(CASE WHEN i.state = 'closed' THEN 1 ELSE 0 END) AS closed_issues
FROM repositories r
JOIN issues i ON i.repo_id = r.repo_id
GROUP BY r.repo_id, r.name
HAVING SUM(CASE WHEN i.state = 'closed' THEN 1 ELSE 0 END) > 0
ORDER BY closed_issues DESC, r.repo_id;
```

**How it works:** CASE turns each closed issue into 1 and every other issue into 0, so SUM gives the number of closed issues. HAVING keeps only repositories where that sum is greater than zero.

**Sample result:**

| repo_id | repository | total_issues | closed_issues |
| --- | --- | --- | --- |
| 3 | api-gateway | 2 | 1 |
| 5 | auth-service | 2 | 1 |
| 8 | storage-engine | 2 | 1 |
| 10 | schema-migrator | 2 | 1 |
| 15 | container-runtime | 1 | 1 |
| 20 | test-harness | 1 | 1 |
| 25 | message-queue | 1 | 1 |
| 30 | deploy-bot | 1 | 1 |
| 35 | notification-hub | 1 | 1 |
| 40 | cron-runner | 1 | 1 |

*10 row(s) returned.*


---


## Subqueries

### Q9. Issues with more comments than the average issue

**Type:** Non-correlated subquery  
**Question:** Find the issues that have more comments than the average number of comments per issue, showing their issue number, title, and comment count.

**SQL:**

```sql
SELECT i.issue_id,
       i.issue_number,
       i.title,
       COUNT(c.comment_id) AS comment_count
FROM issues i
JOIN comments c ON c.issue_id = i.issue_id
GROUP BY i.issue_id, i.issue_number, i.title
HAVING COUNT(c.comment_id) > (
    SELECT AVG(cnt)
    FROM (
        SELECT COUNT(*) AS cnt
        FROM comments
        WHERE issue_id IS NOT NULL
        GROUP BY issue_id
    ) AS per_issue
)
ORDER BY comment_count DESC, i.issue_id;
```

**How it works:** The subquery inside HAVING is independent of the outer query: it is calculated once and gives the average comment count (2.48 in the sample data). Each issue group is then compared with that single average.

**Sample result:**

| issue_id | issue_number | title | comment_count |
| --- | --- | --- | --- |
| 4 | 2 | Document the deployment workflow | 3 |
| 8 | 2 | Fix broken link in contributor guide | 3 |
| 12 | 2 | Improve error message for missing configuration | 3 |
| 16 | 2 | Support multiple reviewers per pull request | 3 |
| 20 | 2 | Add regression test for closed milestones | 3 |
| 24 | 1 | Document the deployment workflow | 3 |
| 28 | 1 | Fix broken link in contributor guide | 3 |
| 32 | 1 | Improve error message for missing configuration | 3 |
| 36 | 1 | Support multiple reviewers per pull request | 3 |
| 40 | 1 | Add regression test for closed milestones | 3 |
| 44 | 1 | Document the deployment workflow | 3 |
| 48 | 1 | Fix broken link in contributor guide | 3 |

*12 row(s) returned.*


---

### Q10. Repository commit totals and latest commit

**Type:** Correlated subqueries  
**Question:** For the first ten repositories, show the repository name, its total number of commits, and the timestamp of its latest commit, using correlated subqueries.

**SQL:**

```sql
SELECT r.repo_id,
       r.name AS repository,
       (SELECT COUNT(*)
        FROM commits c
        WHERE c.repo_id = r.repo_id) AS commit_count,
       (SELECT MAX(c.committed_at)
        FROM commits c
        WHERE c.repo_id = r.repo_id) AS latest_commit
FROM repositories r
ORDER BY r.repo_id
LIMIT 10;
```

**How it works:** Both subqueries refer to r.repo_id from the outer query, so they are correlated: the database evaluates them separately for each repository row. The first counts commits and the second finds the newest commit timestamp.

**Sample result:**

| repo_id | repository | commit_count | latest_commit |
| --- | --- | --- | --- |
| 1 | git-db | 15 | 2024-05-10 02:00:00 |
| 2 | distributed-cache | 15 | 2024-05-15 02:00:00 |
| 3 | api-gateway | 15 | 2024-05-20 02:00:00 |
| 4 | web-console | 15 | 2024-05-25 02:00:00 |
| 5 | auth-service | 15 | 2024-05-30 02:00:00 |
| 6 | search-indexer | 15 | 2024-06-04 02:00:00 |
| 7 | metrics-agent | 15 | 2024-06-09 02:00:00 |
| 8 | storage-engine | 15 | 2024-06-14 02:00:00 |
| 9 | query-planner | 15 | 2024-06-19 02:00:00 |
| 10 | schema-migrator | 15 | 2024-06-24 02:00:00 |

*10 row(s) returned.*


---

### Q11. Repositories with at least one open issue

**Type:** Correlated EXISTS  
**Question:** List the repositories that currently have at least one open issue, using a correlated EXISTS subquery.

**SQL:**

```sql
SELECT r.repo_id,
       r.name AS repository
FROM repositories r
WHERE EXISTS (
    SELECT 1
    FROM issues i
    WHERE i.repo_id = r.repo_id
      AND i.state = 'open'
)
ORDER BY r.repo_id;
```

**How it works:** EXISTS is true when the inner query returns at least one row for the current repository. It is correlated because the inner query uses r.repo_id, and it stops as soon as one matching open issue is found.

**Sample result:**

| repo_id | repository |
| --- | --- |
| 1 | git-db |
| 2 | distributed-cache |
| 3 | api-gateway |
| 4 | web-console |
| 5 | auth-service |
| 6 | search-indexer |
| 7 | metrics-agent |
| 8 | storage-engine |
| 9 | query-planner |
| 10 | schema-migrator |

*Showing the first 10 of 34 rows.*


---


## Window Functions and CTEs

### Q12. Organization team hierarchy

**Type:** Recursive CTE  
**Question:** Show the complete team hierarchy in every organization, starting from top-level teams and following parent_team_id down to sub-teams, with the level and full path.

**SQL:**

```sql
WITH RECURSIVE team_tree AS (
    SELECT t.team_id,
           t.org_id,
           t.name,
           t.parent_team_id,
           1 AS level,
           t.name::text AS path
    FROM teams t
    WHERE t.parent_team_id IS NULL

    UNION ALL

    SELECT c.team_id,
           c.org_id,
           c.name,
           c.parent_team_id,
           p.level + 1,
           p.path || ' > ' || c.name
    FROM teams c
    JOIN team_tree p
      ON c.parent_team_id = p.team_id
     AND c.org_id = p.org_id
)
SELECT tt.org_id,
       o.org_name,
       tt.level,
       tt.path
FROM team_tree tt
JOIN organizations o ON o.org_id = tt.org_id
ORDER BY tt.org_id, tt.level, tt.path;
```

**How it works:** A recursive CTE has two parts. The first part (the anchor) selects top-level teams where parent_team_id is NULL. The second part repeatedly joins child teams to the rows already found, increasing level by one and extending the text path. UNION ALL combines the anchor with every recursive step.

**Sample result:**

| org_id | org_name | level | path |
| --- | --- | --- | --- |
| 1 | OpenForge Labs | 1 | platform |
| 1 | OpenForge Labs | 2 | platform > frontend |
| 1 | OpenForge Labs | 2 | platform > security |
| 2 | CloudNative Works | 1 | platform |
| 2 | CloudNative Works | 2 | platform > frontend |
| 2 | CloudNative Works | 2 | platform > security |
| 3 | ByteHarbor | 1 | platform |
| 3 | ByteHarbor | 2 | platform > frontend |
| 3 | ByteHarbor | 2 | platform > security |
| 4 | DataRiver | 1 | platform |
| 4 | DataRiver | 2 | platform > frontend |
| 4 | DataRiver | 2 | platform > security |

*Showing the first 12 of 30 rows.*


---

### Q13. Star leaderboard with rank and share of all stars

**Type:** Window function  
**Question:** Rank repositories by their number of stars, and show each repository's star count, rank, and percentage of all stars. Show the top ten rows.

**SQL:**

```sql
WITH repo_stars AS (
    SELECT r.repo_id,
           r.name AS repository,
           r.visibility,
           COUNT(s.user_id) AS star_count
    FROM repositories r
    LEFT JOIN stars s ON s.repo_id = r.repo_id
    GROUP BY r.repo_id, r.name, r.visibility
)
SELECT repo_id,
       repository,
       visibility,
       star_count,
       RANK() OVER (ORDER BY star_count DESC) AS star_rank,
       ROUND(star_count * 100.0 / SUM(star_count) OVER (), 1) AS pct_of_all_stars
FROM repo_stars
ORDER BY star_count DESC, repo_id
LIMIT 10;
```

**How it works:** The CTE first computes one star count per repository. The window function RANK() assigns a rank across all result rows without collapsing them, and SUM(...) OVER () gives the grand total of stars so each row can calculate its percentage.

**Sample result:**

| repo_id | repository | visibility | star_count | star_rank | pct_of_all_stars |
| --- | --- | --- | --- | --- | --- |
| 8 | storage-engine | public | 6 | 1 | 3.0 |
| 9 | query-planner | public | 6 | 1 | 3.0 |
| 10 | schema-migrator | private | 6 | 1 | 3.0 |
| 15 | container-runtime | private | 6 | 1 | 3.0 |
| 16 | packet-analyzer | public | 6 | 1 | 3.0 |
| 17 | static-site | public | 6 | 1 | 3.0 |
| 22 | data-connector | public | 6 | 1 | 3.0 |
| 23 | code-reviewer | public | 6 | 1 | 3.0 |
| 24 | feature-flags | public | 6 | 1 | 3.0 |
| 1 | git-db | public | 5 | 10 | 2.5 |

*10 row(s) returned.*


---


## Set Operations

### Q14. Recent open work queue (issues and pull requests)

**Type:** UNION  
**Question:** Create a single queue of the ten most recent open work items, combining open issues and open/reviewed pull requests, with the item type, repository, number, title, status, and creation time.

**SQL:**

```sql
(SELECT 'issue' AS item_type,
        r.name AS repository,
        i.issue_number AS item_number,
        i.title,
        i.state AS item_status,
        i.created_at
 FROM issues i
 JOIN repositories r ON r.repo_id = i.repo_id
 WHERE i.state = 'open')

UNION

(SELECT 'pull_request',
        r.name,
        p.pr_number,
        p.title,
        p.status,
        p.created_at
 FROM pull_requests p
 JOIN repositories r ON r.repo_id = p.repo_id
 WHERE p.status IN ('open', 'reviewed'))

ORDER BY created_at DESC, item_type, repository, item_number
LIMIT 10;
```

**How it works:** Both SELECT statements return the same number of columns with matching data types, so UNION combines them into one result. The final ORDER BY and LIMIT apply to the combined set, giving the ten newest items.

**Sample result:**

| item_type | repository | item_number | title | item_status | created_at |
| --- | --- | --- | --- | --- | --- |
| issue | image-resizer | 1 | Expose notification preferences in the API | open | 2024-10-26 09:00:00 |
| issue | recommendation-engine | 1 | Fix broken link in contributor guide | open | 2024-10-23 09:00:00 |
| issue | billing-api | 1 | Add validation for repository visibility | open | 2024-10-20 09:00:00 |
| issue | audit-log | 1 | Support multiple reviewers per pull request | open | 2024-10-17 09:00:00 |
| issue | db-proxy | 1 | Document the deployment workflow | open | 2024-10-11 09:00:00 |
| issue | trace-collector | 1 | Add pagination to the search endpoint | open | 2024-10-08 09:00:00 |
| issue | cache-warmer | 1 | Improve error message for missing configuration | open | 2024-10-05 09:00:00 |
| issue | edge-proxy | 1 | Normalize issue label storage | open | 2024-10-02 09:00:00 |
| pull_request | image-resizer | 1 | Fix merge status transition | open | 2024-09-27 09:00:00 |
| issue | analytics-core | 1 | Expose notification preferences in the API | open | 2024-09-26 09:00:00 |

*10 row(s) returned.*


---

### Q15. Organization members who do not own a repository

**Type:** EXCEPT  
**Question:** Find the usernames of users who belong to at least one organization but do not own any repository.

**SQL:**

```sql
SELECT u.username
FROM users u
JOIN organization_members om ON om.user_id = u.user_id

EXCEPT

SELECT u.username
FROM users u
JOIN repositories r ON r.owner_user_id = u.user_id

ORDER BY username;
```

**How it works:** The first query produces usernames of organization members. The second produces usernames of users who own repositories. EXCEPT subtracts the second set from the first, returning only members who are not repository owners.

**Sample result:**

| username |
| --- |
| ayeshaahmed26 |
| bilalahmed27 |
| chenahmed28 |
| dianaahmed29 |
| ethanahmed30 |
| fatimaahmed31 |
| gabrielahmed32 |
| hanaahmed33 |
| ibrahimahmed34 |
| juliaahmed35 |

*Showing the first 10 of 30 rows.*


---


## Additional Domain Queries

### Q16. Issue labels combined into one line

**Type:** String aggregation  
**Question:** For every issue in repositories 1 to 3, show the issue number, title, state, and all of its labels as a single comma-separated string.

**SQL:**

```sql
SELECT i.repo_id,
       i.issue_number,
       i.title,
       i.state,
       string_agg(l.name, ', ' ORDER BY l.name) AS labels
FROM issues i
JOIN issue_labels il ON il.issue_id = i.issue_id
JOIN labels l ON l.label_id = il.label_id
WHERE i.repo_id <= 3
GROUP BY i.issue_id, i.repo_id, i.issue_number, i.title, i.state
ORDER BY i.repo_id, i.issue_number;
```

**How it works:** issue_labels is a junction table between issues and labels. After joining through it, GROUP BY creates one row per issue, and string_agg joins the multiple label names into one text value.

**Sample result:**

| repo_id | issue_number | title | state | labels |
| --- | --- | --- | --- | --- |
| 1 | 1 | Normalize issue label storage | open | bug, enhancement |
| 1 | 2 | Improve error message for missing configuration | open | bug, enhancement |
| 2 | 1 | Add pagination to the search endpoint | open | bug, enhancement |
| 2 | 2 | Document the deployment workflow | open | bug, enhancement |
| 3 | 1 | Investigate slow query on large repositories | closed | bug, enhancement |
| 3 | 2 | Support multiple reviewers per pull request | open | bug, enhancement |

*6 row(s) returned.*


---

### Q17. Keyword search for repositories

**Type:** Pattern search  
**Question:** Search for repositories whose name contains the word cache or proxy, using a case-insensitive pattern match.

**SQL:**

```sql
SELECT r.repo_id,
       r.name,
       r.visibility
FROM repositories r
WHERE r.name ILIKE '%cache%'
   OR r.name ILIKE '%proxy%'
ORDER BY r.name;
```

**How it works:** ILIKE performs a case-insensitive pattern match. The percent signs (%) mean any characters before or after the keyword, and OR keeps rows matching either pattern.

**Sample result:**

| repo_id | name | visibility |
| --- | --- | --- |
| 32 | cache-warmer | public |
| 34 | db-proxy | public |
| 2 | distributed-cache | public |
| 31 | edge-proxy | public |

*4 row(s) returned.*


---

### Q18. Release asset summary

**Type:** 4-table join + aggregation  
**Question:** Show the first ten repositories with their release title, tag name, publication date, number of release assets, and total asset size in bytes.

**SQL:**

```sql
SELECT r.repo_id,
       r.name AS repository,
       t.name AS tag,
       rel.title AS release_title,
       rel.published_at::date AS published_on,
       COUNT(a.file_name) AS asset_count,
       SUM(a.size_bytes) AS total_bytes
FROM repositories r
JOIN releases rel ON rel.repo_id = r.repo_id
JOIN tags t ON t.tag_id = rel.tag_id
JOIN release_assets a ON a.release_id = rel.release_id
GROUP BY r.repo_id, r.name, t.name, rel.title, rel.published_at
ORDER BY r.repo_id
LIMIT 10;
```

**How it works:** releases links each repository to its tag, and release_assets holds the downloadable files. Grouping by release allows COUNT and SUM to summarize the attached assets.

**Sample result:**

| repo_id | repository | tag | release_title | published_on | asset_count | total_bytes |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | git-db | v1.0.0 | Release v1.0.0 | 2024-09-02 | 2 | 1050624 |
| 2 | distributed-cache | v1.0.0 | Release v1.0.0 | 2024-09-03 | 2 | 1050624 |
| 3 | api-gateway | v1.0.0 | Release v1.0.0 | 2024-09-04 | 2 | 1050624 |
| 4 | web-console | v1.0.0 | Release v1.0.0 | 2024-09-05 | 2 | 1050624 |
| 5 | auth-service | v1.0.0 | Release v1.0.0 | 2024-09-06 | 2 | 1050624 |
| 6 | search-indexer | v1.0.0 | Release v1.0.0 | 2024-09-07 | 2 | 1050624 |
| 7 | metrics-agent | v1.0.0 | Release v1.0.0 | 2024-09-08 | 2 | 1050624 |
| 8 | storage-engine | v1.0.0 | Release v1.0.0 | 2024-09-09 | 2 | 1050624 |
| 9 | query-planner | v1.0.0 | Release v1.0.0 | 2024-09-10 | 2 | 1050624 |
| 10 | schema-migrator | v1.0.0 | Release v1.0.0 | 2024-09-11 | 2 | 1050624 |

*10 row(s) returned.*


---

### Q19. Recent comments with their target type

**Type:** CASE / COALESCE  
**Question:** Show the ten most recent comments with the comment author, the type of item the comment belongs to (issue, pull request, review, or commit), the target id, a short preview of the text, and the creation timestamp.

**SQL:**

```sql
SELECT c.comment_id,
       u.username AS author,
       CASE
           WHEN c.issue_id IS NOT NULL THEN 'issue'
           WHEN c.pr_id IS NOT NULL THEN 'pull request'
           WHEN c.review_id IS NOT NULL THEN 'review'
           ELSE 'commit'
       END AS target_type,
       COALESCE(c.issue_id, c.pr_id, c.review_id, c.commit_id) AS target_id,
       LEFT(c.body, 40) || '...' AS comment_preview,
       c.created_at
FROM comments c
JOIN users u ON u.user_id = c.author_id
ORDER BY c.created_at DESC, c.comment_id DESC
LIMIT 10;
```

**How it works:** A comment targets exactly one of issue_id, pr_id, review_id, or commit_id. CASE identifies which column is filled, COALESCE returns the first non-null id, and LEFT trims the body for display.

**Sample result:**

| comment_id | author | target_type | target_id | comment_preview | created_at |
| --- | --- | --- | --- | --- | --- |
| 200 | zainahmed50 | issue | 50 | The documentation has been updated.... | 2024-08-09 17:00:00 |
| 199 | viktorahmed47 | commit | 199 | Please check the same-repository constra... | 2024-08-09 16:00:00 |
| 198 | samiahmed44 | review | 18 | I added this to the next milestone.... | 2024-08-09 15:00:00 |
| 197 | priyaahmed41 | pull request | 17 | The notification count is now consistent... | 2024-08-09 14:00:00 |
| 196 | mateoahmed38 | issue | 46 | Could we keep the old API for one more r... | 2024-08-09 13:00:00 |
| 195 | juliaahmed35 | commit | 195 | Thanks for the detailed explanation.... | 2024-08-09 12:00:00 |
| 194 | gabrielahmed32 | review | 14 | This is blocked until the schema migrati... | 2024-08-09 11:00:00 |
| 193 | dianaahmed29 | pull request | 13 | The query plan looks better after the in... | 2024-08-09 10:00:00 |
| 192 | ayeshaahmed26 | issue | 42 | I reproduced the issue on the latest mai... | 2024-08-09 09:00:00 |
| 191 | wenkhan23 | commit | 191 | Can you add a regression test for this c... | 2024-08-09 08:00:00 |

*10 row(s) returned.*


---

### Q20. Top repository owners by stars

**Type:** JOIN + aggregation  
**Question:** Show the ten users who own repositories with the highest total number of stars, including how many repositories each user owns.

**SQL:**

```sql
SELECT u.user_id,
       u.username,
       COUNT(DISTINCT r.repo_id) AS repositories,
       COUNT(s.user_id) AS total_stars
FROM users u
JOIN repositories r ON r.owner_user_id = u.user_id
LEFT JOIN stars s ON s.repo_id = r.repo_id
GROUP BY u.user_id, u.username
ORDER BY total_stars DESC, u.user_id
LIMIT 10;
```

**How it works:** Only users with repositories are kept by the inner join to repositories. The LEFT JOIN to stars preserves owned repositories that have no stars, and COUNT DISTINCT avoids double-counting a repository if more than one row is joined.

**Sample result:**

| user_id | username | repositories | total_stars |
| --- | --- | --- | --- |
| 8 | hanakhan8 | 1 | 6 |
| 9 | ibrahimkhan9 | 1 | 6 |
| 10 | juliakhan10 | 1 | 6 |
| 15 | omarkhan15 | 1 | 6 |
| 16 | priyakhan16 | 1 | 6 |
| 17 | quentinkhan17 | 1 | 6 |
| 1 | ayeshakhan1 | 1 | 5 |
| 2 | bilalkhan2 | 1 | 5 |
| 3 | chenkhan3 | 1 | 5 |
| 4 | dianakhan4 | 1 | 5 |

*10 row(s) returned.*


---


## Views

A view is a named stored query. It does not copy the data; it runs its query
whenever the view is selected. The three views below make common operations
safer, simpler, and reusable.

---

### V1. `v_public_repository_catalog` — Security / access-restriction view

**Purpose:** This view is designed for a public website or API. It exposes only public repositories and only display-safe columns. Private repositories are excluded by the WHERE clause, and sensitive columns such as internal owner IDs and user emails are never selected.

**SQL definition:**

```sql
CREATE VIEW v_public_repository_catalog AS
SELECT r.repo_id,
       r.name AS repository,
       r.description,
       r.visibility,
       COALESCE(u.username, o.org_name) AS owner_name,
       CASE WHEN u.user_id IS NOT NULL THEN 'user' ELSE 'organization' END AS owner_type,
       r.created_at
FROM repositories r
LEFT JOIN users u ON u.user_id = r.owner_user_id
LEFT JOIN organizations o ON o.org_id = r.owner_org_id
WHERE r.visibility = 'public';
```

**Example query:**

```sql
SELECT repo_id, repository, owner_name, owner_type, visibility, created_at
FROM v_public_repository_catalog
ORDER BY repo_id
LIMIT 8;
```

**Sample result:**

| repo_id | repository | owner_name | owner_type | visibility | created_at |
| --- | --- | --- | --- | --- | --- |
| 1 | git-db | ayeshakhan1 | user | public | 2024-04-04 09:00:00 |
| 2 | distributed-cache | bilalkhan2 | user | public | 2024-04-07 09:00:00 |
| 3 | api-gateway | chenkhan3 | user | public | 2024-04-10 09:00:00 |
| 4 | web-console | dianakhan4 | user | public | 2024-04-13 09:00:00 |
| 6 | search-indexer | fatimakhan6 | user | public | 2024-04-19 09:00:00 |
| 7 | metrics-agent | gabrielkhan7 | user | public | 2024-04-22 09:00:00 |
| 8 | storage-engine | hanakhan8 | user | public | 2024-04-25 09:00:00 |
| 9 | query-planner | ibrahimkhan9 | user | public | 2024-04-28 09:00:00 |

*8 row(s) returned.*


**Explanation:** Access restriction works in two ways: row-level filtering (WHERE visibility = 'public') hides private repositories, and the column list avoids internal IDs and personal contact data. The view returns 32 public repositories out of 40 total repositories.


---

### V2. `v_repository_activity_report` — Reporting view

**Purpose:** This reporting view gives managers and dashboards one row per repository with commit, issue, pull-request, star, and release totals. It replaces a long repeated query with a single reusable view.

**SQL definition:**

```sql
CREATE VIEW v_repository_activity_report AS
WITH commit_stats AS (
    SELECT repo_id, COUNT(*) AS commit_count
    FROM commits
    GROUP BY repo_id
),
issue_stats AS (
    SELECT repo_id,
           COUNT(*) AS issue_count,
           COUNT(*) FILTER (WHERE state = 'open') AS open_issues,
           COUNT(*) FILTER (WHERE state = 'closed') AS closed_issues
    FROM issues
    GROUP BY repo_id
),
pr_stats AS (
    SELECT repo_id,
           COUNT(*) AS pr_count,
           COUNT(*) FILTER (WHERE status = 'merged') AS merged_prs,
           COUNT(*) FILTER (WHERE status IN ('open', 'reviewed')) AS active_prs
    FROM pull_requests
    GROUP BY repo_id
),
star_stats AS (
    SELECT repo_id, COUNT(*) AS star_count
    FROM stars
    GROUP BY repo_id
),
release_stats AS (
    SELECT repo_id, COUNT(*) AS release_count
    FROM releases
    GROUP BY repo_id
)
SELECT r.repo_id,
       r.name AS repository,
       r.visibility,
       COALESCE(u.username, o.org_name) AS owner_name,
       COALESCE(c.commit_count, 0) AS commits,
       COALESCE(i.issue_count, 0) AS issues,
       COALESCE(i.open_issues, 0) AS open_issues,
       COALESCE(i.closed_issues, 0) AS closed_issues,
       COALESCE(p.pr_count, 0) AS pull_requests,
       COALESCE(p.merged_prs, 0) AS merged_prs,
       COALESCE(p.active_prs, 0) AS active_prs,
       COALESCE(s.star_count, 0) AS stars,
       COALESCE(rel.release_count, 0) AS releases
FROM repositories r
LEFT JOIN users u ON u.user_id = r.owner_user_id
LEFT JOIN organizations o ON o.org_id = r.owner_org_id
LEFT JOIN commit_stats c ON c.repo_id = r.repo_id
LEFT JOIN issue_stats i ON i.repo_id = r.repo_id
LEFT JOIN pr_stats p ON p.repo_id = r.repo_id
LEFT JOIN star_stats s ON s.repo_id = r.repo_id
LEFT JOIN release_stats rel ON rel.repo_id = r.repo_id;
```

**Example query:**

```sql
SELECT repo_id, repository, visibility, owner_name,
       commits, issues, open_issues, pull_requests, merged_prs, stars
FROM v_repository_activity_report
ORDER BY stars DESC, repo_id
LIMIT 10;
```

**Sample result:**

| repo_id | repository | visibility | owner_name | commits | issues | open_issues | pull_requests | merged_prs | stars |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 8 | storage-engine | public | hanakhan8 | 15 | 2 | 1 | 1 | 0 | 6 |
| 9 | query-planner | public | ibrahimkhan9 | 15 | 2 | 2 | 1 | 0 | 6 |
| 10 | schema-migrator | private | juliakhan10 | 15 | 2 | 1 | 1 | 1 | 6 |
| 15 | container-runtime | private | omarkhan15 | 15 | 1 | 0 | 1 | 1 | 6 |
| 16 | packet-analyzer | public | priyakhan16 | 15 | 1 | 1 | 1 | 0 | 6 |
| 17 | static-site | public | quentinkhan17 | 15 | 1 | 1 | 1 | 0 | 6 |
| 22 | data-connector | public | OpenForge Labs | 15 | 1 | 1 | 1 | 0 | 6 |
| 23 | code-reviewer | public | CloudNative Works | 15 | 1 | 1 | 1 | 0 | 6 |
| 24 | feature-flags | public | CloudNative Works | 15 | 1 | 1 | 1 | 0 | 6 |
| 1 | git-db | public | ayeshakhan1 | 15 | 2 | 2 | 2 | 0 | 5 |

*10 row(s) returned.*


**Explanation:** Each CTE calculates one kind of total per repository. The main SELECT joins those summaries to repositories with LEFT JOIN and COALESCE(..., 0), so repositories with no matching activity still appear with zero counts. The view has one row for each of the 40 repositories.


---

### V3. `v_open_issue_triage` — Operational view

**Purpose:** This view supports a day-to-day issue-triage page. It lists open issues with their repository, author, milestone, labels, and assignees already combined, so an application does not need to repeat several joins and string aggregations.

**SQL definition:**

```sql
CREATE VIEW v_open_issue_triage AS
SELECT i.issue_id,
       i.repo_id,
       r.name AS repository,
       i.issue_number,
       i.title,
       u.username AS author,
       m.title AS milestone,
       string_agg(DISTINCT l.name, ', ' ORDER BY l.name) AS labels,
       string_agg(DISTINCT a.username, ', ' ORDER BY a.username) AS assignees,
       i.created_at,
       i.updated_at
FROM issues i
JOIN repositories r ON r.repo_id = i.repo_id
JOIN users u ON u.user_id = i.author_id
LEFT JOIN milestones m ON m.milestone_id = i.milestone_id
LEFT JOIN issue_labels il ON il.issue_id = i.issue_id
LEFT JOIN labels l ON l.label_id = il.label_id
LEFT JOIN issue_assignees ia ON ia.issue_id = i.issue_id
LEFT JOIN users a ON a.user_id = ia.user_id
WHERE i.state = 'open'
GROUP BY i.issue_id, i.repo_id, r.name, i.issue_number, i.title,
         u.username, m.title, i.created_at, i.updated_at;
```

**Example query:**

```sql
SELECT repository, issue_number, title, labels, assignees
FROM v_open_issue_triage
ORDER BY repository, issue_number
LIMIT 8;
```

**Sample result:**

| repository | issue_number | title | labels | assignees |
| --- | --- | --- | --- | --- |
| analytics-core | 1 | Expose notification preferences in the API | bug, enhancement | fatimaahmed31, yarakhan24 |
| api-gateway | 2 | Support multiple reviewers per pull request | bug, enhancement | gabrielahmed32, zainkhan25 |
| audit-log | 1 | Support multiple reviewers per pull request | bug, enhancement | bilalkhan2, tariqahmed45 |
| auth-service | 1 | Expose notification preferences in the API | bug, enhancement | ibrahimahmed34, priyaahmed41 |
| backup-service | 1 | Support multiple reviewers per pull request | bug, enhancement | omarkhan15, viktorkhan22 |
| billing-api | 1 | Add validation for repository visibility | bug, enhancement | ethankhan5, wenahmed48 |
| cache-warmer | 1 | Improve error message for missing configuration | bug, enhancement | hanaahmed33, omarahmed40 |
| code-reviewer | 1 | Add pagination to the search endpoint | bug, enhancement | fatimakhan6, mateokhan13 |

*8 row(s) returned.*


**Explanation:** The view starts from open issues and uses LEFT JOIN for optional data (milestone, labels, assignees) so an issue still appears when those are missing. DISTINCT inside string_agg prevents duplicate names caused by joining labels and assignees in the same query. It returns 40 open issues.


---


## Conclusion

The 20 queries and 3 views cover the complete querying layer of the Git
hosting database:

- **Joins** connect repositories, owners, users, teams, branches, issues, and
  milestones so the database can answer cross-table questions.
- **Grouping and HAVING** turn many rows into useful counts and filtered
  summaries.
- **Subqueries, CTEs, and window functions** answer more advanced questions
  such as averages, per-row correlations, recursive team hierarchies, and
  rankings.
- **Set operations** combine or subtract result sets cleanly.
- **Views** package security restrictions, reporting summaries, and
  operational listings into reusable database objects.

All SQL in this document is also provided in `Phase-7/queries_and_views.sql`
so it can be executed directly against the Phase 6 database.
