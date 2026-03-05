# Story Writing with AI Agents

This playbook covers how to write user stories and acceptance criteria that produce high-quality, reviewable pull requests when fed to AI coding agents.

---

## The Problem

AI coding agents are powerful but literal. When given a vague instruction like "add user authentication," they will attempt to implement the entire feature in one pass: data models, endpoints, middleware, password hashing, email verification, token refresh, and more. The result is a 2000+ line PR that is:

- **Hard to review.** Reviewers skim large PRs and miss bugs.
- **Hard to test.** Massive changes have unpredictable interactions.
- **Hard to revert.** If one piece is wrong, you cannot roll back without losing everything else.
- **Slow to merge.** Large PRs sit in review queues and accumulate merge conflicts.

The fix is not better AI models. The fix is better inputs: well-scoped stories with clear boundaries that constrain what the agent produces.

---

## Epic Decomposition Workflow

Every large feature should go through decomposition before any code is written.

### Step 1: Start with the Epic

Write a high-level description of the feature. This can be rough -- it is the input to decomposition, not the final spec.

> **Epic**: Add user authentication to the API. Users should be able to register, log in, and access protected endpoints with JWT tokens.

### Step 2: Identify Logical Boundaries

Use an AI agent to help identify the natural seams in the feature. Each boundary should be independently implementable, testable, and deployable.

Ask the AI:

> "Given this epic, what are the logical implementation boundaries? Group related changes together. Each group should be deployable independently."

### Step 3: Split into Implementation Stories

Each story should map to exactly one pull request. A story is the right size when:

- The resulting PR is under 400 lines of meaningful changes.
- It can be reviewed in under 30 minutes.
- It has clear, testable acceptance criteria.
- It does not depend on unmerged work (or dependencies are explicit).

### Step 4: Order by Dependency Graph

Arrange stories so each one builds on merged work. No story should require another unmerged story to function.

```
Story 1: User data model and migrations
    |
Story 2: Registration endpoint
    |
Story 3: Login endpoint and JWT issuance
    |
Story 4: JWT authentication middleware
    |
Story 5: Password reset flow
```

---

## Story Template

Use this template for every implementation story. The structure ensures the AI agent has enough context to produce focused, reviewable code.

```markdown
## Story: [TICKET-ID] [Short title]

**As a** [role],
**I want** [capability],
**So that** [benefit].

### Acceptance Criteria

- [ ] [Observable behavior or testable condition]
- [ ] [Observable behavior or testable condition]
- [ ] [Boundary condition or error scenario]
- [ ] [Unit tests cover all acceptance criteria]
- [ ] [All existing tests continue to pass]

### Technical Scope

**Files to modify:**
- `src/models/user.py` (new file)
- `src/schemas/user.py` (new file)
- `tests/test_models/test_user.py` (new file)

**Estimated PR size:** ~150 lines

### Out of Scope

- Login endpoint (Story 3)
- JWT token handling (Story 4)
- Email verification (future epic)
```

### Why Each Section Matters

| Section | Purpose |
|---------|---------|
| User story format | Establishes context and intent for the AI agent |
| Acceptance criteria | Defines the exact boundaries of "done" |
| Technical scope | Constrains which files the agent should touch |
| Estimated PR size | Sets expectations; triggers re-scoping if exceeded |
| Out of scope | Prevents the agent from implementing adjacent features |

---

## Story Refinement Prompts

Use these prompts with an AI agent to refine epics into implementation-ready stories.

### Decompose an Epic

```
Decompose this epic into implementation stories. Each story should be
independently deployable, result in a PR under 400 lines, and have clear
acceptance criteria. Order them by dependency.

Epic: [paste epic description]
```

### Split an Oversized Story

```
This story is too large (estimated >400 lines of changes). Split it into
smaller stories with clear boundaries. Each sub-story must be independently
testable and deployable. Preserve the dependency order.

Story: [paste story description]
```

### Generate Acceptance Criteria

```
Generate testable acceptance criteria for this requirement. Include:
- Happy path behaviors
- Boundary conditions
- Error scenarios and expected responses
- Required test coverage

Requirement: [paste vague requirement]
```

### Find Missing Edge Cases

```
Review these acceptance criteria and identify missing edge cases,
error scenarios, and boundary conditions. For each gap, write
an additional acceptance criterion.

Acceptance criteria:
[paste criteria list]
```

---

## Acceptance Criteria Patterns

Good acceptance criteria are observable and testable. They describe what the system does, not how it is implemented.

### Observable Behavior

```
- [ ] POST /users returns 201 and a user object with id, email, and created_at
- [ ] The response does not include the password field
```

### Testable Conditions

```
- [ ] Registering with an already-used email returns 409 Conflict
- [ ] The password is stored as a bcrypt hash, not plaintext
```

### Boundary Conditions

```
- [ ] Emails longer than 254 characters are rejected with 422
- [ ] Passwords shorter than 8 characters are rejected with 422
- [ ] Empty request body returns 422, not 500
```

