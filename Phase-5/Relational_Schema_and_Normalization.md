# Phase 5 — Relational Schema and Normalization

**Project:** Git Hosting Service DBMS  
**Phase:** 5 — ERD-to-relational mapping, relational schema, and normalization  
**Target DBMS:** PostgreSQL 15 or newer

---

## 1. Scope and final table inventory

The Phase 4 ERD contains **16 entities** and **44 core relationships**. Of those
relationships, 11 are many-to-many and therefore become separate tables. The
three optional extension relationships (Follow, Star, Watch) are kept as three
clearly marked optional tables.

This gives:

| Category | Tables |
|---|---:|
| Strong entity tables | 8 |
| Weak entity tables | 8 |
| Core many-to-many relationship tables | 11 |
| **Core total** | **27** |
| Optional extension tables | 3 |
| **Total including optional extensions** | **30** |

Several Phase 2 traceability names were provisional. The names below are the
final names used from Phase 5 onward.

| ID | Final table | Kind | Source |
|---|---|---|---|
| T01 | `users` | strong entity | User |
| T02 | `organizations` | strong entity | Organization |
| T03 | `organization_members` | M:N relationship table | R3, with `role` and `joined_at` |
| T04 | `teams` | weak entity | Team, owned by Organization |
| T05 | `team_members` | M:N relationship table | R6, with `added_at` |
| T06 | `repositories` | strong entity | Repository |
| T07 | `repository_collaborators` | M:N relationship table | R7, with `permission` and `granted_at` |
| T08 | `team_repositories` | M:N relationship table | R8, with `permission` and `granted_at` |
| T09 | `branches` | weak entity | Branch, owned by Repository |
| T10 | `commits` | weak entity | Commit, owned by Repository |
| T11 | `tags` | weak entity | Tag, owned by Repository |
| T12 | `releases` | weak entity | Release, owned by Repository |
| T13 | `release_assets` | weak entity | ReleaseAsset, owned by Release |
| T14 | `milestones` | weak entity | Milestone, owned by Repository |
| T15 | `labels` | weak entity | Label, owned by Repository |
| T16 | `issues` | strong entity | Issue |
| T17 | `pull_requests` | strong entity | PullRequest |
| T18 | `issue_assignees` | M:N relationship table | R23, with `assigned_at` |
| T19 | `issue_labels` | M:N relationship table | R24 |
| T20 | `pull_request_assignees` | M:N relationship table | R32, with `assigned_at` |
| T21 | `review_requests` | M:N relationship table | R33, with `requested_at` |
| T22 | `pull_request_labels` | M:N relationship table | R34 |
| T23 | `pull_request_commits` | M:N relationship table | R31 |
| T24 | `pull_request_issues` | M:N relationship table | R35 |
| T25 | `reviews` | strong entity | Review |
| T26 | `comments` | strong entity | Comment |
| T27 | `notifications` | strong entity | Notification |
| T28 | `follows` | optional M:N relationship table | R45 |
| T29 | `stars` | optional M:N relationship table | R46, with `starred_at` |
| T30 | `watches` | optional M:N relationship table | R47 |

Name changes from the Phase 2 traceability table:

| Phase 2 planned name | Final name |
|---|---|
| `organization_members` | `organization_members` (unchanged) |
| `team_members` | `team_members` (unchanged) |
| `repo_user_access` | `repository_collaborators` |
| `repo_team_access` | `team_repositories` |
| `pull_requests` | `pull_requests` (unchanged) |
| `review_requests` | `review_requests` (unchanged) |
| `issue_labels` | `issue_labels` (unchanged) |
| `pull_request_labels` | `pull_request_labels` (unchanged) |

---

## 2. ERD-to-relational mapping

### 2.1 Mapping procedure

The mapping is applied in the following order. Each step is deterministic, so
the same ERD always produces the same 27 core tables.

1. **Strong entities** become tables. Each gets its surrogate primary key and
   column constraints.
2. **Weak entities** become tables with the owner's primary key as a foreign
   key. The weak entity keeps its own surrogate primary key; the partial key
   becomes `UNIQUE (owner_key, partial_key)`. `release_assets` is the one
   exception: it keeps the pure composite primary key
   `(release_id, file_name)`.
3. **1:1 relationships** put the foreign key on the mandatory side and add
   `UNIQUE` to enforce the 1:1 cardinality (Tag–Release, R15).
4. **1:N relationships** put the foreign key on the N side.
5. **M:N relationships** become junction tables with a composite primary key
   made from the two foreign keys. Relationship attributes are placed on the
   junction row.
6. **Recursive relationships** use a self-referencing foreign key (teams,
   repositories, comments).
7. **Exclusive-arc and multi-target relationships** use nullable foreign keys
   plus a `CHECK` constraint that limits how many target columns are set.
8. **Optional extensions** follow the same M:N rule and are kept separate from
   the core 27 tables.

### 2.2 Relationship-by-relationship mapping (R1–R47)

| Rel. | ERD relationship | Relational implementation | Key / cardinality detail |
|---|---|---|---|
| R1 | User owns Repositories | `repositories.owner_user_id` | Nullable FK. `CHECK` makes it mutually exclusive with `owner_org_id`. |
| R2 | Organization owns Repositories | `repositories.owner_org_id` | Nullable FK; same exclusive-arc `CHECK` as R1. |
| R3 | Users belong to Organizations | table `organization_members` | PK `(org_id, user_id)`; attributes `role`, `joined_at`. |
| R4 | Organization has Teams | `teams.org_id` | Identifying FK, `NOT NULL`. |
| R5 | Team has sub-teams | `teams.parent_team_id` plus composite FK `(org_id, parent_team_id)` | Self-reference; `UNIQUE (org_id, team_id)` is the FK target; composite FK keeps parent in same organization. |
| R6 | Users are members of Teams | table `team_members` | PK `(team_id, user_id)`; attribute `added_at`. |
| R7 | Users collaborate directly on Repositories | table `repository_collaborators` | PK `(repo_id, user_id)`; attributes `permission`, `granted_at`. |
| R8 | Teams have access to Repositories | table `team_repositories` | PK `(team_id, repo_id)`; attributes `permission`, `granted_at`. |
| R9 | Repository is forked from Repository | `repositories.forked_from_repo_id` | Nullable self-FK; `CHECK (forked_from_repo_id <> repo_id)`. |
| R10 | Repository has Branches | `branches.repo_id` | Identifying FK; `UNIQUE (repo_id, name)`, plus `UNIQUE (repo_id, branch_id)`. |
| R11 | Repository has Commits | `commits.repo_id` | Identifying FK; `UNIQUE (repo_id, hash)`, plus `UNIQUE (repo_id, commit_id)`. |
| R12 | User authors Commits | `commits.author_id` | Nullable (unregistered committer); no `UNIQUE`. |
| R13 | Repository has Tags | `tags.repo_id` | Identifying FK; `UNIQUE (repo_id, name)`, plus `UNIQUE (repo_id, tag_id)`. |
| R14 | Tag points to Commit | `tags.commit_id` plus composite FK `(repo_id, commit_id)` | Tag and commit must belong to the same repository. |
| R15 | Tag has Release | `releases.tag_id` plus composite FK `(repo_id, tag_id)` | `UNIQUE (tag_id)` on `releases` makes it 1:1. |
| R16 | Repository has Releases | `releases.repo_id` | Identifying FK. |
| R17 | User publishes Releases | `releases.user_id` | Mandatory FK; a draft or published release still has a publisher. |
| R18 | Release has Assets | `release_assets` | PK `(release_id, file_name)`; pure composite weak entity. |
| R19 | Repository defines Milestones and Labels | `milestones.repo_id`, `labels.repo_id` | Identifying FKs. Milestones get `UNIQUE (repo_id, milestone_id)` and `UNIQUE (repo_id, title)`; labels get `UNIQUE (repo_id, name)`. |
| R20 | Repository has Issues | `issues.repo_id` | `UNIQUE (repo_id, issue_number)` is the user-visible key. |
| R21 | User opens Issues | `issues.author_id` | Mandatory FK. |
| R22 | Milestone groups Issues | `issues.milestone_id` plus composite FK `(repo_id, milestone_id)` | Optional; both columns reference Milestone, and the composite keeps it in the same repository. |
| R23 | Users assigned to Issues | table `issue_assignees` | PK `(issue_id, user_id)`; attribute `assigned_at`. |
| R24 | Labels applied to Issues | table `issue_labels` | PK `(issue_id, label_id)`. Same-repository rule is a trigger because the junction has no `repo_id`. |
| R25 | Repository receives Pull Requests | `pull_requests.repo_id` | `UNIQUE (repo_id, pr_number)` is the user-visible key. |
| R26 | User opens Pull Requests | `pull_requests.author_id` | Mandatory FK. |
| R27 | Branch is source/target of Pull Requests | `pull_requests.source_branch_id`, `target_branch_id` | Source is a plain FK because it may live in a fork. Target uses composite FK `(repo_id, target_branch_id)` and `CHECK (source_branch_id <> target_branch_id)`. |
| R28 | User merges Pull Requests | `pull_requests.merged_by` | Nullable; part of the merge-record `CHECK`. |
| R29 | Commit is merge result of Pull Request | `pull_requests.merge_commit_id` plus composite FK `(repo_id, merge_commit_id)` | Nullable; non-null exactly when status is `merged`. |
| R30 | Milestone groups Pull Requests | `pull_requests.milestone_id` plus composite FK `(repo_id, milestone_id)` | Optional, same repository. |
| R31 | Pull Requests contain Commits | table `pull_request_commits` | PK `(pr_id, commit_id)`. |
| R32 | Users assigned to Pull Requests | table `pull_request_assignees` | PK `(pr_id, user_id)`; attribute `assigned_at`. |
| R33 | Pull Requests request reviews | table `review_requests` | PK `(pr_id, reviewer_id)`; attribute `requested_at`. Pending status is derived, not stored. |
| R34 | Labels applied to Pull Requests | table `pull_request_labels` | PK `(pr_id, label_id)`. Same-repository rule is a trigger. |
| R35 | Pull Requests fix Issues | table `pull_request_issues` | PK `(pr_id, issue_id)`. |
| R36 | Pull Request receives Reviews | `reviews.pr_id` | 1:N; no uniqueness on `(pr_id, reviewer_id)`. |
| R37 | User writes Reviews | `reviews.reviewer_id` | Mandatory FK; multiple reviews per user and PR are allowed. |
| R38 | User writes Comments | `comments.author_id` | Mandatory FK. |
| R39 | Comment targets Issue, PR, Review, or Commit | `comments.issue_id`, `pr_id`, `review_id`, `commit_id` | Four nullable FKs; `CHECK` requires exactly one non-null. |
| R40 | Comment replies to Comment | `comments.parent_comment_id` | Nullable self-FK; depth is unbounded in the model. |
| R41 | User receives Notifications | `notifications.recipient_id` | Mandatory FK. |
| R42 | User is actor behind Notifications | `notifications.actor_id` | Nullable FK. |
| R43 | Repository has Notifications | `notifications.repo_id` | Mandatory FK. |
| R44 | Notification has at most one subject and optional triggering comment | `notifications.issue_id`, `pr_id`, `commit_id`, `release_id`, `comment_id` | All nullable; `CHECK` limits subject columns to at most one. |
| R45 | Users follow Users | optional table `follows` | PK `(follower_id, followed_id)`; `CHECK (follower_id <> followed_id)`. |
| R46 | Users star Repositories | optional table `stars` | PK `(user_id, repo_id)`; attribute `starred_at`. |
| R47 | Users watch Repositories | optional table `watches` | PK `(user_id, repo_id)`. |

