-- ============================================================================
-- Git Hosting Service DBMS
-- Phase 6 - Sample data
-- Target: PostgreSQL 15+
--
-- Run after 01_schema.sql.
--
-- Volume highlights:
--   users ................ 50
--   repositories ......... 40
--   branches ............. 80
--   commits .............. 600  (largest core table)
--   issues ............... 50
--   pull requests ........ 45
--   reviews .............. 90
--   comments ............. 250
--   notifications ........ 800  (largest table overall)
--
-- The data is generated deterministically from fixed seed formulas, so the
-- same rows are produced on every run. It is intended to be realistic enough
-- for joins, aggregates, views, and index tests in later phases.
-- ============================================================================

BEGIN;

SET search_path TO public;

-- Start from a clean data set. Schema objects are preserved.
TRUNCATE TABLE
    watches,
    stars,
    follows,
    notifications,
    comments,
    reviews,
    pull_request_issues,
    pull_request_commits,
    pull_request_labels,
    review_requests,
    pull_request_assignees,
    issue_labels,
    issue_assignees,
    pull_requests,
    issues,
    labels,
    milestones,
    release_assets,
    releases,
    tags,
    commits,
    branches,
    team_repositories,
    repository_collaborators,
    repositories,
    team_members,
    teams,
    organization_members,
    organizations,
    users
RESTART IDENTITY CASCADE;

-- ============================================================================
-- 1. USERS (50)
-- ============================================================================

WITH first_names AS (
    SELECT ARRAY[
        'Ayesha', 'Bilal', 'Chen', 'Diana', 'Ethan',
        'Fatima', 'Gabriel', 'Hana', 'Ibrahim', 'Julia',
        'Khalid', 'Lina', 'Mateo', 'Nadia', 'Omar',
        'Priya', 'Quentin', 'Rania', 'Sami', 'Tariq',
        'Uma', 'Viktor', 'Wen', 'Yara', 'Zain'
    ] AS names
),
last_names AS (
    SELECT ARRAY[
        'Khan', 'Ahmed', 'Liu', 'Patel', 'Brown',
        'Hassan', 'Garcia', 'Sato', 'Rahman', 'Novak',
        'Mensah', 'Torres', 'Ivanov', 'Okafor', 'Haddad',
        'Sharma', 'Dubois', 'Kim', 'Ali', 'Fernandez'
    ] AS names
)
INSERT INTO users (user_id, username, email, full_name, bio, created_at)
SELECT
    n,
    lower(f.names[((n - 1) % 25) + 1])
        || lower(l.names[((n - 1) / 25) + 1])
        || n,
    lower(f.names[((n - 1) % 25) + 1])
        || '.'
        || lower(l.names[((n - 1) / 25) + 1])
        || n
        || '@example.com',
    f.names[((n - 1) % 25) + 1] || ' ' || l.names[((n - 1) / 25) + 1],
    CASE n % 4
        WHEN 0 THEN 'Maintainer working on developer tooling.'
        WHEN 1 THEN 'Backend engineer interested in databases.'
        WHEN 2 THEN 'Open-source contributor and reviewer.'
        ELSE 'Platform engineer focused on reliability.'
    END,
    TIMESTAMP '2024-01-01 09:00:00' + (n * INTERVAL '5 days')
FROM generate_series(1, 50) AS n
CROSS JOIN first_names f
CROSS JOIN last_names l;

-- ============================================================================
-- 2. ORGANIZATIONS (10) AND MEMBERSHIPS (60)
-- ============================================================================

INSERT INTO organizations
    (org_id, org_name, description, logo_url, web_link, member_permission, created_at)
