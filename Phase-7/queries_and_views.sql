-- ============================================================================
-- Git Hosting Service DBMS
-- Phase 7 - Queries and Views
-- Target: PostgreSQL 15+
--
-- Run after Phase-6/schema.sql and Phase-6/sample_data.sql.
-- This script contains:
--   * 20 domain queries (JOINs, GROUP BY/HAVING, subqueries, CTEs,
--     window functions, set operations, and additional reporting queries)
--   * 3 views (security, reporting, operational)
-- ============================================================================

SET search_path TO public;

-- ============================================================================
-- MULTI-TABLE JOINS
-- ============================================================================

-- Q1 [Outer join] Repository ownership overview
-- Question: Show every repository with the name of its owner (a user or an organization), its visibility, and its creation date. Include all repositories, whether owned by a user or an organization.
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

-- Q2 [4-table join] Merged pull requests with author and merger
-- Question: List every merged pull request with its repository, number, title, author, the user who merged it, the merge strategy, and the merge date.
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

-- Q3 [5-table join] Active pull requests with source and target branches
-- Question: Show active pull requests (status open or reviewed) with their repository, author, source branch name, and target branch name.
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

-- Q4 [Outer join] Milestones and their issues, including empty milestones
-- Question: For repositories 1 to 5, show every milestone, any issue assigned to it, and that issue's author. Milestones with no issues must still appear.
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

-- Q5 [4-table join] Organization repositories shared with teams
-- Question: List organization-owned repositories together with the teams that have access to them and each team's permission level.
SELECT o.org_name,
       r.name AS repository,
       t.name AS team,
       tr.permission
FROM repositories r
JOIN organizations o ON o.org_id = r.owner_org_id
JOIN team_repositories tr ON tr.repo_id = r.repo_id
JOIN teams t ON t.team_id = tr.team_id
ORDER BY r.repo_id, t.name;

-- ============================================================================
-- GROUP BY AND HAVING
-- ============================================================================

-- Q6 [GROUP BY + HAVING] Repositories with at least six stars
-- Question: Show each repository that has at least six stars, together with its visibility and star count.
SELECT r.repo_id,
       r.name AS repository,
       r.visibility,
       COUNT(s.user_id) AS star_count
FROM repositories r
LEFT JOIN stars s ON s.repo_id = r.repo_id
GROUP BY r.repo_id, r.name, r.visibility
HAVING COUNT(s.user_id) >= 6
ORDER BY star_count DESC, r.repo_id;

-- Q7 [GROUP BY + HAVING] Authors with at least 15 commits
-- Question: Find the users who have authored at least 15 commits, showing their username and commit count.
SELECT u.user_id,
       u.username,
       COUNT(*) AS commit_count
FROM commits c
JOIN users u ON u.user_id = c.author_id
GROUP BY u.user_id, u.username
HAVING COUNT(*) >= 15
ORDER BY commit_count DESC, u.user_id;

-- Q8 [GROUP BY + HAVING] Repositories that have closed issues
-- Question: Show each repository that has at least one closed issue, with its total issue count and closed issue count.
SELECT r.repo_id,
       r.name AS repository,
       COUNT(i.issue_id) AS total_issues,
       SUM(CASE WHEN i.state = 'closed' THEN 1 ELSE 0 END) AS closed_issues
FROM repositories r
JOIN issues i ON i.repo_id = r.repo_id
GROUP BY r.repo_id, r.name
HAVING SUM(CASE WHEN i.state = 'closed' THEN 1 ELSE 0 END) > 0
ORDER BY closed_issues DESC, r.repo_id;

-- ============================================================================
-- SUBQUERIES
-- ============================================================================

-- Q9 [Non-correlated subquery] Issues with more comments than the average issue
-- Question: Find the issues that have more comments than the average number of comments per issue, showing their issue number, title, and comment count.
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

-- Q10 [Correlated subqueries] Repository commit totals and latest commit
-- Question: For the first ten repositories, show the repository name, its total number of commits, and the timestamp of its latest commit, using correlated subqueries.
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

-- Q11 [Correlated EXISTS] Repositories with at least one open issue
-- Question: List the repositories that currently have at least one open issue, using a correlated EXISTS subquery.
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

-- ============================================================================
-- WINDOW FUNCTIONS AND CTES
-- ============================================================================

-- Q12 [Recursive CTE] Organization team hierarchy
-- Question: Show the complete team hierarchy in every organization, starting from top-level teams and following parent_team_id down to sub-teams, with the level and full path.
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

-- Q13 [Window function] Star leaderboard with rank and share of all stars
-- Question: Rank repositories by their number of stars, and show each repository's star count, rank, and percentage of all stars. Show the top ten rows.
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

-- ============================================================================
-- SET OPERATIONS
-- ============================================================================

-- Q14 [UNION] Recent open work queue (issues and pull requests)
-- Question: Create a single queue of the ten most recent open work items, combining open issues and open/reviewed pull requests, with the item type, repository, number, title, status, and creation time.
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

-- Q15 [EXCEPT] Organization members who do not own a repository
-- Question: Find the usernames of users who belong to at least one organization but do not own any repository.
SELECT u.username
FROM users u
JOIN organization_members om ON om.user_id = u.user_id

EXCEPT

SELECT u.username
FROM users u
JOIN repositories r ON r.owner_user_id = u.user_id

ORDER BY username;

-- ============================================================================
-- ADDITIONAL DOMAIN QUERIES
-- ============================================================================

-- Q16 [String aggregation] Issue labels combined into one line
-- Question: For every issue in repositories 1 to 3, show the issue number, title, state, and all of its labels as a single comma-separated string.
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

-- Q17 [Pattern search] Keyword search for repositories
-- Question: Search for repositories whose name contains the word cache or proxy, using a case-insensitive pattern match.
SELECT r.repo_id,
       r.name,
       r.visibility
FROM repositories r
WHERE r.name ILIKE '%cache%'
   OR r.name ILIKE '%proxy%'
ORDER BY r.name;

-- Q18 [4-table join + aggregation] Release asset summary
-- Question: Show the first ten repositories with their release title, tag name, publication date, number of release assets, and total asset size in bytes.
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

-- Q19 [CASE / COALESCE] Recent comments with their target type
-- Question: Show the ten most recent comments with the comment author, the type of item the comment belongs to (issue, pull request, review, or commit), the target id, a short preview of the text, and the creation timestamp.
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

-- Q20 [JOIN + aggregation] Top repository owners by stars
-- Question: Show the ten users who own repositories with the highest total number of stars, including how many repositories each user owns.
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

-- ============================================================================
-- VIEWS
-- ============================================================================

BEGIN;

DROP VIEW IF EXISTS v_open_issue_triage;
DROP VIEW IF EXISTS v_repository_activity_report;
DROP VIEW IF EXISTS v_public_repository_catalog;

-- V1: Security / access-restriction view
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
-- V2: Reporting view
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
-- V3: Operational view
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
COMMIT;

-- Example queries against the views
SELECT repo_id, repository, owner_name, owner_type, visibility, created_at
FROM v_public_repository_catalog ORDER BY repo_id LIMIT 8;
SELECT repo_id, repository, visibility, owner_name, commits, issues,
       open_issues, pull_requests, merged_prs, stars
FROM v_repository_activity_report ORDER BY stars DESC, repo_id LIMIT 10;
SELECT repository, issue_number, title, labels, assignees
FROM v_open_issue_triage ORDER BY repository, issue_number LIMIT 8;