### 2.3 Special mapping cases

**Weak entities.** Seven weak entities use a surrogate primary key plus a
composite `UNIQUE` constraint for the partial key. This keeps foreign keys
narrow while preserving weak-entity identity:

| Weak entity | Surrogate PK | Partial-key uniqueness |
|---|---|---|
| `teams` | `team_id` | `UNIQUE (org_id, name)` |
| `branches` | `branch_id` | `UNIQUE (repo_id, name)` |
| `commits` | `commit_id` | `UNIQUE (repo_id, hash)` |
| `tags` | `tag_id` | `UNIQUE (repo_id, name)` |
| `releases` | `release_id` | `UNIQUE (repo_id, tag_id)` implied by `UNIQUE (tag_id)` |
| `milestones` | `milestone_id` | `UNIQUE (repo_id, title)` |
| `labels` | `label_id` | `UNIQUE (repo_id, name)` |
| `release_assets` | none | PK `(release_id, file_name)` |

**Same-owner constraints through composite foreign keys.** `UNIQUE
(owner_key, id)` is added to `teams`, `branches`, `commits`, `tags`, and
`milestones` so composite foreign keys can enforce "same organization" or "same
repository" without a trigger. `release_assets` uses its composite primary key
directly. Details are in Section 3.4.

**Exclusive arcs.** `repositories` has exactly one of `owner_user_id` and
`owner_org_id`; `comments` has exactly one of four target FKs; `notifications`
has at most one of four subject FKs. This is the relational form of the design
decision not to introduce an Account supertype or polymorphic keys.

**History is kept as rows.** `reviews` has no `UNIQUE (pr_id, reviewer_id)`.
`comments.parent_comment_id` is a self-FK, so reply depth is unbounded. Derived
values such as open-issue counts, follower counts, average review time, and
pending reviewers are not stored.

---

## 3. Complete relational schema

### 3.1 Reading the schema

- `PK` = primary key, `AK` = alternate unique key, `FK` = foreign key.
- All timestamps are `TIMESTAMP` without time zone, matching Phase 3.
- `DEFAULT CURRENT_TIMESTAMP` is written as `now()` in Phase 6.
- Referential actions are listed in Section 3.4; `ON UPDATE` is `NO ACTION`
  for every foreign key because all referenced keys are immutable surrogate
  keys or immutable composite surrogate keys.

### 3.2 Tables

#### T01 — `users`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `user_id` | `INT` | No | PK |
| `username` | `VARCHAR(39)` | No | AK, unique |
| `email` | `VARCHAR(255)` | No | AK, unique |
| `full_name` | `VARCHAR(100)` | Yes | |
| `bio` | `TEXT` | Yes | |
| `created_at` | `TIMESTAMP` | No | default current timestamp |

#### T02 — `organizations`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `org_id` | `INT` | No | PK |
| `org_name` | `VARCHAR(39)` | No | AK, unique |
| `description` | `TEXT` | Yes | |
| `logo_url` | `VARCHAR(500)` | Yes | |
| `web_link` | `VARCHAR(500)` | Yes | |
| `member_permission` | `VARCHAR(5)` | No | default `'read'`; `CHECK IN ('read','write','admin')` |
| `created_at` | `TIMESTAMP` | No | default current timestamp |

#### T03 — `organization_members`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `org_id` | `INT` | No | PK, FK → `organizations.org_id` |
| `user_id` | `INT` | No | PK, FK → `users.user_id` |
| `role` | `VARCHAR(6)` | No | `CHECK IN ('owner','member')` |
| `joined_at` | `TIMESTAMP` | No | |

PK `(org_id, user_id)`. A user joins an organization at most once. The rule
that an organization always has at least one owner (BR5) is a trigger because
it spans rows.

#### T04 — `teams`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `team_id` | `INT` | No | PK |
| `org_id` | `INT` | No | FK → `organizations.org_id` |
| `name` | `VARCHAR(100)` | No | |
| `description` | `TEXT` | Yes | |
| `privacy` | `VARCHAR(6)` | No | default `'closed'`; `CHECK IN ('secret','closed')` |
| `parent_team_id` | `INT` | Yes | part of composite self-FK |
| `created_at` | `TIMESTAMP` | No | default current timestamp |

AK `(org_id, name)` (partial key) and AK `(org_id, team_id)` (composite-FK
target). Composite self-FK `(org_id, parent_team_id)` → `teams(org_id,
team_id)` keeps a sub-team in its parent's organization. Cycle prevention
(BR6) is a trigger.

#### T05 — `team_members`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `team_id` | `INT` | No | PK, FK → `teams.team_id` |
| `user_id` | `INT` | No | PK, FK → `users.user_id` |
| `added_at` | `TIMESTAMP` | No | |

PK `(team_id, user_id)`.

#### T06 — `repositories`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `repo_id` | `INT` | No | PK |
| `owner_user_id` | `INT` | Yes | FK → `users.user_id`; AK with `name` |
| `owner_org_id` | `INT` | Yes | FK → `organizations.org_id`; AK with `name` |
| `name` | `VARCHAR(100)` | No | |
| `description` | `TEXT` | Yes | |
| `visibility` | `VARCHAR(7)` | No | `CHECK IN ('public','private')` |
| `forked_from_repo_id` | `INT` | Yes | self-FK → `repositories.repo_id` |
| `created_at` | `TIMESTAMP` | No | default current timestamp |

Constraints:

- AK `(owner_user_id, name)` and AK `(owner_org_id, name)` enforce BR2. Because
  the owner columns are nullable, these are SQL uniqueness constraints on the
  applicable owner subset, not formal relational candidate keys (see Section
  4.4).
- `CHECK ((owner_user_id IS NOT NULL) <> (owner_org_id IS NOT NULL))` enforces
  BR1.
- `CHECK (forked_from_repo_id IS NULL OR forked_from_repo_id <> repo_id)`
  enforces the no-self-fork part of BR4. Fork-cycle prevention is a trigger.

#### T07 — `repository_collaborators`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `repo_id` | `INT` | No | PK, FK → `repositories.repo_id` |
| `user_id` | `INT` | No | PK, FK → `users.user_id` |
| `permission` | `VARCHAR(5)` | No | `CHECK IN ('read','write','admin')` |
| `granted_at` | `TIMESTAMP` | No | |