VALUES
    (1, 'OpenForge Labs', 'Tools for collaborative open-source development.',
     'https://cdn.example.com/orgs/openforge.png', 'https://openforge.example.com', 'write',
     TIMESTAMP '2024-01-10 10:00:00'),
    (2, 'CloudNative Works', 'Cloud infrastructure and container projects.',
     'https://cdn.example.com/orgs/cloudnative.png', 'https://cloudnative.example.com', 'read',
     TIMESTAMP '2024-01-15 10:00:00'),
    (3, 'ByteHarbor', 'Storage, caching, and data movement services.',
     'https://cdn.example.com/orgs/byteharbor.png', 'https://byteharbor.example.com', 'write',
     TIMESTAMP '2024-01-20 10:00:00'),
    (4, 'DataRiver', 'Streaming data and analytics infrastructure.',
     'https://cdn.example.com/orgs/datariver.png', 'https://datariver.example.com', 'read',
     TIMESTAMP '2024-01-25 10:00:00'),
    (5, 'KernelCraft', 'Low-level systems and runtime engineering.',
     'https://cdn.example.com/orgs/kernelcraft.png', 'https://kernelcraft.example.com', 'admin',
     TIMESTAMP '2024-02-01 10:00:00'),
    (6, 'NimbusStack', 'Developer platform and deployment automation.',
     'https://cdn.example.com/orgs/nimbusstack.png', 'https://nimbusstack.example.com', 'write',
     TIMESTAMP '2024-02-05 10:00:00'),
    (7, 'PixelUnion', 'Frontend design systems and web tooling.',
     'https://cdn.example.com/orgs/pixelunion.png', 'https://pixelunion.example.com', 'read',
     TIMESTAMP '2024-02-10 10:00:00'),
    (8, 'SecureLayer', 'Identity, secrets, and application security.',
     'https://cdn.example.com/orgs/securelayer.png', 'https://securelayer.example.com', 'admin',
     TIMESTAMP '2024-02-15 10:00:00'),
    (9, 'QueryWorks', 'Database engines and query optimization.',
     'https://cdn.example.com/orgs/queryworks.png', 'https://queryworks.example.com', 'write',
     TIMESTAMP '2024-02-20 10:00:00'),
    (10, 'EdgeCompute', 'Edge networking and distributed execution.',
     'https://cdn.example.com/orgs/edgecompute.png', 'https://edgecompute.example.com', 'read',
     TIMESTAMP '2024-02-25 10:00:00');

-- Six members per organization; the first member is the owner.
INSERT INTO organization_members (org_id, user_id, role, joined_at)
SELECT
    o.org_id,
    ((o.owner_id - 1 + m.member_offset) % 50) + 1,
    CASE WHEN m.member_offset = 0 THEN 'owner' ELSE 'member' END,
    TIMESTAMP '2024-02-01 09:00:00'
        + (o.org_id * INTERVAL '3 days')
        + (m.member_offset * INTERVAL '1 day')
FROM (
    SELECT org_id, ((org_id - 1) * 5) + 1 AS owner_id
    FROM generate_series(1, 10) AS org_id
) o
CROSS JOIN generate_series(0, 5) AS m(member_offset);

-- ============================================================================
-- 3. TEAMS (30), TEAM MEMBERS (90), TEAM REPOSITORY ACCESS (60)
-- ============================================================================

INSERT INTO teams
    (team_id, org_id, name, description, privacy, parent_team_id, created_at)
SELECT
    t.team_id,
    ((t.team_id - 1) / 3) + 1,
    (ARRAY['platform', 'frontend', 'security'])[((t.team_id - 1) % 3) + 1],
    'Team responsible for '
        || (ARRAY['platform services', 'web interfaces', 'security reviews'])[((t.team_id - 1) % 3) + 1]
        || ' in the organization.',
    CASE WHEN t.team_id % 4 = 0 THEN 'secret' ELSE 'closed' END,
    CASE
        WHEN (t.team_id - 1) % 3 = 0 THEN NULL
        ELSE t.team_id - ((t.team_id - 1) % 3)
    END,
    TIMESTAMP '2024-03-01 09:00:00' + (t.team_id * INTERVAL '2 days')
FROM generate_series(1, 30) AS t(team_id);

INSERT INTO team_members (team_id, user_id, added_at)
SELECT
    t.team_id,
    ((t.team_id * 2 + m.member_no * 7 - 1) % 50) + 1,
    TIMESTAMP '2024-03-15 09:00:00'
        + (t.team_id * INTERVAL '1 day')
        + (m.member_no * INTERVAL '3 hours')