### Error Scenarios

```
- [ ] If the database is unreachable, the endpoint returns 503
- [ ] Malformed JSON in the request body returns 400
- [ ] Concurrent registration with the same email does not create duplicates
```

---

## Before and After: Decomposition Example

### Before: One Monolithic Story

> **Story**: Add user authentication.
> Users can register, log in, get JWT tokens, access protected endpoints,
> and reset their passwords.

This produces a 1500-2000 line PR touching 15+ files. Review takes hours. Bugs hide in the noise.

### After: Five Focused Stories

**Story 1: User Data Model** (~100 lines)
- Define `User` model with id, email, hashed_password, created_at, updated_at
- Add database migration
- Add unit tests for model validation

**Story 2: User Registration Endpoint** (~150 lines)
- POST /users endpoint
- Input validation (email format, password strength)
- Password hashing before storage
- Conflict detection for duplicate emails
- Unit tests with mocked database

**Story 3: Login Endpoint and JWT Issuance** (~150 lines)
- POST /auth/login endpoint
- Credential verification
- JWT token generation with configurable expiry
- Unit tests with mocked user lookup

**Story 4: JWT Authentication Middleware** (~120 lines)
- Middleware that validates JWT on protected routes
- Extract user identity from token
- Return 401 for missing/invalid/expired tokens
- Unit tests with mocked tokens

**Story 5: Password Reset Flow** (~200 lines)
- POST /auth/reset-password (request reset)
- POST /auth/reset-password/confirm (apply reset)
- Token generation and validation
- Unit tests for full flow

Each story gets its own PR. Each PR is reviewed in 10-15 minutes. Bugs are caught early. Merge conflicts are rare.

---

## Feeding Stories to AI Agents

When you hand a story to an AI coding agent, combine three inputs:

1. **The story** (from your issue tracker, including acceptance criteria)
2. **The agent instruction file** (already in the repo -- see [AI Agent Configuration](07-ai-agent-configuration.md))
3. **A focused prompt** connecting the two

### Example Prompt

```
Implement the following story. Follow the project conventions in the
agent instruction file. Only modify the files listed in the technical
scope. Write unit tests for every acceptance criterion.

[paste full story with acceptance criteria]
```

This gives the agent clear boundaries: what to build, how to build it, and what not to touch.

---

## Traceability

Every piece of work should be traceable from idea to deployment.

```
Story (issue tracker)
  -> Ticket ID (e.g., PROJ-1234)
    -> Branch name: feat/PROJ-1234/add-user-registration
      -> Pull request (linked to ticket)
        -> CI pipeline (automated checks)
          -> Deployment (environment promotion)
```

### Conventions That Enable Traceability

- **Ticket ID in branch name**: `feat/PROJ-1234/add-user-registration`
- **Ticket ID in commit messages**: `feat(auth): add registration endpoint (PROJ-1234)`
- **Ticket ID in PR title or description**: Most issue trackers auto-link when they see the pattern.
- **PR linked to ticket**: Use your tracker's integration to auto-transition tickets on merge.

This chain means you can start from a production incident, trace back to the PR, find the story, and understand the original intent -- all without asking anyone.

---

## PR Size Guidelines

### Target: Under 400 Lines

This is the threshold where review quality drops sharply. Research consistently shows that reviewers miss more defects as PR size increases.

| PR Size | Review Quality | Typical Review Time |
|---------|---------------|-------------------|
| < 200 lines | High -- reviewer catches most issues | 10-15 minutes |
| 200-400 lines | Good -- reviewer maintains focus | 15-30 minutes |
| 400-800 lines | Declining -- reviewer starts skimming | 30-60 minutes |
| > 800 lines | Poor -- reviewer approves to clear queue | 60+ minutes (or rubber-stamp) |

### What Counts Toward the Limit

- Application code: **yes**
- Test code: **yes** (tests need review too)
- Generated files (lock files, compiled assets): **no**
- Configuration boilerplate (Terraform provider blocks): **use judgment**

### When to Split Further

If a story results in a PR over 400 lines, split it. Common split points:

- Separate the data model from the endpoint that uses it.
- Separate the happy path from error handling.
- Separate the implementation from the tests (only if the implementation is self-contained and tests come in the immediate next PR).

---

## Review Efficiency

Smaller PRs are not just easier to review -- they produce better outcomes at every stage.

| Metric | Small PRs (< 400 lines) | Large PRs (> 800 lines) |
|--------|--------------------------|--------------------------|
| Time to first review | Hours | Days |
| Defect detection rate | High | Low |
| Merge conflict frequency | Rare | Common |
| Revert safety | Clean, targeted | Risky, broad impact |
| AI-generated code quality | Focused, consistent | Sprawling, inconsistent |

The investment in story decomposition pays for itself in review speed, defect rate, and team velocity. A well-scoped story takes 15 minutes to write and saves hours of review churn and bug fixing downstream.
