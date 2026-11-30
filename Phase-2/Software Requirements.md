# Software Requirements Document: Git Hosting Service DBMS

Group G-01: Muhammad Subhani (BCSF25M005) and Abdur Rehman Imran (BCSF25M013).

This SRS-lite specifies a relational database for the core of a Git hosting service: users, organizations, teams, repositories, issues, pull requests, reviews, comments, labels, releases and notifications. It also defines how the database will be shown correct through constraints, SQL queries and tests.

## 1. Introduction

### 1.1 Purpose

This document states **what the database must store, enforce and answer**. The schema, SQL scripts and tests are designed from it and checked against it through the traceability matrix in Section 10.

### 1.2 Scope

**In scope:** ER design, a normalized schema with primary keys, foreign keys, UNIQUE and CHECK constraints, SQL implementation, sample data, hand-written queries, testing and design documentation.

**Out of scope:** any application layer (web, desktop, API), a real Git engine (no file content, push, pull, clone, diff or merge), login and sessions, sending email or push messages, CI/CD, wikis, project boards, billing, webhooks, real-time updates, replication and sharding.

### 1.3 Intended audience

Anyone who needs to understand, build, check, use or extend the database: students and instructors, database designers and developers, testers, analysts and project managers, and future maintainers or readers who want to reuse the design as a reference. No prior knowledge of this project is assumed; the key terms are defined below.

### 1.4 Key terms

| Term                  | Meaning in this project                                                                                                                |
| --------------------- | -------------------------------------------------------------------------------------------------------------------------------------- |
| **Repository**        | A record of a code project owned by exactly one user or one organization, with a public or private setting. No file content is stored. |
| **Fork**              | A repository that points to the repository it was copied from.                                                                         |
| **Pull request (PR)** | A proposed merge from a source branch to a target branch, with a state: open, reviewed, merged or closed.                              |
| **Review**            | A reviewer's verdict on a PR: approved, changes requested or commented.                                                                |
| **Effective access**  | A user's access to a repository after combining ownership, organization membership, team grants and direct grants.                     |
| **Notification**      | A stored record of a mention, review request, reply or issue assignment, marked read or unread.                                        |
| **FR / BR / NFR**     | Functional requirement / business rule / non-functional requirement.                                                                   |
| **MoSCoW**            | Priority scale: **Must** (database is incomplete without it), **Should** (important), **Could** (optional extra).                      |

### 1.5 Problem and objectives

Git hosting looks simple, but underneath is a web of relationships: people belong to organizations and teams, teams get access to repositories, and repositories hold issues, pull requests, reviews, comments and notifications. The value lies in these links. A loosely designed database repeats data, allows orphaned records, accepts invalid states and cannot reliably answer "who can write to this repository?"

The project has five objectives:

- **OBJ-1 Model collaboration** with correct keys and relationships for all entities.
- **OBJ-2 Enforce access control**, directly or through a team, so "who can do what" is answerable from the schema.
- **OBJ-3 Keep history** of who opened, reviewed, commented on and released what, and when.
- **OBJ-4 Support analysis**: open PRs, pending reviews, unread notifications, team activity.
- **OBJ-5 Demonstrate sound design**: normalization, constraints, hand-written SQL and tests on sample data.

## 2. Users and access

There is no application layer, so everyone works with the data **through SQL**. Repository permissions are ordered **Read < Write < Admin**.

| Role                             | What they do with the data                                      | Normal access                |
| -------------------------------- | --------------------------------------------------------------- | ---------------------------- |
| **Contributors**                 | Open issues and PRs, comment, receive notifications             | Read, or Write where granted |
| **Maintainers and reviewers**    | Review PRs, merge, publish releases                             | Write                        |
| **Organization and team admins** | Manage teams, memberships and repository grants                 | Admin                        |
| **Repository owners**            | Create repositories, grant access to others                     | Admin on own repositories    |
| **Project managers (analysts)**  | Run read-only reports on issues, PRs, reviews and notifications | Read                         |
| **Database administrators**      | Design, load and test the database                              | Full                         |

A person's access to a repository can come from only **four sources**: owning it, belonging to the owning organization, belonging to a team that was granted it, or being granted it directly. One user can have several sources at once, and the database must count that user **once** (FR-09, BR-05).