FROM generate_series(1, 30) AS t(team_id)
CROSS JOIN generate_series(1, 3) AS m(member_no);

-- ============================================================================
-- 4. REPOSITORIES (40), TEAM ACCESS (60), COLLABORATORS (80), AND FORKS (10)
-- ============================================================================

INSERT INTO repositories
    (repo_id, owner_user_id, owner_org_id, name, description, visibility,
     forked_from_repo_id, created_at)
SELECT
    r.repo_id,
    CASE WHEN r.repo_id <= 20 THEN r.repo_id ELSE NULL END,
    CASE WHEN r.repo_id > 20 THEN ((r.repo_id - 21) / 2) + 1 ELSE NULL END,
    r.repo_name,
    'A sample repository for ' || r.repo_name || ' used by the Git hosting database project.',
    CASE WHEN r.repo_id % 5 = 0 THEN 'private' ELSE 'public' END,
    NULL,
    TIMESTAMP '2024-04-01 09:00:00' + (r.repo_id * INTERVAL '3 days')
FROM (
    SELECT
        repo_id,
        (ARRAY[
            'git-db', 'distributed-cache', 'api-gateway', 'web-console', 'auth-service',
            'search-indexer', 'metrics-agent', 'storage-engine', 'query-planner', 'schema-migrator',
            'event-bus', 'load-balancer', 'config-store', 'log-pipeline', 'container-runtime',
            'packet-analyzer', 'static-site', 'mobile-client', 'docs-portal', 'test-harness',
            'infra-modules', 'data-connector', 'code-reviewer', 'feature-flags', 'message-queue',
            'backup-service', 'secret-vault', 'identity-provider', 'analytics-core', 'deploy-bot',
            'edge-proxy', 'cache-warmer', 'trace-collector', 'db-proxy', 'notification-hub',
            'audit-log', 'billing-api', 'recommendation-engine', 'image-resizer', 'cron-runner'
        ])[repo_id] AS repo_name
    FROM generate_series(1, 40) AS repo_id
) r;

-- Ten organization repositories are forks of early user repositories.
UPDATE repositories
SET forked_from_repo_id = 1 + ((repo_id - 31) % 10)
WHERE repo_id BETWEEN 31 AND 40;

-- Each team receives access to both repositories owned by its organization.
INSERT INTO team_repositories (team_id, repo_id, permission, granted_at)
SELECT
    t.team_id,
    r.repo_id,
    CASE
        WHEN t.team_id % 3 = 0 THEN 'admin'
        WHEN t.team_id % 3 = 1 THEN 'write'
        ELSE 'read'
    END,
    TIMESTAMP '2024-04-01 09:00:00' + (t.team_id * INTERVAL '2 hours')
FROM generate_series(1, 30) AS t(team_id)
JOIN LATERAL (
    SELECT 21 + ((t.team_id - 1) / 3) * 2 + gs AS repo_id
    FROM generate_series(0, 1) AS gs
) r ON TRUE;

INSERT INTO repository_collaborators (repo_id, user_id, permission, granted_at)
SELECT
    r.repo_id,
    21 + ((r.repo_id * 3 + c.collaborator_no * 11 - 1) % 30),
    CASE
        WHEN c.collaborator_no = 1 THEN 'write'
        ELSE 'read'
    END,
    TIMESTAMP '2024-05-01 09:00:00'
        + (r.repo_id * INTERVAL '1 day')
        + (c.collaborator_no * INTERVAL '2 hours')
FROM generate_series(1, 40) AS r(repo_id)
CROSS JOIN generate_series(1, 2) AS c(collaborator_no);

-- ============================================================================
-- 5. BRANCHES (80) AND COMMITS (600)
-- ============================================================================

INSERT INTO branches (branch_id, repo_id, name)
SELECT
    (r.repo_id - 1) * 2 + b.branch_no,
    r.repo_id,
    (ARRAY['main', 'develop'])[b.branch_no]
FROM generate_series(1, 40) AS r(repo_id)
CROSS JOIN generate_series(1, 2) AS b(branch_no);