PK `(repo_id, user_id)`.

#### T08 — `team_repositories`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `team_id` | `INT` | No | PK, FK → `teams.team_id` |
| `repo_id` | `INT` | No | PK, FK → `repositories.repo_id` |
| `permission` | `VARCHAR(5)` | No | `CHECK IN ('read','write','admin')` |
| `granted_at` | `TIMESTAMP` | No | |

PK `(team_id, repo_id)`. The rule that a team can receive access only to a
repository owned by its own organization, and only when the member belongs to
the organization (BR10), is a trigger because it spans several tables.

#### T09 — `branches`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `branch_id` | `INT` | No | PK |
| `repo_id` | `INT` | No | FK → `repositories.repo_id` |
| `name` | `VARCHAR(255)` | No | |

AK `(repo_id, name)` and AK `(repo_id, branch_id)`.

#### T10 — `commits`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `commit_id` | `INT` | No | PK |
| `repo_id` | `INT` | No | FK → `repositories.repo_id` |
| `hash` | `CHAR(40)` | No | |
| `message` | `TEXT` | No | |
| `committed_at` | `TIMESTAMP` | No | |
| `author_id` | `INT` | Yes | FK → `users.user_id` |
| `additions` | `INT` | Yes | `CHECK (additions IS NULL OR additions >= 0)` |
| `deletions` | `INT` | Yes | `CHECK (deletions IS NULL OR deletions >= 0)` |
| `files_changed` | `INT` | Yes | `CHECK (files_changed IS NULL OR files_changed >= 0)` |

AK `(repo_id, hash)` and AK `(repo_id, commit_id)`.

#### T11 — `tags`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `tag_id` | `INT` | No | PK |
| `repo_id` | `INT` | No | FK → `repositories.repo_id` |
| `name` | `VARCHAR(255)` | No | |
| `commit_id` | `INT` | No | part of composite FK |

AK `(repo_id, name)` and AK `(repo_id, tag_id)`. Composite FK `(repo_id,
commit_id)` → `commits(repo_id, commit_id)` guarantees the tagged commit is in
the same repository.

#### T12 — `releases`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `release_id` | `INT` | No | PK |
| `repo_id` | `INT` | No | FK → `repositories.repo_id`; part of composite FK |
| `tag_id` | `INT` | No | AK, unique; part of composite FK |
| `title` | `VARCHAR(200)` | No | |
| `description` | `TEXT` | Yes | |
| `is_latest` | `BOOLEAN` | No | default `FALSE` |
| `is_published` | `BOOLEAN` | No | default `FALSE` |
| `published_at` | `TIMESTAMP` | Yes | |
| `user_id` | `INT` | No | FK → `users.user_id` |

Constraints:

- AK `(tag_id)` enforces R15: a tag has at most one release. The composite FK
  `(repo_id, tag_id)` → `tags(repo_id, tag_id)` keeps release and tag in the
  same repository.
- `CHECK ((is_published AND published_at IS NOT NULL) OR (NOT is_published AND published_at IS NULL))`
  keeps publication state and publication time consistent.
- A partial unique index `UNIQUE (repo_id) WHERE is_latest` enforces at most one
  latest release per repository (BR17).

#### T13 — `release_assets`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `release_id` | `INT` | No | PK, FK → `releases.release_id` |
| `file_name` | `VARCHAR(255)` | No | PK |
| `download_url` | `VARCHAR(500)` | No | |
| `size_bytes` | `BIGINT` | No | `CHECK (size_bytes >= 0)` |

PK `(release_id, file_name)`. This is the pure composite weak-entity table.

#### T14 — `milestones`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `milestone_id` | `INT` | No | PK |
| `repo_id` | `INT` | No | FK → `repositories.repo_id` |
| `title` | `VARCHAR(200)` | No | |
| `due_date` | `DATE` | Yes | |
| `state` | `VARCHAR(6)` | No | `CHECK IN ('open','closed')` |

AK `(repo_id, title)` and AK `(repo_id, milestone_id)`.

#### T15 — `labels`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `label_id` | `INT` | No | PK |
| `repo_id` | `INT` | No | FK → `repositories.repo_id` |
| `name` | `VARCHAR(50)` | No | |
| `color` | `CHAR(7)` | No | `CHECK (color ~ '^#[0-9A-Fa-f]{6}$')` |
| `description` | `VARCHAR(200)` | Yes | |

AK `(repo_id, name)`.

#### T16 — `issues`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `issue_id` | `INT` | No | PK |
| `repo_id` | `INT` | No | FK → `repositories.repo_id` |
| `issue_number` | `INT` | No | |
| `author_id` | `INT` | No | FK → `users.user_id` |
| `milestone_id` | `INT` | Yes | part of composite FK |
| `title` | `VARCHAR(256)` | No | |
| `body` | `TEXT` | Yes | |
| `state` | `VARCHAR(6)` | No | `CHECK IN ('open','closed')` |
| `state_reason` | `VARCHAR(11)` | Yes | `CHECK IN ('completed','not_planned','reopened')` |
| `created_at` | `TIMESTAMP` | No | default current timestamp |
| `updated_at` | `TIMESTAMP` | No | `CHECK (updated_at >= created_at)` |
| `closed_at` | `TIMESTAMP` | Yes | |

Constraints:

- AK `(repo_id, issue_number)` enforces BR11.
- `CHECK ((state = 'closed') = (closed_at IS NOT NULL))` enforces BR15.
- `CHECK (closed_at IS NULL OR closed_at >= created_at)`.
- Composite FK `(repo_id, milestone_id)` → `milestones(repo_id,
  milestone_id)` keeps an issue's milestone in the same repository (BR16).

#### T17 — `pull_requests`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `pr_id` | `INT` | No | PK |
| `repo_id` | `INT` | No | FK → `repositories.repo_id` |
| `pr_number` | `INT` | No | |
| `author_id` | `INT` | No | FK → `users.user_id` |
| `title` | `VARCHAR(256)` | No | |
| `description` | `TEXT` | Yes | |
| `status` | `VARCHAR(8)` | No | `CHECK IN ('open','reviewed','merged','closed')` |
| `is_draft` | `BOOLEAN` | No | default `FALSE` |
| `source_branch_id` | `INT` | No | FK → `branches.branch_id` |
| `target_branch_id` | `INT` | No | part of composite FK |
| `milestone_id` | `INT` | Yes | part of composite FK |
| `merge_way` | `VARCHAR(6)` | Yes | `CHECK IN ('merge','squash','rebase')` |
| `merged_by` | `INT` | Yes | FK → `users.user_id` |
| `merge_commit_id` | `INT` | Yes | part of composite FK |
| `created_at` | `TIMESTAMP` | No | default current timestamp |
| `updated_at` | `TIMESTAMP` | No | `CHECK (updated_at >= created_at)` |
| `closed_at` | `TIMESTAMP` | Yes | |
| `merged_at` | `TIMESTAMP` | Yes | |

Constraints:

- AK `(repo_id, pr_number)` enforces BR11.
- `CHECK (source_branch_id <> target_branch_id)` enforces the distinct-branch
  part of BR14.
- Composite FK `(repo_id, target_branch_id)` → `branches(repo_id, branch_id)`
  keeps the target branch in the PR's repository. `source_branch_id` is a plain
  FK because a PR may come from a branch in a fork.
- Composite FK `(repo_id, milestone_id)` → `milestones(repo_id,
  milestone_id)` keeps the milestone in the same repository (BR16).
- Composite FK `(repo_id, merge_commit_id)` → `commits(repo_id, commit_id)`
  keeps the merge result in the same repository.
- Merge-record check (BR13): the four merge fields are all non-null exactly
  when `status = 'merged'`:
  `CHECK ((status = 'merged') = (merged_at IS NOT NULL AND merged_by IS NOT NULL AND merge_way IS NOT NULL AND merge_commit_id IS NOT NULL))`.
- Closure check:
  `CHECK ((status IN ('merged','closed')) = (closed_at IS NOT NULL))`.
- Timestamp checks: `closed_at` and `merged_at`, when present, are not earlier
  than `created_at`, and `merged_at` is present only for a merged PR.
- Status transitions and the "reviewed requires a submitted review" rule
  (BR28, BR29) are triggers; no valid `CHECK` can inspect prior state or another
  table.

#### T18 — `issue_assignees`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `issue_id` | `INT` | No | PK, FK → `issues.issue_id` |
| `user_id` | `INT` | No | PK, FK → `users.user_id` |
| `assigned_at` | `TIMESTAMP` | No | |

PK `(issue_id, user_id)`.

#### T19 — `issue_labels`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `issue_id` | `INT` | No | PK, FK → `issues.issue_id` |
| `label_id` | `INT` | No | PK, FK → `labels.label_id` |