## 3. Data sources

A real Git host gets its data from user actions in forms and settings pages. This project has no application layer, so it **models** that data on public platforms such as GitHub and Codeberg and **generates invented sample data** by SQL scripts: accounts, organizations and teams; user-owned, organization-owned and forked repositories; issues, PRs, reviews and comments that follow realistic review flows; releases; and the notifications those events would raise. No real personal data is used.

## 4. Functional requirements

"The system" means the database with its schema, constraints and queries.

**Accounts, ownership and access**

| ID        | Requirement                                                                                                                                          | Priority |
| --------- | ---------------------------------------------------------------------------------------------------------------------------------------------------- | -------- |
| **FR-01** | Store user accounts with a unique username and a unique email.                                                                                       | Must     |
| **FR-02** | Store organizations with a unique name.                                                                                                              | Must     |
| **FR-03** | Store teams that belong to exactly one organization, with a name unique within that organization.                                                    | Must     |
| **FR-04** | Record team membership as a many-to-many link between users and teams, with a role and join date.                                                    | Must     |
| **FR-05** | Store repositories, each owned by exactly one user or organization, with a public or private setting.                                                | Must     |
| **FR-06** | Prevent two repositories under the same owner from having the same name.                                                                             | Must     |
| **FR-07** | Let a repository reference the repository it was forked from.                                                                                        | Should   |
| **FR-08** | Store access grants to individual users and to teams, each with a permission level (read, write or admin).                                           | Must     |
| **FR-09** | Determine a user's effective access to a repository from ownership, organization membership, team grants and direct grants, counting each user once. | Must     |

**Issues, milestones and labels**

| ID        | Requirement                                                                                      | Priority |
| --------- | ------------------------------------------------------------------------------------------------ | -------- |
| **FR-10** | Store issues in a repository with author, title, body, state (open or closed) and creation time. | Must     |
| **FR-11** | Allow an issue to have zero or more assignees.                                                   | Must     |
| **FR-12** | Store milestones per repository; an issue references at most one.                                | Should   |
| **FR-13** | Store labels that can be applied to any number of issues and pull requests.                      | Must     |

**Pull requests, reviews, comments and releases**

| ID        | Requirement                                                                                                                             | Priority |
| --------- | --------------------------------------------------------------------------------------------------------------------------------------- | -------- |
| **FR-14** | Store pull requests with author, source branch, target branch and state.                                                                | Must     |
| **FR-15** | Limit PR state to open, reviewed, merged or closed, and record the merge or close time.                                                 | Must     |
| **FR-16** | Record review requests linking a PR to each reviewer asked.                                                                             | Must     |
| **FR-17** | Store reviews with a verdict, and keep every review a reviewer submits (for example, an approval after an earlier request for changes). | Must     |
| **FR-18** | Store comments on exactly one target: an issue, a pull request or a review.                                                             | Must     |
| **FR-19** | Let a comment reply to another comment, with reply chains of any depth that can be read back in order.                                  | Must     |
| **FR-20** | Store releases tied to a Git tag name, with title, notes, publisher and publication time.                                               | Should   |

**Notifications and reports**

| ID        | Requirement                                                                                                              | Priority |
| --------- | ------------------------------------------------------------------------------------------------------------------------ | -------- |
| **FR-21** | Store a notification for each mention, review request, reply and issue assignment, with recipient, type and read flag.   | Must     |
| **FR-22** | Report each user's unread notifications, counted by type.                                                                | Must     |
| **FR-23** | List a repository's open PRs with their authors and the reviewers who have not responded, including PRs with no reviews. | Must     |
| **FR-24** | List the open issues assigned to a user, with their labels.                                                              | Should   |
| **FR-25** | Report the average time from PR creation to first review, per repository.                                                | Should   |
| **FR-26** | Report review and PR activity per team.                                                                                  | Could    |
| **FR-27** | Report the number of open issues per repository.                                                                         | Should   |

**Integrity and testing**