INSERT INTO commits
    (commit_id, repo_id, hash, message, committed_at, author_id,
     additions, deletions, files_changed)
SELECT
    (rc.repo_id - 1) * 15 + cn.commit_no,
    rc.repo_id,
    substr(
        md5('repo:' || rc.repo_id || ':commit:' || cn.commit_no)
        || md5('sample-data:' || rc.repo_id || ':' || cn.commit_no),
        1,
        40
    ),
    (ARRAY[
        'Initial commit',
        'Fix null handling in request parsing',
        'Add integration tests for the public API',
        'Refactor query planner internals',
        'Update setup and contribution documentation',
        'Optimize index scan for recent records',
        'Handle retry logic for transient failures',
        'Merge release fixes back into main'
    ])[((cn.commit_no - 1) % 8) + 1],
    TIMESTAMP '2024-05-01 08:00:00'
        + (rc.repo_id * INTERVAL '5 days')
        + (cn.commit_no * INTERVAL '6 hours'),
    ((rc.repo_id * 3 + cn.commit_no - 1) % 50) + 1,
    (rc.repo_id * 7 + cn.commit_no * 3) % 300,
    (rc.repo_id * 2 + cn.commit_no * 5) % 120,
    (cn.commit_no % 8) + 1
FROM generate_series(1, 40) AS rc(repo_id)
CROSS JOIN generate_series(1, 15) AS cn(commit_no);

-- ============================================================================
-- 6. TAGS (40), RELEASES (40), ASSETS (80)
-- ============================================================================

INSERT INTO tags (tag_id, repo_id, name, commit_id)
SELECT
    repo_id,
    repo_id,
    'v1.0.0',
    (repo_id - 1) * 15 + 15
FROM generate_series(1, 40) AS gs(repo_id);

INSERT INTO releases
    (release_id, repo_id, tag_id, title, description, is_latest,
     is_published, published_at, user_id)
SELECT
    repo_id,
    repo_id,
    repo_id,
    'Release v1.0.0',
    'First stable release of the repository. Includes documentation and tests.',
    TRUE,
    TRUE,
    TIMESTAMP '2024-09-01 12:00:00' + (repo_id * INTERVAL '1 day'),
    ((repo_id * 3 - 1) % 50) + 1
FROM generate_series(1, 40) AS gs(repo_id);

INSERT INTO release_assets (release_id, file_name, download_url, size_bytes)
SELECT
    r.release_id,
    a.file_name,
    'https://downloads.example.com/releases/'
        || r.release_id || '/' || a.file_name,
    a.size_bytes
FROM generate_series(1, 40) AS r(release_id)
CROSS JOIN (
    VALUES
        ('source.zip', 1048576::BIGINT),
        ('checksums.txt', 2048::BIGINT)
) AS a(file_name, size_bytes);

-- ============================================================================
-- 7. MILESTONES (80) AND LABELS (120)
-- ============================================================================

INSERT INTO milestones (milestone_id, repo_id, title, due_date, state)
SELECT
    (r.repo_id - 1) * 2 + m.milestone_no,
    r.repo_id,
    (ARRAY['v1.0', 'v2.0'])[m.milestone_no],
    DATE '2025-01-15' + ((r.repo_id * 5 + m.milestone_no * 30) * INTERVAL '1 day'),
    CASE WHEN m.milestone_no = 1 THEN 'closed' ELSE 'open' END
FROM generate_series(1, 40) AS r(repo_id)
CROSS JOIN generate_series(1, 2) AS m(milestone_no);

INSERT INTO labels (label_id, repo_id, name, color, description)
SELECT
    (r.repo_id - 1) * 3 + l.label_no,
    r.repo_id,
    (ARRAY['bug', 'enhancement', 'documentation'])[l.label_no],
    (ARRAY['#d73a4a', '#a2eeef', '#0075ca'])[l.label_no],
    (ARRAY[
        'Something is not working',
        'New feature or request',
        'Improvements or additions to documentation'
    ])[l.label_no]
FROM generate_series(1, 40) AS r(repo_id)
CROSS JOIN generate_series(1, 3) AS l(label_no);