PK `(issue_id, label_id)`. Same-repository membership is enforced by a trigger
on insert because the junction has no repository column (BR16).

#### T20 — `pull_request_assignees`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `pr_id` | `INT` | No | PK, FK → `pull_requests.pr_id` |
| `user_id` | `INT` | No | PK, FK → `users.user_id` |
| `assigned_at` | `TIMESTAMP` | No | |

PK `(pr_id, user_id)`.

#### T21 — `review_requests`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `pr_id` | `INT` | No | PK, FK → `pull_requests.pr_id` |
| `reviewer_id` | `INT` | No | PK, FK → `users.user_id` |
| `requested_at` | `TIMESTAMP` | No | |

PK `(pr_id, reviewer_id)`. Whether the request is still pending is derived by
comparing `requested_at` with submitted reviews; it is not stored.

#### T22 — `pull_request_labels`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `pr_id` | `INT` | No | PK, FK → `pull_requests.pr_id` |
| `label_id` | `INT` | No | PK, FK → `labels.label_id` |

PK `(pr_id, label_id)`. Same-repository membership is a trigger (BR16).

#### T23 — `pull_request_commits`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `pr_id` | `INT` | No | PK, FK → `pull_requests.pr_id` |
| `commit_id` | `INT` | No | PK, FK → `commits.commit_id` |

PK `(pr_id, commit_id)`.

#### T24 — `pull_request_issues`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `pr_id` | `INT` | No | PK, FK → `pull_requests.pr_id` |
| `issue_id` | `INT` | No | PK, FK → `issues.issue_id` |

PK `(pr_id, issue_id)`. A trigger checks that PR and issue belong to the same
repository.

#### T25 — `reviews`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `review_id` | `INT` | No | PK |
| `pr_id` | `INT` | No | FK → `pull_requests.pr_id` |
| `reviewer_id` | `INT` | No | FK → `users.user_id` |
| `status` | `VARCHAR(17)` | No | `CHECK IN ('approved','changes_requested','commented')` |
| `summary` | `TEXT` | Yes | |
| `created_at` | `TIMESTAMP` | No | default current timestamp |
| `updated_at` | `TIMESTAMP` | No | `CHECK (updated_at >= created_at)` |
| `submitted_at` | `TIMESTAMP` | Yes | `CHECK (submitted_at IS NULL OR submitted_at >= created_at)` |

No `UNIQUE (pr_id, reviewer_id)` exists: a reviewer may submit several reviews
on the same PR, and every one is a separate historical row (BR7, BR19). Review
authorship is covered by a trigger that compares `reviewer_id` with the PR
author (BR20).

#### T26 — `comments`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `comment_id` | `INT` | No | PK |
| `author_id` | `INT` | No | FK → `users.user_id` |
| `issue_id` | `INT` | Yes | FK → `issues.issue_id` |
| `pr_id` | `INT` | Yes | FK → `pull_requests.pr_id` |
| `review_id` | `INT` | Yes | FK → `reviews.review_id` |
| `commit_id` | `INT` | Yes | FK → `commits.commit_id` |
| `parent_comment_id` | `INT` | Yes | self-FK → `comments.comment_id` |
| `body` | `TEXT` | No | |
| `file_path` | `VARCHAR(500)` | Yes | paired with `line_number` |
| `line_number` | `INT` | Yes | `CHECK (line_number IS NULL OR line_number >= 1)` |
| `created_at` | `TIMESTAMP` | No | default current timestamp |
| `updated_at` | `TIMESTAMP` | No | `CHECK (updated_at >= created_at)` |

Constraints:

- `CHECK (num_nonnulls(issue_id, pr_id, review_id, commit_id) = 1)` enforces
  BR22.
- `CHECK ((file_path IS NULL) = (line_number IS NULL))` enforces BR24.
- `CHECK (parent_comment_id IS NULL OR parent_comment_id <> comment_id)`
  prevents a self-reply; matching the parent's target (BR23) is a trigger
  because it compares two rows.

#### T27 — `notifications`

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `notification_id` | `INT` | No | PK |
| `recipient_id` | `INT` | No | FK → `users.user_id` |
| `actor_id` | `INT` | Yes | FK → `users.user_id` |
| `repo_id` | `INT` | No | FK → `repositories.repo_id` |
| `reason` | `VARCHAR(16)` | No | `CHECK IN ('mentioned','review_requested','reply','assigned','author','subscribed','team_mention','state_change')` |
| `title` | `VARCHAR(256)` | No | |
| `issue_id` | `INT` | Yes | FK → `issues.issue_id` |
| `pr_id` | `INT` | Yes | FK → `pull_requests.pr_id` |
| `commit_id` | `INT` | Yes | FK → `commits.commit_id` |
| `release_id` | `INT` | Yes | FK → `releases.release_id` |
| `comment_id` | `INT` | Yes | FK → `comments.comment_id` |
| `is_read` | `BOOLEAN` | No | default `FALSE` |
| `is_saved` | `BOOLEAN` | No | default `FALSE` |
| `created_at` | `TIMESTAMP` | No | default current timestamp |
| `updated_at` | `TIMESTAMP` | No | `CHECK (updated_at >= created_at)` |
| `last_read_at` | `TIMESTAMP` | Yes | `CHECK (last_read_at IS NULL OR last_read_at >= created_at)` |
| `done_at` | `TIMESTAMP` | Yes | `CHECK (done_at IS NULL OR done_at >= created_at)` |

Constraints:

- `CHECK (num_nonnulls(issue_id, pr_id, commit_id, release_id) <= 1)` enforces
  BR25: a notification has at most one subject.
- `CHECK (NOT is_read OR last_read_at IS NOT NULL)` enforces the read/read-time
  rule.
- A trigger checks that any non-null subject belongs to `notifications.repo_id`
  and that a triggering comment exists on that subject. (A comment can also be
  a mention on a target in the same repository.)

#### T28 — `follows` (optional extension)

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `follower_id` | `INT` | No | PK, FK → `users.user_id` |
| `followed_id` | `INT` | No | PK, FK → `users.user_id` |

PK `(follower_id, followed_id)` and
`CHECK (follower_id <> followed_id)`. This supports the derived follower and
following counts.

#### T29 — `stars` (optional extension)

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `user_id` | `INT` | No | PK, FK → `users.user_id` |
| `repo_id` | `INT` | No | PK, FK → `repositories.repo_id` |
| `starred_at` | `TIMESTAMP` | No | default current timestamp |

PK `(user_id, repo_id)`.

#### T30 — `watches` (optional extension)

| Column | Type | Null | Key / constraint |
|---|---|---|---|
| `user_id` | `INT` | No | PK, FK → `users.user_id` |
| `repo_id` | `INT` | No | PK, FK → `repositories.repo_id` |

PK `(user_id, repo_id)`.

### 3.3 Integrity rules that span tables

Declarative constraints cover as much as possible. The following rules cannot
be expressed by a single-row `CHECK` or ordinary FK and are assigned to triggers
or views. They remain part of the relational schema even though Phase 8 will
write their procedural bodies.

| Rule | Why it cannot be a simple constraint | Declarative support | Procedural support |
|---|---|---|---|
| BR5: organization keeps at least one owner | Depends on the count of other membership rows | FK columns and `role` values | Trigger on `organization_members` delete/update |
| BR6: team hierarchy acyclic | Path check across many rows | Same-organization composite FK | Trigger on `teams.parent_team_id` |
| BR10: team grant matches organization and member belongs to it | Spans `teams`, `repositories`, `team_members` | PK/FKs on `team_repositories` | Trigger on `team_repositories` and `team_members` insert |
| BR16: labels belong to same repository | Junction lacks repository column | PK/FKs | Trigger on `issue_labels`, `pull_request_labels` |
| BR17: at most one latest release | Partial uniqueness, not row-local | Partial unique index on `releases(repo_id) WHERE is_latest` | — |
| BR20: reviewer is not PR author | Compares rows in two tables | FKs | Trigger on `review_requests`, `reviews` |
| BR23: reply target matches parent target | Compares two comment rows | Self-FK and self-reply `CHECK` | Trigger on `comments` |
| BR26, BR30: notifications for events | Side effect on other tables | Subject and recipient FKs | Triggers on assignee/review-request/comment and PR status updates |
| BR28, BR29: PR state transitions | Depends on previous state and review rows | `status` value `CHECK`, merge-record `CHECK` | Trigger on `pull_requests.status` |
| BR8, BR27, BR31: effective access and public read | Union of several access sources with rank | FKs and permission checks | View `effective_access` |

The remaining business rules are enforced directly by PK, FK, UNIQUE, NOT NULL,
CHECK, partial unique index, or referential actions in this schema.

### 3.4 Referential actions

#### Policy

The delete rules are grouped by meaning:

1. **CASCADE — owned or dependent rows.** If the owner row ceases to exist, rows
   that cannot exist without it are removed: junction rows, access grants,
   branches, commits, issues, PRs, reviews, comments, release assets, and
   notifications scoped to a repository. This also implements the weak-entity
   deletion rules from Phase 3.