| ID        | Requirement                                                                                                                                                                                                        | Priority |
| --------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | -------- |
| **FR-28** | Reject invalid data, including unknown states, duplicate names under one owner and repositories without an owner.                                                                                                  | Must     |
| **FR-29** | Define a delete and update rule for every foreign key so no orphaned records remain. When a user leaves a team, remove only the access that came through it and keep the user's past issues, comments and reviews. | Must     |
| **FR-30** | Ship with sample data that exercises every relationship and edge case in this document.                                                                                                                            | Should   |

## 5. Data requirements

### 5.1 What is stored

Volumes are **design assumptions** for sizing the schema and test data, not measurements.

| Data                           | Key content                              | Retention                                                     | Sample volume                      |
| ------------------------------ | ---------------------------------------- | ------------------------------------------------------------- | ---------------------------------- |
| Users                          | username, email, display name            | While the account exists; history stays after removal         | 15 to 25                           |
| Organizations                  | name                                     | While it exists                                               | 3 to 4                             |
| Teams and memberships          | team name, organization, role, join date | Membership deleted on leaving                                 | 6 to 8 teams, 20 to 40 memberships |
| Repositories                   | owner, name, visibility, fork parent     | Life of the owner                                             | 12 to 20                           |
| Access grants (user and team)  | repository, grantee, permission          | Deleted when revoked                                          | 30 to 50                           |
| Issues, assignees, milestones  | author, title, state, assignees          | **Permanent**                                                 | 40 to 60 issues                    |
| Pull requests, review requests | author, branches, state, reviewers       | **Permanent**                                                 | 25 to 40                           |
| Reviews                        | verdict, reviewer, time                  | **Permanent**                                                 | 40 to 70                           |
| Comments                       | target, author, body, parent, time       | **Permanent**                                                 | 100 to 150                         |
| Labels and label links         | name, colour, labelled items             | Links deleted with the label                                  | 8 to 12 labels, 60 to 100 links    |
| Releases                       | tag, title, notes, publisher, time       | **Permanent**                                                 | 8 to 12                            |
| Notifications                  | recipient, type, source, read flag, time | Read items may be purged after 90 days (assumed); unread kept | 150 to 250                         |

In a real system comments and notifications dominate. This project uses a single database and is sized so every query can be tested on the sample set and reasoned about at 100,000 rows per major table (NFR-01).

### 5.2 Allowed values

| Field                 | Allowed values                                   |
| --------------------- | ------------------------------------------------ |
| Issue state           | open, closed                                     |
| Pull request state    | open, reviewed, merged, closed                   |
| Review verdict        | approved, changes requested, commented           |
| Notification type     | mention, review request, reply, issue assignment |
| Permission level      | read, write, admin                               |
| Repository visibility | public, private                                  |

Required fields: every repository has an owner; every issue, PR, review and comment has an author; every comment has a target; every release has a publisher and a tag name.

## 6. Business rules

These are the real-world policies the database must make impossible to break.

| ID        | Rule                                                                                                                                                                           | Affects                    |
| --------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | -------------------------- |
| **BR-01** | A repository has **exactly one owner**: a user or an organization, never both, never neither.                                                                                  | FR-05, FR-28               |
| **BR-02** | Repository names are **unique per owner**; different owners may reuse a name.                                                                                                  | FR-06, FR-28               |
| **BR-03** | A PR moves **open → reviewed → merged**, and may be **closed** from open or reviewed. **Merged is final.** A closed PR may be reopened. A merge is allowed only from reviewed. | FR-14, FR-15               |
| **BR-04** | A PR author **cannot be asked to review, or review, their own PR**.                                                                                                            | FR-16, FR-17               |
| **BR-05** | A user with access from several sources is **counted once**, with the **highest permission** among them.                                                                       | FR-08, FR-09               |
| **BR-06** | Removing a user from a team **removes only the access that came through that team**. Their past issues, comments and reviews remain.                                           | FR-04, FR-29               |
| **BR-07** | **Every review is kept.** A reviewer may review the same PR several times; the latest is their current standing.                                                               | FR-17, FR-23               |
| **BR-08** | A reply must be on the **same target** as the comment it answers, cannot reply to itself, and reply chains cannot loop.                                                        | FR-18, FR-19               |
| **BR-09** | A notification is created **once per event per recipient** and starts as unread.                                                                                               | FR-21, FR-22               |
| **BR-10** | An issue **assignee must have at least read access** to the issue's repository.                                                                                                | FR-09, FR-11               |
| **BR-11** | A release tag name is **unique within a repository**.                                                                                                                          | FR-20                      |
| **BR-12** | A repository cannot be a fork of itself, and fork chains cannot loop.                                                                                                          | FR-07                      |
| **BR-13** | A team may be granted access only to repositories **owned by its own organization**.                                                                                           | FR-03, FR-08               |
| **BR-14** | A PR's source and target branches must differ within one repository. A merge or close time exists only when the state is merged or closed.                                     | FR-14, FR-15               |
| **BR-15** | Timestamps are never in the future, and a reply, review or closure is never earlier than the item it refers to.                                                                | FR-28                      |
| **BR-16** | No duplicates in link tables: one membership per user per team, one label per issue or PR, one assignee per issue, one reviewer per review request.                            | FR-04, FR-11, FR-13, FR-16 |