-- ============================================================================
-- 8. ISSUES (50) AND THEIR LINKS
-- ============================================================================

WITH issue_seed AS (
    SELECT
        row_number() OVER (ORDER BY repo_id, issue_number) AS issue_id,
        repo_id,
        issue_number
    FROM (
        SELECT r.repo_id, gs AS issue_number
        FROM generate_series(1, 40) AS r(repo_id)
        CROSS JOIN LATERAL generate_series(
            1,
            CASE WHEN r.repo_id <= 10 THEN 2 ELSE 1 END
        ) AS gs
    ) s
)
INSERT INTO issues
    (issue_id, repo_id, issue_number, author_id, milestone_id, title, body,
     state, state_reason, created_at, updated_at, closed_at)
SELECT
    i.issue_id,
    i.repo_id,
    i.issue_number,
    ((i.repo_id * 7 + i.issue_number - 1) % 50) + 1,
    CASE WHEN i.issue_number = 1 THEN (i.repo_id - 1) * 2 + 1 ELSE NULL END,
    (ARRAY[
        'Normalize issue label storage',
        'Improve error message for missing configuration',
        'Add pagination to the search endpoint',
        'Document the deployment workflow',
        'Investigate slow query on large repositories',
        'Support multiple reviewers per pull request',
        'Add validation for repository visibility',
        'Fix broken link in contributor guide',
        'Expose notification preferences in the API',
        'Add regression test for closed milestones'
    ])[((i.issue_id - 1) % 10) + 1],
    'This issue tracks a realistic sample problem for the Git hosting database.',
    CASE WHEN i.issue_id % 5 = 0 THEN 'closed' ELSE 'open' END,
    CASE WHEN i.issue_id % 5 = 0 THEN 'completed' ELSE NULL END,
    TIMESTAMP '2024-06-01 09:00:00' + (i.issue_id * INTERVAL '3 days'),
    TIMESTAMP '2024-06-01 09:00:00' + (i.issue_id * INTERVAL '3 days') + INTERVAL '1 day',
    CASE
        WHEN i.issue_id % 5 = 0
        THEN TIMESTAMP '2024-06-01 09:00:00' + (i.issue_id * INTERVAL '3 days') + INTERVAL '2 days'
        ELSE NULL
    END
FROM issue_seed i;

INSERT INTO issue_assignees (issue_id, user_id, assigned_at)
SELECT
    i.issue_id,
    ((i.issue_id * 3 + a.assignee_no * 7 - 1) % 50) + 1,
    TIMESTAMP '2024-06-05 09:00:00'
        + (i.issue_id * INTERVAL '1 day')
        + (a.assignee_no * INTERVAL '2 hours')
FROM generate_series(1, 50) AS i(issue_id)
CROSS JOIN generate_series(1, 2) AS a(assignee_no);

INSERT INTO issue_labels (issue_id, label_id)
SELECT
    i.issue_id,
    (i.repo_id - 1) * 3 + l.label_no
FROM issues i
CROSS JOIN generate_series(1, 2) AS l(label_no);

-- ============================================================================
-- 9. PULL REQUESTS (45) AND THEIR LINKS
-- ============================================================================

WITH pr_seed AS (
    SELECT
        row_number() OVER (ORDER BY repo_id, pr_number) AS pr_id,
        repo_id,
        pr_number
    FROM (
        SELECT r.repo_id, gs AS pr_number
        FROM generate_series(1, 40) AS r(repo_id)
        CROSS JOIN LATERAL generate_series(
            1,
            CASE WHEN r.repo_id <= 5 THEN 2 ELSE 1 END
        ) AS gs
    ) s
)
INSERT INTO pull_requests
    (pr_id, repo_id, pr_number, author_id, title, description, status, is_draft,
     source_branch_id, target_branch_id, milestone_id, merge_way, merged_by,
     merge_commit_id, created_at, updated_at, closed_at, merged_at)
