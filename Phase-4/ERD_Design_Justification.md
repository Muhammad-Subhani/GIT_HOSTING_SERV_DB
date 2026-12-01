# Phase 4 – ERD Design Justification

## Notation

The ERD uses **Crow's Foot** notation throughout. Each line end shows **cardinality** and **participation** together:

| Symbol | Meaning |
|---|---|
| Bar | Exactly one |
| Circle + bar | Zero or one |
| Circle + crow's foot | Zero or many |
| Bar + crow's foot | One or many (total participation) |

- **Weak entities** (Team, Branch, Commit, Tag, Release, ReleaseAsset, Milestone, Label) have a **double border** and a **thick identifying line** to their owner.
- **M:N relationships** are drawn as **purple relationship tables** with a composite key.

---

## Decision 1 – Repository owner is "User XOR Organization" (no generalization)

**Chosen:** two nullable FKs (`owner_user_id`, `owner_org_id`) plus an exactly-one `CHECK` (BR1).

**Rejected:**

- **Account supertype** (User and Organization as subtypes)
  - The two share almost nothing: User has `email` and `bio`; Organization has `member_permission` and `teams`.
  - Only ownership would use the supertype, so it adds an extra table and join for a single relationship.
  - Users act (author, review, comment) but organizations never do, so a supertype would let organizations appear where only people are allowed.
- **Polymorphic key** (`owner_type`, `owner_id`)
  - It cannot carry a real foreign key, so the DBMS cannot guarantee **no orphaned records**.

**Result:** the ERD has no ISA triangle. The same pattern is reused for a Comment's four targets (R39) and a Notification's four subjects (R44).

---

## Decision 2 – Weak entities: surrogate key + `UNIQUE (owner, partial key)`

**Chosen:**

- `branch_id`, `commit_id`, etc. are `INT` identity keys.
- `UNIQUE (repo_id, name)` expresses the partial key.
- **Exception:** ReleaseAsset keeps a pure composite key `(release_id, file_name)`.

**Rejected:** composite primary keys such as `(repo_id, hash)` everywhere.

- They get copied into every child table (PullRequest → Branch → Commit → Comment), making keys wide and foreign keys harder to maintain.

**Why the chosen design works:**

- Surrogate keys keep joins narrow.
- `UNIQUE` plus `CASCADE` still preserves weak-entity semantics.
- Composite FKs such as `(repo_id, target_branch_id)` keep related rows in the **same repository**.

---

## Decision 3 – History is kept as rows

**Chosen:**

- Review has **no** `UNIQUE (pr, reviewer)`. A reviewer who requests changes and later approves has **two** Review rows.
- Comment replies are rows pointing at a parent comment (self-FK), so reply chains of **any depth** work.
- Counts, ages, and durations are **not stored** (they are derived), so they can't drift out of sync.

**Rejected:**

- **One review per (PR, reviewer), overwritten on change:** loses the audit trail and the "average time to first review" metric.
- **Reply-depth limit:** unnecessary, since the self-FK already handles any depth with no extra tables.