## 7. Non-functional requirements

Targets suit a **single-instance relational database** at course scale. Sizes are to be checked later with generated data.

| ID         | Area         | Requirement                                                                                                                                               |
| ---------- | ------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **NFR-01** | Performance  | The open-PR query (FR-23) returns in **under 1 second** with 100,000 PRs and 500,000 reviews and review requests.                                         |
| **NFR-02** | Performance  | The effective-access query (FR-09) returns in **under 1 second** with 100,000 users and 1,000,000 access and membership rows.                             |
| **NFR-03** | Performance  | The unread-count query (FR-22) returns in **under 500 ms** with 1,000,000 notifications.                                                                  |
| **NFR-04** | Performance  | Every foreign key and every join or filter column in the sample queries is **indexed**.                                                                   |
| **NFR-05** | Integrity    | **Every relationship** is a foreign key with an explicit delete and update rule; no orphaned row exists after any test.                                   |
| **NFR-06** | Integrity    | Invalid states, duplicates and missing owners are rejected **by the database** through CHECK, UNIQUE and NOT NULL constraints.                            |
| **NFR-07** | Integrity    | Multi-row changes (such as merging a PR and creating its notifications) run in **one transaction**.                                                       |
| **NFR-08** | Integrity    | The same query on the same data always returns the **same result**, whatever the insertion order.                                                         |
| **NFR-09** | Security     | **Least-privilege roles** exist: an analyst role with read-only access to reporting data, and a maintainer role that writes only to collaboration tables. |
| **NFR-10** | Security     | No passwords, tokens or session data are stored.                                                                                                          |
| **NFR-11** | Privacy      | Sample data contains **no real personal data**.                                                                                                           |
| **NFR-12** | Security     | Private-repository membership and access data is readable only by roles that need it.                                                                     |
| **NFR-13** | Backup       | A scripted full backup and a tested restore exist; restoring the sample database takes under 15 minutes (assumed target).                                 |
| **NFR-14** | Backup       | The database can be **rebuilt from scripts** (schema, then sample data) in one run.                                                                       |
| **NFR-15** | Availability | A single instance without high availability; downtime during a restore is acceptable.                                                                     |
| **NFR-16** | Scalability  | The schema tolerates **100,000 rows per major table** without redesign.                                                                                   |
| **NFR-17** | Portability  | Scripts use **standard SQL** where possible; DBMS-specific features are marked in comments.                                                               |

## 8. Use cases

With no application layer, "the system" is the database and actors use it through SQL.