SELECT
    p.pr_id,
    p.repo_id,
    p.pr_number,
    ((p.repo_id * 5 + p.pr_number - 1) % 50) + 1,
    (ARRAY[
        'Add schema migration for labels',
        'Improve access-control query',
        'Support pagination in review listing',
        'Fix merge status transition',
        'Add indexes for notification lookup',
        'Document the release workflow',
        'Validate same-repository branches',
        'Add tests for comment targets'
    ])[((p.pr_id - 1) % 8) + 1],
    'This pull request is sample data for the Git hosting database project.',
    CASE p.pr_id % 5
        WHEN 0 THEN 'merged'
        WHEN 1 THEN 'closed'
        WHEN 2 THEN 'reviewed'
        ELSE 'open'
    END,
    FALSE,
    (p.repo_id - 1) * 2 + 2,
    (p.repo_id - 1) * 2 + 1,
    CASE WHEN p.pr_number = 1 THEN (p.repo_id - 1) * 2 + 2 ELSE NULL END,
    CASE WHEN p.pr_id % 5 = 0 THEN (ARRAY['merge', 'squash', 'rebase'])[(p.pr_id % 3) + 1] END,
    CASE WHEN p.pr_id % 5 = 0 THEN ((p.repo_id * 9 - 1) % 50) + 1 END,
    CASE WHEN p.pr_id % 5 = 0 THEN (p.repo_id - 1) * 15 + 15 END,
    TIMESTAMP '2024-07-01 09:00:00' + (p.pr_id * INTERVAL '2 days'),
    TIMESTAMP '2024-07-01 09:00:00' + (p.pr_id * INTERVAL '2 days') + INTERVAL '1 day',
    CASE
        WHEN p.pr_id % 5 IN (0, 1)
        THEN TIMESTAMP '2024-07-01 09:00:00' + (p.pr_id * INTERVAL '2 days') + INTERVAL '2 days'
        ELSE NULL
    END,
    CASE
        WHEN p.pr_id % 5 = 0
        THEN TIMESTAMP '2024-07-01 09:00:00' + (p.pr_id * INTERVAL '2 days') + INTERVAL '2 days'
        ELSE NULL
    END
FROM pr_seed p;

INSERT INTO pull_request_assignees (pr_id, user_id, assigned_at)
SELECT
    pr_id,
    ((pr_id * 3 - 1) % 50) + 1,
    TIMESTAMP '2024-07-03 09:00:00' + (pr_id * INTERVAL '1 day')
FROM generate_series(1, 45) AS pr_id;

INSERT INTO review_requests (pr_id, reviewer_id, requested_at)
SELECT
    p.pr_id,
    ((p.author_id + rr.reviewer_offset - 1) % 50) + 1,
    p.created_at + INTERVAL '6 hours'
FROM pull_requests p
CROSS JOIN (VALUES (7), (14)) AS rr(reviewer_offset);

INSERT INTO pull_request_labels (pr_id, label_id)
SELECT
    p.pr_id,
    (p.repo_id - 1) * 3 + l.label_no
FROM pull_requests p
CROSS JOIN generate_series(1, 2) AS l(label_no);

INSERT INTO pull_request_commits (pr_id, commit_id)
SELECT
    p.pr_id,
    (p.repo_id - 1) * 15 + 14 + c.commit_offset
FROM pull_requests p
CROSS JOIN generate_series(0, 1) AS c(commit_offset);

INSERT INTO pull_request_issues (pr_id, issue_id)
SELECT
    p.pr_id,
    (
        SELECT i.issue_id
        FROM issues i
        WHERE i.repo_id = p.repo_id
        ORDER BY i.issue_id
        LIMIT 1
    )
FROM pull_requests p;

-- ============================================================================
-- 10. REVIEWS (90)
-- ============================================================================

INSERT INTO reviews
    (review_id, pr_id, reviewer_id, status, summary, created_at,
     updated_at, submitted_at)
SELECT
    (p.pr_id - 1) * 2 + r.review_no,
    p.pr_id,
    ((p.author_id + r.review_no * 7 - 1) % 50) + 1,
    (ARRAY['approved', 'changes_requested', 'commented'])[((p.pr_id + r.review_no) % 3) + 1],
    (ARRAY[
        'Looks good to me.',
        'Please add a test for the edge case.',
        'I left a few questions in the comments.',
        'The schema change is consistent with the design.'
    ])[((p.pr_id + r.review_no - 1) % 4) + 1],
    p.created_at + INTERVAL '8 hours',
    p.created_at + INTERVAL '9 hours',
    p.created_at + INTERVAL '9 hours'