2. **RESTRICT — preserved history and attribution.** Users who authored or
   reviewed content are never silently erased from history. Branches and commits
   referenced by PRs, tags, or releases are protected from direct deletion. An
   account is deactivated rather than deleted while such references exist; this
   matches BR9 and the SRS retention rule.
3. **SET NULL — optional associations.** Deleting the optional target leaves the
   main row alive. Examples are a fork losing its parent (BR4), an issue or PR
   losing its milestone, the parent team being removed, and a notification's
   actor or triggering comment disappearing.
4. **NO ACTION (deferrable) — internal historical references.** Some rows point
   at other rows inside the same repository (tag → commit, release → tag, PR →
   target branch/merge commit). Deleting one directly must be blocked because
   it would break history. However, deleting the whole repository must still
   work: PostgreSQL cascades all repository-owned rows in one statement, and a
   deferrable `NO ACTION` check succeeds once all rows are gone. This is
   deliberately different from `RESTRICT`, which can block a repository cascade.
5. **ON UPDATE NO ACTION — everywhere.** All referenced keys are surrogate keys
   (or composite keys containing only surrogate keys) and are immutable. There
   is no use case for changing an ID in place; a transfer is modeled by updating
   a nullable relationship, not a key.

For composite FKs that clear only one optional component, PostgreSQL 15's
column-list `SET NULL` is used, written as `SET NULL (column)`.

#### Full FK action matrix

Unless stated otherwise, `ON UPDATE` is `NO ACTION` for every row.

| Child table | FK column(s) | Parent table | ON DELETE | Reason |
|---|---|---|---|---|
| `organization_members` | `org_id` | `organizations` | CASCADE | Membership has no meaning after the organization is gone. |
| `organization_members` | `user_id` | `users` | CASCADE | Deleting an otherwise deletable account removes its memberships; historical content is protected by RESTRICT elsewhere. |
| `teams` | `org_id` | `organizations` | CASCADE | Team is a weak entity of Organization (R4). |
| `teams` | `(org_id, parent_team_id)` | `teams(org_id, team_id)` | SET NULL (`parent_team_id`) | Deleting a parent promotes its sub-teams to top-level teams while preserving them; `org_id` stays intact. |
| `team_members` | `team_id` | `teams` | CASCADE | Removing the team removes its memberships only. |
| `team_members` | `user_id` | `users` | CASCADE | Account removal clears team memberships; content stays protected by RESTRICT. |
| `repositories` | `owner_user_id` | `users` | RESTRICT | A repository cannot be orphaned or silently deleted with its owner (BR1). Transfer/delete repositories first. |
| `repositories` | `owner_org_id` | `organizations` | RESTRICT | An organization owning repositories cannot be deleted; repositories must be transferred or deleted first. |
| `repositories` | `forked_from_repo_id` | `repositories` | SET NULL | BR4: deleting an original repository leaves forks as independent originals. |
| `repository_collaborators` | `repo_id` | `repositories` | CASCADE | A direct grant has no meaning without the repository. |
| `repository_collaborators` | `user_id` | `users` | CASCADE | Deleting an account revokes its direct grants. |
| `team_repositories` | `team_id` | `teams` | CASCADE | A team grant disappears with the team. |
| `team_repositories` | `repo_id` | `repositories` | CASCADE | A team grant disappears with the repository. |
| `branches` | `repo_id` | `repositories` | CASCADE | Branch is a weak entity of Repository (R10). |
| `commits` | `repo_id` | `repositories` | CASCADE | Commit is a weak entity of Repository (R11). |
| `commits` | `author_id` | `users` | RESTRICT | Commit attribution is preserved history; nullable only for commits with no account. |
| `tags` | `repo_id` | `repositories` | CASCADE | Tag is a weak entity of Repository (R13). |
| `tags` | `(repo_id, commit_id)` | `commits(repo_id, commit_id)` | NO ACTION (deferrable) | A tag cannot lose its commit directly; a whole-repository cascade deletes both together. |
| `releases` | `repo_id` | `repositories` | CASCADE | Release is a weak entity of Repository (R16). |
| `releases` | `(repo_id, tag_id)` | `tags(repo_id, tag_id)` | NO ACTION (deferrable) | A release must keep its own-repository tag; direct tag deletion is blocked, repository cascade still succeeds. |
| `releases` | `user_id` | `users` | RESTRICT | Publisher attribution is preserved. |
| `release_assets` | `release_id` | `releases` | CASCADE | Asset is a weak entity of Release (R18). |
| `milestones` | `repo_id` | `repositories` | CASCADE | Milestone is a weak entity of Repository (R19). |
| `labels` | `repo_id` | `repositories` | CASCADE | Label is a weak entity of Repository (R19). |
| `issues` | `repo_id` | `repositories` | CASCADE | Issue belongs to the repository; deleting the repository deletes its issues. |
| `issues` | `author_id` | `users` | RESTRICT | Issue authorship is permanent history. |
| `issues` | `(repo_id, milestone_id)` | `milestones(repo_id, milestone_id)` | SET NULL (`milestone_id`) | Deleting a milestone ungroups its issues without deleting them. |
| `pull_requests` | `repo_id` | `repositories` | CASCADE | PR belongs to the target repository. |
| `pull_requests` | `author_id` | `users` | RESTRICT | PR authorship is permanent history. |
| `pull_requests` | `source_branch_id` | `branches` | NO ACTION (deferrable) | A branch used as a PR source cannot be deleted directly; same-repository cascades delete the PR and branch together. A fork with external open PRs cannot be deleted until those PRs are removed. |
| `pull_requests` | `(repo_id, target_branch_id)` | `branches(repo_id, branch_id)` | NO ACTION (deferrable) | Target-branch history is protected; direct branch deletion is blocked, repository cascade succeeds. |
| `pull_requests` | `(repo_id, milestone_id)` | `milestones(repo_id, milestone_id)` | SET NULL (`milestone_id`) | Deleting a milestone ungroups its PRs without deleting them. |
| `pull_requests` | `merged_by` | `users` | RESTRICT | Merge attribution is permanent history. |
| `pull_requests` | `(repo_id, merge_commit_id)` | `commits(repo_id, commit_id)` | NO ACTION (deferrable) | A merge commit cannot be removed while it records a merged PR; repository cascade still succeeds. |
| `issue_assignees` | `issue_id` | `issues` | CASCADE | Assignment row vanishes with the issue. |
| `issue_assignees` | `user_id` | `users` | RESTRICT | Assignment history is preserved; accounts are deactivated instead of deleted. |
| `issue_labels` | `issue_id` | `issues` | CASCADE | Label application vanishes with the issue. |
| `issue_labels` | `label_id` | `labels` | CASCADE | Deleting a label removes its applications from issues. |
| `pull_request_assignees` | `pr_id` | `pull_requests` | CASCADE | Assignment row vanishes with the PR. |
| `pull_request_assignees` | `user_id` | `users` | RESTRICT | Assignment history is preserved. |
| `review_requests` | `pr_id` | `pull_requests` | CASCADE | Request row vanishes with the PR. |
| `review_requests` | `reviewer_id` | `users` | RESTRICT | Request history is preserved; accounts are deactivated. |
| `pull_request_labels` | `pr_id` | `pull_requests` | CASCADE | Label application vanishes with the PR. |
| `pull_request_labels` | `label_id` | `labels` | CASCADE | Deleting a label removes its applications from PRs. |
| `pull_request_commits` | `pr_id` | `pull_requests` | CASCADE | Link row vanishes with the PR. |
| `pull_request_commits` | `commit_id` | `commits` | CASCADE | Link row vanishes with the commit; commit deletion itself is blocked by historical references where applicable. |
| `pull_request_issues` | `pr_id` | `pull_requests` | CASCADE | Link row vanishes with the PR. |
| `pull_request_issues` | `issue_id` | `issues` | CASCADE | Link row vanishes with the issue; the PR is not deleted. |
| `reviews` | `pr_id` | `pull_requests` | CASCADE | Reviews belong to the PR and are removed with the repository/PR. |
| `reviews` | `reviewer_id` | `users` | RESTRICT | Every review is kept (BR7); reviewer attribution cannot be erased. |
| `comments` | `author_id` | `users` | RESTRICT | Comment authorship is permanent history. |
| `comments` | `issue_id` | `issues` | CASCADE | BR22: a comment cannot become an orphan when its target disappears. |
| `comments` | `pr_id` | `pull_requests` | CASCADE | Same target-deletion rule (R39, BR22). |
| `comments` | `review_id` | `reviews` | CASCADE | Same target-deletion rule (R39, BR22). |
| `comments` | `commit_id` | `commits` | CASCADE | Same target-deletion rule (R39, BR22). |
| `comments` | `parent_comment_id` | `comments` | CASCADE | Deleting a parent removes its reply subtree so no reply references a missing parent. |
| `notifications` | `recipient_id` | `users` | RESTRICT | A notification cannot lose its recipient; accounts are deactivated. |
| `notifications` | `actor_id` | `users` | SET NULL | If a deletable actor disappears, the notification remains with no actor. |
| `notifications` | `repo_id` | `repositories` | CASCADE | Notifications are scoped to a repository and disappear with it (R43). |
| `notifications` | `issue_id` | `issues` | CASCADE | Notification about a deleted subject is removed. |
| `notifications` | `pr_id` | `pull_requests` | CASCADE | Notification about a deleted subject is removed. |
| `notifications` | `commit_id` | `commits` | CASCADE | Notification about a deleted subject is removed. |
| `notifications` | `release_id` | `releases` | CASCADE | Notification about a deleted subject is removed. |
| `notifications` | `comment_id` | `comments` | SET NULL | The triggering comment is only a source pointer; the notification record survives its removal. |
| `follows` | `follower_id` | `users` | CASCADE | Follow preference is not historical content. |
| `follows` | `followed_id` | `users` | CASCADE | Follow preference is not historical content. |
| `stars` | `user_id` | `users` | CASCADE | Star is a user preference. |
| `stars` | `repo_id` | `repositories` | CASCADE | Star disappears with the repository. |
| `watches` | `user_id` | `users` | CASCADE | Watch is a user preference. |
| `watches` | `repo_id` | `repositories` | CASCADE | Watch disappears with the repository. |