| ID        | Use case                           | Actor                   | Key flow                                                                                                                                                                                                  | FRs                       |
| --------- | ---------------------------------- | ----------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------- |
| **UC-01** | Open a pull request                | Contributor             | Create a PR with source and target branches and request reviewers; each reviewer is notified.                                                                                                             | FR-14, 16, 21             |
| **UC-02** | Fork a repository                  | Contributor             | Create a repository that points to its parent.                                                                                                                                                            | FR-05, 07                 |
| **UC-03** | Handle an issue                    | Contributor, Maintainer | Open an issue, add labels and assignees, discuss in comments, then close it. Assignments and replies create notifications; an assignee without read access is rejected (BR-10).                           | FR-10, 11, 13, 18, 19, 21 |
| **UC-04** | Check unread notifications         | Any user                | Count unread notifications by type. A user with none gets zero counts, not an error.                                                                                                                      | FR-21, 22                 |
| **UC-05** | Review a pull request              | Reviewer                | Submit a verdict; the PR moves from open to reviewed and the author is notified. A request for changes followed by an approval keeps both reviews (BR-07). The author cannot review their own PR (BR-04). | FR-16, 17, 18, 21         |
| **UC-06** | Merge a pull request               | Maintainer              | From the reviewed state, with write access, set merged and record the merge time and notifications in one transaction. Merging from open or closed is rejected (BR-03).                                   | FR-15, 21                 |
| **UC-07** | Publish a release                  | Maintainer              | Record a tag name, title and notes; a duplicate tag in the repository is rejected.                                                                                                                        | FR-20                     |
| **UC-08** | Manage team membership             | Admin                   | Add or remove a user. Only access that came through the team changes; direct access stays and the user is still counted once. Past work is kept (BR-06).                                                  | FR-03, 04, 29             |
| **UC-09** | Grant repository access            | Admin                   | Give a user or team read, write or admin permission.                                                                                                                                                      | FR-08, 09                 |
| **UC-10** | Find who can write to a repository | Admin, Project manager  | Run the effective-access query: one row per user with write or admin access and their highest permission.                                                                                                 | FR-09                     |
| **UC-11** | Run collaboration reports          | Project manager         | Run the reporting queries (Q-01, Q-04 to Q-07). Read-only.                                                                                                                                                | FR-23 to 27               |

## 9. Assumptions, constraints and risks

### 9.1 Assumptions

- **A-01** One relational DBMS will be chosen in design. It supports foreign keys, CHECK constraints, triggers, transactions and recursive queries (`WITH RECURSIVE`).
- **A-02** The volumes in Section 5.1 are assumptions, not measurements.
- **A-03** Branches and Git tags are stored as **names only**; the database does not check them against a real Git repository.
- **A-04** Every actor works through SQL, and roles (NFR-09) are database roles.
- **A-05** Read notifications may be purged after 90 days; unread ones are kept.
- **A-06** Permissions are ordered read < write < admin. Organization owners hold admin on the organization's repositories; an ordinary member has no access unless a team or direct grant gives it.
- **A-07** Organization membership is stored as a link between users and organizations with a role (owner or member), added as `organization_members` in the logical design. FR-09 cannot be answered without it.
- **A-08** A "merged" state is only recorded; no merge is performed.
- **A-09** All timestamps are stored in UTC.

### 9.2 Constraints

- A single-semester course project by two people, limited to the database itself.
- No application layer and no real Git engine.
- One relational DBMS on a single instance; no replication, sharding or high availability.
- Tables, constraints and queries are hand-designed and hand-written by the group.
- Sample data is invented (NFR-11).
- All scripts and documents live in one shared Git repository with commits from both members.
- The traceability matrix (Section 10) is kept up to date as work proceeds.

### 9.3 Risks

| ID       | Risk                                                                                                                                                                                          | Rating | Mitigation                                                                                                                                                   |
| -------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **R-01** | Rules that span several rows (state transitions, reply and fork loops, assignee access, same-organization team grants) cannot be simple CHECK constraints and may be skipped or done wrongly. | High   | Decide early which rules need triggers, mark them as DBMS-specific, and write a failing test for each before implementing it (T-04, T-05, T-08, T-11, T-15). |
| **R-02** | The effective-access query double-counts users or misses a source of access.                                                                                                                  | High   | Fix the permission order and organization link early (A-06, A-07) and test every combination of sources (T-06).                                              |
| **R-03** | The two-person team falls behind or splits work unevenly.                                                                                                                                     | Medium | Review each other's work and drop Could and Should items first (FR-26, FR-12).                                                                               |
| **R-04** | Performance is never tested at scale, or sample data is too small to expose faults.                                                                                                           | Medium | Write a data-generation script early and run T-24 with query plans.                                                                                          |

## 10. Traceability

This section links every requirement to the table, query or test that satisfies it. All names are **planned** (design intent, not yet built) and may change in logical design. Status moves from Planned to Built to Verified as work is finished. Any requirement with no test, or test with no requirement, is a gap to fix before submission.

### 10.1 Planned tables