FROM pull_requests p
CROSS JOIN generate_series(1, 2) AS r(review_no);

-- ============================================================================
-- 11. COMMENTS (250: 200 top-level + 50 replies)
-- ============================================================================

INSERT INTO comments
    (comment_id, author_id, issue_id, pr_id, review_id, commit_id,
     parent_comment_id, body, file_path, line_number, created_at, updated_at)
SELECT
    n,
    ((n * 3 - 1) % 50) + 1,
    CASE WHEN n % 4 = 0 THEN ((n - 1) % 50) + 1 END,
    CASE WHEN n % 4 = 1 THEN ((n - 1) % 45) + 1 END,
    CASE WHEN n % 4 = 2 THEN ((n - 1) % 90) + 1 END,
    CASE WHEN n % 4 = 3 THEN ((n - 1) % 600) + 1 END,
    NULL,
    (ARRAY[
        'Can you add a regression test for this case?',
        'I reproduced the issue on the latest main branch.',
        'The query plan looks better after the index change.',
        'This is blocked until the schema migration is merged.',
        'Thanks for the detailed explanation.',
        'Could we keep the old API for one more release?',
        'The notification count is now consistent.',
        'I added this to the next milestone.',
        'Please check the same-repository constraint here.',
        'The documentation has been updated.'
    ])[((n - 1) % 10) + 1],
    CASE WHEN n % 6 = 0 THEN 'src/main/java/App.java' END,
    CASE WHEN n % 6 = 0 THEN (n % 120) + 1 END,
    TIMESTAMP '2024-08-01 09:00:00' + (n * INTERVAL '1 hour'),
    TIMESTAMP '2024-08-01 09:00:00' + (n * INTERVAL '1 hour')
FROM generate_series(1, 200) AS n;

-- Replies inherit the target of their parent, satisfying the reply-target rule.
INSERT INTO comments
    (comment_id, author_id, issue_id, pr_id, review_id, commit_id,
     parent_comment_id, body, file_path, line_number, created_at, updated_at)
SELECT
    200 + r.reply_no,
    (p.author_id % 50) + 1,
    p.issue_id,
    p.pr_id,
    p.review_id,
    p.commit_id,
    p.comment_id,
    'Reply to comment #' || p.comment_id || ': agreed, I will follow up.',
    p.file_path,
    p.line_number,
    p.created_at + INTERVAL '1 hour',
    p.created_at + INTERVAL '1 hour'
FROM (
    SELECT *
    FROM comments
    WHERE comment_id BETWEEN 1 AND 50
) p
CROSS JOIN LATERAL (
    SELECT p.comment_id - 1 + 1 AS reply_no
) r;

-- ============================================================================
-- 12. NOTIFICATIONS (800)
-- ============================================================================

WITH numbered AS (
    SELECT
        gs AS n,
        ((gs - 1) % 40) + 1 AS repo_id
    FROM generate_series(1, 800) AS gs
),
subjects AS (
    SELECT
        n.n,
        n.repo_id,
        (
            SELECT min(i.issue_id)
            FROM issues i
            WHERE i.repo_id = n.repo_id
        ) AS issue_id,
        (
            SELECT min(p.pr_id)
            FROM pull_requests p
            WHERE p.repo_id = n.repo_id
        ) AS pr_id,
        (ARRAY[
            'assigned', 'mentioned', 'review_requested', 'reply',
            'author', 'subscribed', 'team_mention', 'state_change'
        ])[(n.n % 8) + 1] AS reason
    FROM numbered n
)
INSERT INTO notifications
    (notification_id, recipient_id, actor_id, repo_id, reason, title,
     issue_id, pr_id, commit_id, release_id, comment_id,
     is_read, is_saved, created_at, updated_at, last_read_at, done_at)