**Repository deletion path.** Deleting a `repositories` row cascades to its
owned branches, commits, tags, releases, release assets, milestones, labels,
issues, pull requests, and notifications. PR children and issue children then
cascade in turn. Deferrable internal `NO ACTION` references are checked after
the cascades and therefore do not block deletion of the repository as a whole.
Because `repositories.owner_user_id` and `repositories.owner_org_id` are
RESTRICT, deleting a user or organization never starts this cascade; a
repository must be explicitly deleted or transferred first.

**Retention consequence.** A user account with historical content (repository
ownership, issues, PRs, reviews, comments, releases, authored commits, or
preserved assignment/request rows) cannot be hard-deleted. This is intentional:
the SRS says accounts are deactivated and history stays. A user who has only
memberships, grants, follows, stars, or watches can be deleted and those
access/preference rows cascade.

---

## 4. Functional dependencies

### 4.1 Notation

- `X → Y` means X functionally determines Y.
- `all` means every non-key attribute of that table.
- Nullable attributes produce conditional dependencies: `milestone_id → repo_id`
  means "when `milestone_id` is non-null, all rows with that milestone have the
  same `repo_id`".
- Trivial dependencies (`X → X`) and dependencies implied by transitivity
  through another listed determinant are omitted.
- A candidate key is a minimal determinant, so each candidate key determines
  every attribute in its table.

### 4.2 Functional dependencies for every table

| Table | Candidate keys | Additional nontrivial FDs / notes | Normal form |
|---|---|---|---|
| `users` | `{user_id}`, `{username}`, `{email}` | Each key determines all other columns. No other determinants. | BCNF |
| `organizations` | `{org_id}`, `{org_name}` | Both keys determine all other columns. | BCNF |
| `organization_members` | `{org_id, user_id}` | `(org_id, user_id) → role, joined_at`. | BCNF |
| `teams` | `{team_id}`, `{org_id, name}` | `team_id → all`; `(org_id, name) → all`. | BCNF |
| `team_members` | `{team_id, user_id}` | `(team_id, user_id) → added_at`. | BCNF |
| `repositories` | `{repo_id}` | `repo_id → all`. Conditional uniqueness of `(owner, name)` is discussed in 4.4. | BCNF |
| `repository_collaborators` | `{repo_id, user_id}` | `(repo_id, user_id) → permission, granted_at`. | BCNF |
| `team_repositories` | `{team_id, repo_id}` | `(team_id, repo_id) → permission, granted_at`. | BCNF |
| `branches` | `{branch_id}`, `{repo_id, name}` | `branch_id → repo_id, name`; `(repo_id, name) → branch_id`. | BCNF |
| `commits` | `{commit_id}`, `{repo_id, hash}` | Each key determines all other columns. | BCNF |
| `tags` | `{tag_id}`, `{repo_id, name}` | `tag_id → all`; `(repo_id, name) → all`. Cross-table FD `commit_id → repo_id` (when non-null; here always non-null) has a prime right side. | 3NF, not BCNF |
| `releases` | `{release_id}`, `{tag_id}` | `release_id → all`; `tag_id → all`. The cross-table FD `tag_id → repo_id` is harmless because `tag_id` is a candidate key. | BCNF |
| `release_assets` | `{release_id, file_name}` | `(release_id, file_name) → download_url, size_bytes`. | BCNF |
| `milestones` | `{milestone_id}`, `{repo_id, title}` | Each key determines all other columns. | BCNF |
| `labels` | `{label_id}`, `{repo_id, name}` | Each key determines all other columns. | BCNF |
| `issues` | `{issue_id}`, `{repo_id, issue_number}` | Each key determines all other columns. Cross-table FD `milestone_id → repo_id` (when non-null) has prime right side. | 3NF, not BCNF |
| `pull_requests` | `{pr_id}`, `{repo_id, pr_number}` | Each key determines all other columns. Cross-table FDs `target_branch_id → repo_id`, `milestone_id → repo_id`, `merge_commit_id → repo_id` (when non-null) have prime right side. `source_branch_id` does not determine the target repo because source may be in a fork. | 3NF, not BCNF |
| `issue_assignees` | `{issue_id, user_id}` | `(issue_id, user_id) → assigned_at`. | BCNF |
| `issue_labels` | `{issue_id, label_id}` | All columns are key columns. | BCNF |
| `pull_request_assignees` | `{pr_id, user_id}` | `(pr_id, user_id) → assigned_at`. | BCNF |
| `review_requests` | `{pr_id, reviewer_id}` | `(pr_id, reviewer_id) → requested_at`. | BCNF |
| `pull_request_labels` | `{pr_id, label_id}` | All columns are key columns. | BCNF |
| `pull_request_commits` | `{pr_id, commit_id}` | All columns are key columns. | BCNF |
| `pull_request_issues` | `{pr_id, issue_id}` | All columns are key columns. | BCNF |
| `reviews` | `{review_id}` | `review_id → all`. `(pr_id, reviewer_id)` is deliberately **not** unique (BR19), so it is not a determinant. | BCNF |
| `comments` | `{comment_id}` | `comment_id → all`. No other column or pair determines a comment. | BCNF |
| `notifications` | `{notification_id}` | `notification_id → all`. Cross-table FDs from each optional subject to `repo_id` are discussed in 4.3 and Section 6; they make this table a documented 3NF exception under strict universal-relation analysis. | Intentional redundancy |
| `follows` | `{follower_id, followed_id}` | All columns are key columns. | BCNF |
| `stars` | `{user_id, repo_id}` | `(user_id, repo_id) → starred_at`. | BCNF |
| `watches` | `{user_id, repo_id}` | All columns are key columns. | BCNF |

### 4.3 Cross-table dependencies carried by owner keys

Some child tables store both an owner key (`repo_id`) and a reference to
another row that already belongs to a repository. This creates a functional
dependency that comes from another table rather than from the child row alone.
The cases are:

| Child table | Inherited dependency | Carried attribute | Normal-form effect |
|---|---|---|---|
| `tags` | `commit_id → commits.repo_id` | `tags.repo_id` | `repo_id` is prime because it is part of candidate key `(repo_id, name)`. Therefore the table is in 3NF but not BCNF. |
| `issues` | `milestone_id → milestones.repo_id` (when not null) | `issues.repo_id` | `repo_id` is prime via `(repo_id, issue_number)`. 3NF, not BCNF. `repo_id` is still required for issues without a milestone. |
| `pull_requests` | `target_branch_id → branches.repo_id`, `milestone_id → milestones.repo_id`, `merge_commit_id → commits.repo_id` (when non-null) | `pull_requests.repo_id` | `repo_id` is prime via `(repo_id, pr_number)`. 3NF, not BCNF. `repo_id` is required even when optional targets are null. |
| `releases` | `tag_id → tags.repo_id` | `releases.repo_id` | `tag_id` is itself a candidate key because of `UNIQUE (tag_id)`, so the table remains in BCNF. |
| `notifications` | Each of `issue_id`, `pr_id`, `commit_id`, `release_id` → its repository ID (when not null) | `notifications.repo_id` | `repo_id` is not part of any candidate key of `notifications`, while one subject can have many notifications. Under strict universal-relation analysis this violates 3NF. It is retained as a justified, controlled redundancy (Section 6). |

Why the carried keys were not removed:

- `repo_id` is part of the weak-entity identity of tags, branches, commits,
  milestones, labels, and releases.