| Entity       | Tables                                                 |
| ------------ | ------------------------------------------------------ |
| User         | `users`                                                |
| Organization | `organizations`, `organization_members`                |
| Team         | `teams`, `team_members`                                |
| Repository   | `repositories`, `repo_user_access`, `repo_team_access` |
| Issue        | `issues`, `issue_assignees`, `milestones`              |
| Pull request | `pull_requests`, `review_requests`                     |
| Review       | `reviews`                                              |
| Comment      | `comments`                                             |
| Label        | `labels`, `issue_labels`, `pull_request_labels`        |
| Release      | `releases`                                             |
| Notification | `notifications`                                        |

### 10.2 Queries

| ID       | Query                                                                                                          | Satisfies |
| -------- | -------------------------------------------------------------------------------------------------------------- | --------- |
| **Q-01** | Open PRs of a repository with author and non-responding reviewers (outer joins, so PRs with no reviews appear) | FR-23     |
| **Q-02** | Effective access to a repository: one row per user with their highest permission                               | FR-09     |
| **Q-03** | Unread notification count per user, by type                                                                    | FR-22     |
| **Q-04** | Open issues assigned to a user, with labels                                                                    | FR-24     |
| **Q-05** | Average time from PR creation to first review, per repository                                                  | FR-25     |
| **Q-06** | Review and PR activity per team                                                                                | FR-26     |
| **Q-07** | Open issue count per repository, including repositories with none                                              | FR-27     |
| **Q-08** | Comment thread read back in order, for reply chains of any depth (recursive)                                   | FR-19     |

### 10.3 Tests

| ID       | Test (expected result)                                                                                                                                                           |
| -------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **T-01** | Duplicate username, email, organization name, or repository name under one owner is rejected; the same team or repository name in a different organization or owner is accepted. |
| **T-02** | Duplicate team membership is rejected. Removing a member deletes only the membership and keeps the user's issues, comments and reviews.                                          |
| **T-03** | A repository with no owner, or with both a user and an organization owner, is rejected.                                                                                          |
| **T-04** | A repository cannot be a fork of itself and fork loops are rejected; a normal fork is accepted.                                                                                  |
| **T-05** | An unknown permission or visibility, a duplicate grant, or a team grant on another organization's repository is rejected.                                                        |
| **T-06** | A user with several sources of access appears once with the highest permission (Q-02).                                                                                           |
| **T-07** | An issue with an unknown state, no author, or a milestone from another repository is rejected.                                                                                   |
| **T-08** | A duplicate assignee, or an assignee without read access, is rejected.                                                                                                           |
| **T-09** | A label applied twice to the same issue or PR is rejected.                                                                                                                       |
| **T-10** | A PR with an unknown state, identical branches in one repository, or a merge or close time that does not match its state is rejected.                                            |
| **T-11** | Open to merged is rejected; reviewed to merged is accepted; any change from merged is rejected; closed to open is accepted.                                                      |
| **T-12** | Requesting a review from, or accepting a review by, the PR author is rejected.                                                                                                   |
| **T-13** | A request for changes followed by an approval leaves both reviews stored, the latest being the current standing.                                                                 |
| **T-14** | A comment with no target, or more than one target, is rejected.                                                                                                                  |
| **T-15** | A reply on another target, a self-reply or a loop is rejected; a deep chain is read back in order (Q-08).                                                                        |
| **T-16** | A release with no tag, no publisher, or a duplicate tag in one repository is rejected.                                                                                           |
| **T-17** | One notification is created per event per recipient and starts unread; an unknown type is rejected.                                                                              |
| **T-18** | Q-03 returns the expected counts per type, and no error for a user with none.                                                                                                    |
| **T-19** | Q-01 returns a PR with no reviews and lists reviewers who have not responded.                                                                                                    |
| **T-20** | Q-04 to Q-07 return the expected results, including zero counts and ignoring PRs with no review.                                                                                 |
| **T-21** | Every foreign key applies its delete and update rule; no orphaned row remains after deleting a user, team, repository, issue or PR.                                              |
| **T-22** | Sample data loads in full, every table and relationship has rows, and no real personal data is present.                                                                          |
| **T-23** | A future timestamp, or a reply, review or closure earlier than the item it refers to, is rejected.                                                                               |
| **T-24** | Q-01, Q-02 and Q-03 meet their time targets on generated data (NFR-01 to NFR-03), and every foreign key and join or filter column is indexed.                                    |
| **T-25** | The analyst role can only read reporting data; the maintainer role writes only to collaboration tables; private-repository access data is hidden from other roles.               |
| **T-26** | A merge and its notifications either both succeed or both roll back after a forced failure.                                                                                      |
| **T-27** | Q-01 to Q-08 return identical results after rows are inserted in a different order.                                                                                              |
| **T-28** | The schema contains no password, token or session column.                                                                                                                        |
| **T-29** | The scripted backup runs and the restore finishes within the target time.                                                                                                        |
| **T-30** | The scripts rebuild schema and data on an empty database in one run, and non-standard SQL is marked by comments.                                                                 |