SELECT
    s.n,
    ((s.n * 7 - 1) % 50) + 1,
    ((s.n * 11 - 1) % 50) + 1,
    s.repo_id,
    s.reason,
    initcap(replace(s.reason, '_', ' ')) || ' on repository #' || s.repo_id,
    CASE WHEN s.reason IN ('review_requested', 'state_change') THEN NULL ELSE s.issue_id END,
    CASE WHEN s.reason IN ('review_requested', 'state_change') THEN s.pr_id ELSE NULL END,
    NULL,
    NULL,
    NULL,
    CASE WHEN s.n % 4 <> 0 THEN TRUE ELSE FALSE END,
    CASE WHEN s.n % 10 = 0 THEN TRUE ELSE FALSE END,
    TIMESTAMP '2024-09-01 08:00:00' + (s.n * INTERVAL '1 hour'),
    TIMESTAMP '2024-09-01 08:00:00' + (s.n * INTERVAL '1 hour'),
    CASE
        WHEN s.n % 4 <> 0
        THEN TIMESTAMP '2024-09-01 08:00:00' + (s.n * INTERVAL '1 hour') + INTERVAL '2 hours'
        ELSE NULL
    END,
    CASE
        WHEN s.n % 10 = 0
        THEN TIMESTAMP '2024-09-01 08:00:00' + (s.n * INTERVAL '1 hour') + INTERVAL '1 day'
        ELSE NULL
    END
FROM subjects s;

-- ============================================================================
-- 13. OPTIONAL EXTENSIONS: FOLLOWS (100), STARS (200), WATCHES (100)
-- ============================================================================

INSERT INTO follows (follower_id, followed_id)
SELECT
    follower_id,
    ((follower_id + follow_offset - 1) % 50) + 1
FROM (
    SELECT
        ((n - 1) % 50) + 1 AS follower_id,
        ((n - 1) / 50) + 1 AS follow_offset
    FROM generate_series(1, 100) AS n
) f;

INSERT INTO stars (user_id, repo_id, starred_at)
SELECT
    user_id,
    ((user_id - 1 + star_offset * 7) % 40) + 1,
    TIMESTAMP '2024-10-01 09:00:00'
        + (user_id * INTERVAL '1 day')
        + (star_offset * INTERVAL '3 hours')
FROM (
    SELECT
        ((n - 1) % 50) + 1 AS user_id,
        (n - 1) / 50 AS star_offset
    FROM generate_series(1, 200) AS n
) s;

INSERT INTO watches (user_id, repo_id)
SELECT
    user_id,
    ((user_id - 1 + watch_offset * 11) % 40) + 1
FROM (
    SELECT
        ((n - 1) % 50) + 1 AS user_id,
        ((n - 1) / 50) + 1 AS watch_offset
    FROM generate_series(1, 100) AS n
) w;

-- Advance identity sequences past the explicit sample IDs.
DO $$
DECLARE
    spec record;
    max_id BIGINT;
    seq_name TEXT;
BEGIN
    FOR spec IN
        SELECT * FROM (VALUES
            ('users', 'user_id'),
            ('organizations', 'org_id'),
            ('teams', 'team_id'),
            ('repositories', 'repo_id'),
            ('branches', 'branch_id'),
            ('commits', 'commit_id'),
            ('tags', 'tag_id'),
            ('releases', 'release_id'),
            ('milestones', 'milestone_id'),
            ('labels', 'label_id'),
            ('issues', 'issue_id'),
            ('pull_requests', 'pr_id'),
            ('reviews', 'review_id'),
            ('comments', 'comment_id'),
            ('notifications', 'notification_id')
        ) AS s(table_name, column_name)
    LOOP
        seq_name := pg_get_serial_sequence('public.' || spec.table_name, spec.column_name);
        EXECUTE format('SELECT COALESCE(max(%I), 0) FROM %I', spec.column_name, spec.table_name)
            INTO max_id;
        IF max_id > 0 THEN
            PERFORM setval(seq_name, max_id);
        END IF;
    END LOOP;
END $$;

ANALYZE;

COMMIT;

-- ============================================================================
-- End of Phase 6 sample data
-- ============================================================================