- It enables composite foreign keys that make cross-repository mismatches
  impossible (`tags → commits`, `issues → milestones`, `releases → tags`,
  `pull_requests → target branch`).
- Optional relationships cannot supply the repository for rows where they are
  null (an issue without a milestone still needs `repo_id`; a notification can
  have no subject).
- Removing the column would push same-repository checks into triggers, which is
  weaker than a declarative FK and costs an extra join in every ownership query.

The dependency cannot drift because the composite FK guarantees that the
carried `repo_id` equals the referenced row's repository. For notifications,
where the subject is optional and one of four tables, a trigger enforces that
any non-null subject is in `notifications.repo_id`.

### 4.4 Nullable uniqueness is not a candidate key

`repositories` has `UNIQUE (owner_user_id, name)` and `UNIQUE (owner_org_id,
name)`. In SQL, `NULL` values are distinct for a normal unique constraint, so a
row with `owner_user_id = NULL` does not participate in the first uniqueness
comparison, and one with `owner_org_id = NULL` does not participate in the
second. That is exactly the wanted behavior: a user-owned repository has a
non-null user owner and participates in the user uniqueness rule; an
organization-owned repository has a non-null organization owner and
participates in the organization rule.

These constraints enforce BR2, but neither pair is a formal candidate key of
the whole relation because candidate-key columns cannot be null. The only formal
candidate key of `repositories` is `repo_id`. Conditional uniqueness "for each
non-null owner, `name` is unique" is still a legitimate design and does not
introduce a partial dependency.

The same reasoning applies to nullable unique-like business keys on optional
relationships; for example, `milestone_id` is not a key of `issues` even though
each issue has at most one milestone.

### 4.5 Normal-form summary

- **26 tables** are in BCNF.
- **`tags`, `issues`, and `pull_requests`** are in 3NF but not BCNF because of
  the prime-attribute cross-table dependencies in Section 4.3.
- **`notifications`** is the single documented 3NF exception, justified as
  intentional denormalization in Section 6.
- No table is below 3NF, and every decomposition used to reach this state is
  demonstrated in Section 5.

---

## 5. Normalization proofs

Two independent flat workbooks are normalized below. Both start from an
unnormalized relation (repeating groups inside a row) and are carried through
1NF, 2NF, and 3NF/BCNF.

### 5.1 Proof A — repository/issue workbook

#### Step 0: Unnormalized relation (`ISSUE_SHEET_UNF`)

One row represents a repository issue, but the assignee list and label list are
repeating groups inside the row:

```text
ISSUE_SHEET_UNF (
  repo_id, repo_name, repo_owner_username, repo_visibility,
  issue_number, issue_title, issue_state,
  issue_created_at, issue_closed_at,
  author_id, author_username, author_email,
  milestone_id, milestone_title, milestone_due_date, milestone_state,
  assignees[ ], labels[ ]
)
```

Sample row:

| repo_id | repo_name | issue_number | issue_title | author | milestone | assignees[ ] | labels[ ] |
|---|---|---|---|---|---|---|---|
| 10 | git-db | 7 | Normalize issue labels | `(21, alice, alice@example.com)` | `(3, v1.0, 2026-05-01, open)` | `[(21, alice, 2026-01-02), (22, bob, 2026-01-03)]` | `[(1, bug, #d73a4a)]` |

The repeating groups make the row non-atomic, so it is not in 1NF. Updating a
label color would require editing every issue row that mentions that label, and
deleting an assignee would delete or rewrite issue facts.

#### Step 1: First normal form

Split the repeating groups into separate relations. Keeping one attribute domain
per relation gives the assignee branch:

```text
ISSUE_ASSIGNEE_1NF (
  repo_id, repo_name, repo_owner_username, repo_visibility,
  issue_number, issue_title, issue_state,
  issue_created_at, issue_closed_at,
  author_id, author_username, author_email,
  milestone_id, milestone_title, milestone_due_date, milestone_state,
  assignee_id, assignee_username, assignee_email, assigned_at
)
PK: (repo_id, issue_number, assignee_id)
```

The label branch is analogous:

```text
ISSUE_LABEL_1NF (
  repo_id, repo_name, repo_owner_username, repo_visibility,
  issue_number, issue_title, issue_state,
  issue_created_at, issue_closed_at,
  author_id, author_username, author_email,
  milestone_id, milestone_title, milestone_due_date, milestone_state,
  label_id, label_name, label_color
)
PK: (repo_id, issue_number, label_id)
```

Both relations are now atomic (1NF) but contain redundant copies of repository,
user, issue, and milestone facts.

Functional dependencies in `ISSUE_ASSIGNEE_1NF` (the label branch has the same
shape with label attributes in place of assignee attributes):

```text
repo_id                                  → repo_name, repo_owner_username, repo_visibility
(repo_id, issue_number)                  → issue_title, issue_state, issue_created_at,
                                            issue_closed_at, author_id, milestone_id
(repo_id, issue_number, assignee_id)     → assigned_at
author_id                                → author_username, author_email
assignee_id                              → assignee_username, assignee_email
milestone_id                             → milestone_title, milestone_due_date, milestone_state
```

#### Step 2: Second normal form

The primary key is composite, so every non-key attribute must depend on the
**whole** key. The violating partial dependencies are:

- `repo_id → repo_name, repo_owner_username, repo_visibility` (only part of the key)
- `(repo_id, issue_number) → issue_title, issue_state, timestamps, author_id, milestone_id` (does not need `assignee_id`)
- `assignee_id → assignee_username, assignee_email` (only part of the key)
- `assigned_at` is the only assignee-branch attribute that needs the full key.

Decomposition removes the partial dependencies:

```text
REPOSITORIES_2NF (
  repo_id PK, repo_name, repo_owner_username, repo_visibility
)

ISSUES_2NF (
  repo_id, issue_number, issue_title, issue_state,
  issue_created_at, issue_closed_at,
  author_id, author_username, author_email,
  milestone_id, milestone_title, milestone_due_date, milestone_state,
  PK (repo_id, issue_number)
)

ISSUE_ASSIGNEES_2NF (
  repo_id, issue_number, assignee_id, assigned_at,
  PK (repo_id, issue_number, assignee_id),
  FK (repo_id, issue_number) → ISSUES_2NF,
  FK assignee_id → USERS
)

ASSIGNEE_2NF (
  assignee_id PK, assignee_username, assignee_email
)
```

Now every non-key attribute depends on the whole key of its relation. The
label branch decomposes similarly into `ISSUE_LABELS_2NF` and `LABELS_2NF`.

#### Step 3: Third normal form / BCNF

`ISSUES_2NF` still has transitive dependencies through non-key attributes:

- `(repo_id, issue_number) → author_id → author_username, author_email`
- `(repo_id, issue_number) → milestone_id → milestone_title, milestone_due_date, milestone_state`

The repository relation holds owner identity through a username; unifying
author and assignee profiles gives one `users` table instead of separate
role-specific copies. The milestone facts move out:

```text
USERS (
  user_id PK, username, email, full_name, bio, created_at
)

REPOSITORIES (
  repo_id PK, owner_user_id, owner_org_id, name,
  description, visibility, forked_from_repo_id, created_at
)

MILESTONES (
  milestone_id PK, repo_id, title, due_date, state
)

ISSUES (
  issue_id PK, repo_id, issue_number, author_id, milestone_id,
  title, body, state, state_reason, created_at, updated_at, closed_at
)

ISSUE_ASSIGNEES (
  issue_id, user_id, assigned_at,
  PK (issue_id, user_id)
)
```

`ISSUE_LABELS` and `LABELS` are produced by the same 3NF step on the label
branch. The final tables are in 3NF; `users`, `repositories`, `milestones`,
`issue_assignees`, `labels`, and `issue_labels` are in BCNF. `issues` is in 3NF
with the documented prime-attribute cross-table dependency `milestone_id →
repo_id`; it is not BCNF, and Section 4.3 explains why the owner key is retained.
In the full schema, `issues` uses surrogate `issue_id` plus the business key
`(repo_id, issue_number)`; both are candidate keys.

Anomalies removed:

| Anomaly | Before normalization | After normalization |
|---|---|---|
| Update | Changing a label color or user email edits many rows | One row in `labels` or `users` |
| Insertion | Cannot add a repository with no issue, or a user with no issue | Independent rows in `repositories`, `users`, `milestones` |
| Deletion | Removing the last issue erased the only copy of repository/user/milestone facts | Facts stay in their own tables |

### 5.2 Proof B — release workbook

#### Step 0: Unnormalized relation (`RELEASE_SHEET_UNF`)

One row represents a release, but its downloadable assets are a repeating group:

```text
RELEASE_SHEET_UNF (
  release_id, title, description, is_latest, is_published, published_at,
  repo_id, repo_name, repo_visibility,
  tag_id, tag_name, commit_hash, commit_message,
  publisher_id, publisher_username, publisher_email,
  assets[ ]
)
```

