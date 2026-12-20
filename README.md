# Git Hosting Service

A relational database for a GitHub-style Git hosting platform. It stores the information behind collaborative software projects: users and organizations, teams and repository access, branches and commits, releases, issues, pull requests, reviews, comments, and notifications.

## Overview

The database keeps project history, tracks ownership and access, ensures
related records belong to the same repository, and supports reporting. It stores
project information and relationships, not Git files themselves or notification
delivery.

The schema is organized to reduce duplicate data, enforce important rules
automatically, provide reusable views, and include realistic sample data for
testing.

## At a Glance

- **30 tables** covering the core features and social extensions
- **20 SQL queries** for real reporting tasks, including joins, summaries,
  rankings, and more
- **3 views** for public repository listings, repository activity reports, and
  open issues
- **Sample data** for every table

## What It Models

- **Accounts and organizations:** users, organizations, and members
- **Teams:** team membership and nested teams
- **Repositories and access:** user- or organization-owned repositories,
  collaborator permissions, team access, and forks
- **Git history:** branches, commits, tags, releases, and release files
- **Work tracking:** milestones, labels, issues, and pull requests with their
  assignees, labels, linked commits, and linked issues
- **Collaboration history:** review requests, multiple reviews per pull request,
  comment reply threads, and comments on specific lines
- **Notifications:** who receives a notification, who caused it, which
  repository it belongs to, and what it refers to
- **Social features:** following users, starring repositories, and watching
  repositories

## Operations

### Create

| Area                    | Operations                                                                                                                       |
| ----------------------- | -------------------------------------------------------------------------------------------------------------------------------- |
| Accounts and teams      | Create users, organizations, memberships, nested teams, and follows.                                                             |
| Repositories and access | Create user- or organization-owned repositories and forks; grant direct or team access.                                          |
| Code and releases       | Add branches, commits, tags, releases, and release files.                                                                        |
| Work items              | Create milestones, labels, issues, and pull requests; add assignees, labels, linked commits, linked issues, and review requests. |
| Collaboration           | Submit reviews; post comments, replies, and line comments; store notifications; add stars and watches.                           |

### Read

| Area             | Operations                                                                                              |
| ---------------- | ------------------------------------------------------------------------------------------------------- |
| Repositories     | List public repositories; search by name; view ownership, visibility, and activity summaries.           |
| Access and teams | View team access, nested team hierarchies, and organization members without owned repositories.         |
| Work tracking    | View open and closed issues, milestones, labels, assignees, reviews, comments, and pull request states. |
| Reports          | View release summaries, star rankings, owner star totals, combined work queues, and open issue lists.   |

### Update

| Area                  | Operations                                                                                                                                    |
| --------------------- | --------------------------------------------------------------------------------------------------------------------------------------------- |
| Accounts and teams    | Update profile, organization, and team details; change organization roles and team membership.                                                |
| Access                | Change collaborator and team permissions.                                                                                                     |
| Repositories and code | Update repository, branch, tag, commit, and release details.                                                                                  |
| Workflow              | Change issue states, pull request states and merge details, review statuses, comment text, and notification read, saved, or completed states. |
| Links                 | Replace assignees, labels, linked commits, linked issues, and reviewers.                                                                      |

### Delete

| Area              | Operations                                                                                                                                                                             |
| ----------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Access and social | Remove members, teams, access grants, follows, stars, and watches.                                                                                                                     |
| Repositories      | Delete repositories, removing dependent branches, commits, issues, pull requests, reviews, comments, releases, and access records; forks keep their rows with the parent link cleared. |
| Work items        | Delete issues, pull requests, milestones, labels, reviews, and comments, with dependent links removed automatically.                                                                   |
| Releases and tags | Delete release files and releases; delete tags no longer used by a release.                                                                                                            |
| Accounts          | Delete unreferenced users; delete organizations after their repositories are removed.                                                                                                  |

## Key Design Principles

- Numeric IDs generated by the database identify records, while unique rules
  prevent duplicates.
- Records that depend on a parent use their own ID plus uniqueness rules tied to
  that parent.
- Combined foreign keys ensure linked records belong to the same repository.
- Each repository has exactly one owner: either a user or an organization.
- Delete and update rules preserve history, remove dependent data, or clear
  optional links as appropriate.
- The design reduces duplicate data through normalization, with a few
  deliberate exceptions.
- The database enforces simple rules automatically; rules that compare multiple
  rows are left for triggers or application logic.
- Views make queries reusable, hide sensitive data, and simplify reports.
