# CLAUDE.md — darkhold

## Project Status

This repository is **newly initialized and contains no source code yet**. All sections below marked `TBD` should be filled in once the first real code lands. Do not invent or assume structure that does not exist on disk.

## Repository Facts

- **Remote:** `origin` → `sazonsupreme/darkhold` (GitHub)
- **Branch convention:** session branches follow `claude/<slug>-<session-id>`. The branch name **must** end with the matching session ID or `git push` will be rejected with HTTP 403.
- **Primary branch:** not yet established (no commits exist). Update this line once a default branch (`main` / `master`) is chosen.

## Git Workflow

1. **Always develop on the designated session branch.** Never push to another branch without explicit user permission.
2. Push with tracking: `git push -u origin <branch-name>`.
3. On network errors only, retry up to 4 times with exponential back-off (2 s, 4 s, 8 s, 16 s).
4. Prefer targeted fetches: `git fetch origin <branch-name>` rather than a bare `git fetch`.
5. Write small, descriptive commit messages. Prefer new commits over amending.

## Development Commands

> **TBD** — No build tooling is configured yet.

When a package manager or build system is introduced, document the following commands here:

| Action  | Command |
|---------|---------|
| Install | TBD     |
| Build   | TBD     |
| Test    | TBD     |
| Lint    | TBD     |
| Format  | TBD     |
| Run     | TBD     |

Look for these files to discover tooling: `package.json`, `pyproject.toml`, `Cargo.toml`, `go.mod`, `Makefile`, `CMakeLists.txt`.

## Architecture & Code Layout

> **TBD** — No source files exist yet.

Once code is added, document:
- Entry points and main modules
- Directory structure and module boundaries
- Key abstractions, interfaces, or base classes
- Database schemas or data models (if any)
- API routes or CLI commands (if any)

Ground every claim in actual file paths — never speculate.

## Testing

> **TBD** — No test framework is configured yet.

When tests are introduced, record:
- Test runner and framework (e.g., pytest, vitest, go test)
- How to run the full suite and individual tests
- Test file naming conventions and locations
- Any fixtures, factories, or test utilities

## Conventions for AI Assistants

- Read a file before editing it.
- Prefer editing existing files over creating new ones.
- Do not introduce tooling (linters, formatters, CI pipelines) unless the user asks for it.
- Keep this CLAUDE.md updated as the project evolves — treat stale sections as bugs.
- Only add emojis if the user explicitly requests them.
- Use the `TodoWrite` tool to track multi-step work.
- Do not fabricate architecture, file paths, or conventions that do not exist on disk.

## How to Update This File

When you add a new subsystem or change tooling, update the relevant `TBD` section in the same commit. Remove the `TBD` marker once the section contains real information.