Sample row:

| release_id | title | tag | commit | publisher | assets[ ] |
|---|---|---|---|---|---|
| 4 | Version 1.2 | `(8, v1.2.0)` | `(ab12..., Fix index)` | `(21, alice, alice@example.com)` | `[(app.zip, /dl/app.zip, 1048576), (notes.txt, /dl/notes.txt, 2048)]` |

The `assets[ ]` cell contains several file records in one field, violating 1NF
and duplicating release data for every asset.

#### Step 1: First normal form

Flatten one asset per row and use the composite key:

```text
RELEASE_ASSET_1NF (
  release_id, title, description, is_latest, is_published, published_at,
  repo_id, repo_name, repo_visibility,
  tag_id, tag_name, commit_hash, commit_message,
  publisher_id, publisher_username, publisher_email,
  file_name, download_url, size_bytes
)
PK: (release_id, file_name)
```

Functional dependencies:

```text
release_id                     → title, description, is_latest, is_published,
                                 published_at, repo_id, tag_id, publisher_id
(release_id, file_name)        → download_url, size_bytes
repo_id                        → repo_name, repo_visibility
tag_id                         → tag_name, commit_hash, commit_message, repo_id
(repo_id, commit_hash)         → commit_message
publisher_id                   → publisher_username, publisher_email
```

#### Step 2: Second normal form

Every non-key attribute must depend on both parts of
`(release_id, file_name)`. All release, repository, tag, commit, and publisher
attributes depend only on `release_id`, so they are partial dependencies. Only
download URL and size depend on the full key:

```text
RELEASES_2NF (
  release_id PK, title, description, is_latest, is_published, published_at,
  repo_id, repo_name, repo_visibility,
  tag_id, tag_name, commit_hash, commit_message,
  publisher_id, publisher_username, publisher_email
)

RELEASE_ASSETS (
  release_id, file_name, download_url, size_bytes,
  PK (release_id, file_name),
  FK release_id → RELEASES_2NF
)
```

#### Step 3: Third normal form / BCNF

`RELEASES_2NF` has several transitive chains:

- `release_id → repo_id → repo_name, repo_visibility`
- `release_id → tag_id → tag_name, commit_hash, commit_message` (and
  `(repo_id, commit_hash) → commit_message`, so commit facts are split from tags)
- `release_id → publisher_id → publisher_username, publisher_email`

Decompose along those chains:

```text
REPOSITORIES (repo_id PK, name, visibility, ...)
COMMITS      (commit_id PK, repo_id, hash, message, ...; AK (repo_id, hash))
TAGS         (tag_id PK, repo_id, name, commit_id, ...)
USERS        (user_id PK, username, email, ...)
RELEASES     (release_id PK, repo_id, tag_id UNIQUE, title, description,
              is_latest, is_published, published_at, user_id)
RELEASE_ASSETS ((release_id, file_name) PK, download_url, size_bytes, ...)
```

All non-key attributes of `releases` now depend on candidate keys only. The
candidate keys of `releases` are `{release_id}` and `{tag_id}`; the inherited
dependency `tag_id → repo_id` has a candidate key on its left, so `releases`
remains in BCNF. `tags` has the prime-attribute dependency `commit_id → repo_id`
described in Section 4.3 and is in 3NF (not BCNF). The final surrogate IDs
(`commit_id`, `repo_id`, `tag_id`) are introduced as immutable keys for the
foreign keys; they do not change the dependency structure.

Anomalies removed:

| Anomaly | Before normalization | After normalization |
|---|---|---|
| Update | Renaming a repository or publisher edits every asset row | One row in `repositories` or `users` |
| Insertion | A tag or commit cannot exist until it has an asset | Independent `tags` and `commits` rows |
| Deletion | Removing the last asset deletes release, tag, commit, and publisher facts | Removing an asset touches only `release_assets` |
| Redundancy | Every asset repeats the entire release description and publisher email | Facts stored once; assets reference `release_id` |

### 5.3 Conclusion of the proofs

Both workbooks are decomposed without loss of information: every step replaces
a relation by projections on determinants and can be rejoined on those
determinants. Every final relation is in at least 3NF. The only non-BCNF
relations are the three tables with a carried owner key whose right side is
prime (`tags`, `issues`, `pull_requests`), and the single documented
denormalization (`notifications.repo_id`) explained next.

---

## 6. Intentional denormalization

### 6.1 `notifications.repo_id`

`notifications` stores a mandatory `repo_id` while also storing one optional
subject foreign key chosen from `issue_id`, `pr_id`, `commit_id`, or
`release_id`. Each non-null subject already belongs to a repository, so
`subject_id → repo_id` is a cross-table functional dependency. Because one
issue (or PR, commit, release) can generate many notifications, the subject
column is not a candidate key of `notifications`; `repo_id` is therefore a
non-prime attribute determined by a non-key attribute.

**Why it is kept:**

1. R43 requires every notification to belong to a repository, and R44 allows a
   notification to have no subject at all. A subjectless notification has no
   other source for its repository.
2. Notification queries ("all unread notifications in repository X") and the
   repository cascade need a direct, indexed `repo_id`.
3. Without the column, finding a notification's repository would require four
   outer joins or a `COALESCE` over four tables, and a notification with no
   subject could not satisfy R43.
4. The redundancy is controlled: the referenced subject is restricted to one of
   the four target tables by `CHECK`, and a trigger verifies that any non-null
   subject belongs to `notifications.repo_id`. Therefore the copied value can
   never disagree with the subject's real repository.

**Cost:** every subject insert/update must pass the consistency trigger, and
there is one extra integer plus FK index per notification. **Accepted trade-off:**
faster repository-scoped notification queries and a simple R43 constraint at the
cost of one controlled copy.

### 6.2 Carried owner keys in same-repository child tables

`tags.repo_id`, `issues.repo_id`, and `pull_requests.repo_id` are not accidental
copies. They are part of weak-entity ownership and are required by the
composite foreign keys that enforce same-repository integrity. As shown in
Section 4.3:

- `repo_id` is prime in each table (it is part of an alternate candidate key), so
  these tables remain in **3NF**; they are not BCNF only because the inherited
  determinant sits outside the table.
- `releases.repo_id` remains in **BCNF** because `tag_id` is a candidate key.
- The value cannot drift: the composite FK points at a row with the same owner,
  and a mismatching pair is rejected by the database.

Splitting these tables further to remove `repo_id` would either lose the weak
owner identity or force same-repository checks into triggers, which is a weaker
guarantee than the declarative composite FKs required by BR14, BR16, and BR17.

### 6.3 What is deliberately not stored

| Value | Why not stored | How it is obtained |
|---|---|---|
| Organization member/owner counts, repository issue counts, stars, watchers, forks | Derived aggregates can drift and are not needed for row-level constraints | `COUNT` views / queries |
| Effective repository permission | Permission is the maximum of several sources (BR8, BR27, BR31) | `effective_access` view using `UNION` and permission rank |
| Pending reviewer status | Derived from `ReviewRequest.requested_at` versus submitted `Review` rows | `LEFT JOIN` / `NOT EXISTS` view |
| PR lines added, deleted, files changed, review counts, comment counts | Aggregates over related commits/reviews/comments | `SUM` / `COUNT` over the normalized rows |
| Issue age and closing time | Time-dependent values | `now() - created_at`, `closed_at - created_at` |
| Comment edited flag | Derived from timestamp comparison | `updated_at > created_at` |
| Notification age and done status | Derived from timestamps | `now() - created_at`, `done_at IS NOT NULL` |

`repositories.owner_user_id` and `owner_org_id` are **not** duplicated owner
data: at most one is non-null, and the pair is the relational encoding of the
exclusive owner arc BR1. `releases.is_latest` is a chosen operational
designation, not a derivable count; the partial unique index prevents two
latest releases from existing. `notifications.title` is the event's stored
notification text, not a copy of a mutable subject title, so it is a snapshot
rather than redundant derived data.

---

## 7. Phase 5 completeness check

| Phase 5 requirement | Where addressed |
|---|---|
| ERD-to-relational mapping showing each step | Section 2.1 and the R1–R47 table in 2.2 |
| Complete relational schema with PKs, FKs, unique keys, checks | Section 3.2, T01–T30 |
| Referential actions (CASCADE, RESTRICT, SET NULL) and reasons for each | Section 3.4 full FK action matrix |
| Functional dependencies for every table | Section 4.2, all 30 tables; cross-table dependencies in 4.3; nullable keys in 4.4 |
| Normalization proof from at least two unnormalized/1NF tables to 3NF/BCNF | Section 5, Proof A (issue workbook) and Proof B (release workbook) |
| Any intentional denormalization, with justification | Section 6, especially `notifications.repo_id` |
| Business rules that need triggers/views are preserved and identified | Section 3.2 checks and Section 3.3 table |
| Optional extension tables accounted for | T28–T30 and R45–R47; clearly marked optional |