### 10.4 Requirement matrix

All rows start as **Planned**.

| Requirements                 | Satisfied by                                                           | Tests                  |
| ---------------------------- | ---------------------------------------------------------------------- | ---------------------- |
| FR-01 to FR-03, FR-06, BR-02 | `users`, `organizations`, `teams`, `repositories` (UNIQUE constraints) | T-01                   |
| FR-04, BR-06, BR-16          | `team_members` (role, join date, delete rule)                          | T-02                   |
| FR-05, BR-01                 | `repositories` (exactly one owner column set)                          | T-03                   |
| FR-07, BR-12                 | `repositories` (fork parent check)                                     | T-04                   |
| FR-08, BR-13                 | `repo_user_access`, `repo_team_access` (organization match check)      | T-05                   |
| FR-09, BR-05                 | `organization_members`, `team_members`, access tables; **Q-02**        | T-06                   |
| FR-10, FR-12                 | `issues`, `milestones`                                                 | T-07                   |
| FR-11, BR-10                 | `issue_assignees` (access check)                                       | T-08                   |
| FR-13                        | `labels`, `issue_labels`, `pull_request_labels`                        | T-09                   |
| FR-14, FR-15, BR-14          | `pull_requests` (state CHECK, branch and time checks)                  | T-10                   |
| BR-03                        | `pull_requests` (transition trigger)                                   | T-11                   |
| FR-16, BR-04                 | `review_requests`, `reviews` (author check)                            | T-12                   |
| FR-17, BR-07                 | `reviews` (no uniqueness on PR and reviewer)                           | T-13                   |
| FR-18                        | `comments` (one target)                                                | T-14                   |
| FR-19, BR-08                 | `comments` (parent link, same-target and loop checks); **Q-08**        | T-15                   |
| FR-20, BR-11                 | `releases` (unique repository and tag)                                 | T-16                   |
| FR-21, BR-09                 | `notifications` (type CHECK, default unread)                           | T-17                   |
| FR-22                        | `notifications`; **Q-03**                                              | T-18                   |
| FR-23                        | `pull_requests`, `review_requests`, `reviews`; **Q-01**                | T-19                   |
| FR-24 to FR-27               | Issue, PR, review and team tables; **Q-04** to **Q-07**                | T-20                   |
| FR-28, NFR-06                | All CHECK, UNIQUE and NOT NULL constraints                             | T-01, T-03, T-07, T-10 |
| BR-15                        | Timestamp checks                                                       | T-23                   |
| FR-29, NFR-05                | All foreign keys (delete and update rules)                             | T-02, T-21             |
| FR-30, NFR-11                | `04_sample_data.sql`                                                   | T-22                   |
| NFR-01 to NFR-04, NFR-16     | `03_indexes.sql`; generated data                                       | T-24                   |
| NFR-07                       | Transaction blocks in the merge script                                 | T-26                   |
| NFR-08                       | Explicit `ORDER BY` in all queries                                     | T-27                   |
| NFR-09, NFR-12               | `06_roles.sql`                                                         | T-25                   |
| NFR-10                       | Schema design (no credential columns)                                  | T-28                   |
| NFR-13                       | Backup and restore scripts                                             | T-29                   |
| NFR-14, NFR-17               | Ordered script set with comments on DBMS-specific SQL                  | T-30                   |
| NFR-15                       | Design statement (single instance)                                     | Documentation review   |
