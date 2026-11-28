# ShopFlow — Agent Engineering Guidelines

## Mission and source of truth
Build the Flutter technical assignment correctly, testably, and with maintainable code. The sources of truth are `docs/PRD.md`, `docs/NFR.md`, `docs/ARCHITECTURE.md`, and accepted ADRs in `docs/adr/`. If they conflict, **stop and report the conflict** rather than inventing a requirement. Do not add features outside the assignment.

## Working agreement
- Work only on the explicitly assigned, narrowly scoped task. Do not continue to another task autonomously.
- Before editing, inspect the relevant existing files and report the files you expect to change, any dependencies, and the smallest implementation plan.
- Do not modify unrelated files, reformat untouched code, rename broadly, change the architecture, or add packages without explicit approval.
- Prefer one cohesive file or a minimal group of related files per task. Bootstrap-generated platform files are an allowed exception when explicitly requested.
- Preserve existing behavior and conventions. Do not overwrite user changes.
- Do not commit or push unless explicitly instructed. Never add secrets, credentials, private employment-assignment PDFs, generated build outputs, or environment-specific files to Git.
- If a required decision is missing, present the smallest set of options and recommend one; request approval before implementation.

## Architecture boundaries
- Organize by feature. Use pragmatic Presentation / Domain / Data separation, as documented in the accepted architecture.
- `Presentation` owns widgets, screen state, and interaction orchestration; it must not contain mock-data filtering, persistence logic, or business rules.
- `Domain` owns business entities, rules, and repository contracts. Keep it independent of Flutter UI and storage packages.
- `Data` owns mock data sources, persistence adapters, model mapping, and repository implementations.
- Dependency direction: Presentation -> Domain <- Data. Wire implementations at the composition root with `get_it` scoped to one app instance; resolve registrations only at that boundary and pass them to features through constructors.
- Do not introduce interfaces, use cases, abstractions, or generic base classes without a concrete reason.

## Accepted technology and data decisions
- Flutter; `flutter_bloc` (Cubit by default, Bloc when event coordination justifies it); app-owned Material Navigator with typed destinations as accepted in ADR-0003.
- Catalog: deterministic mock data containing at least 10,001 lightweight products. Query the entire catalog using search, combined filters, deterministic sorting (stable tie-breaker), then paginate with a page size of 20. Do not paginate before filtering/sorting.
- Keep the mock catalog behind a repository contract that could later be implemented using an API. Do not add SQLite, Drift, or Hive to the assignment without a reviewed change to the architecture.
- Persist small demo cart/favorites/session state through `SharedPreferencesAsync`. Never store real passwords or secrets there. Treat persistence as nontransactional.
- Product details expose all available image references; support 100–300-image galleries with three explicit benchmark datasets. Only render/decode images on demand. Use local, appropriately licensed sample assets rather than relying on third-party image hosts.
- Firebase-related paths must exist in source and be testable without production credentials. Do not claim events were received by real Firebase when not configured.

## Code quality
- Use meaningful Dart names, consistent null-safety, immutable state where appropriate, and small cohesive methods.
- Avoid duplicate logic, giant widgets, unrelated utility classes, unchecked `dynamic`, force unwraps (`!`) without a proved invariant, and excessive `try/catch` that hides errors.
- Keep business calculations deterministic and testable; do not use `double` for money calculations.
- Explicitly handle loading, empty, failure, and retry where relevant. Avoid duplicate page loads and stale search responses.
- Comments should explain non-obvious intent or invariants, not repeat code. Keep identifiers and code comments in English; UI text and documentation follow the product specifications.
- Add the minimal tests that prove the changed behavior, including boundary conditions. Never claim a test passed unless it ran successfully.

## Verification and reporting
- Run the most relevant available analyzer/tests/build checks for the task. If tooling or network prevents a check, state exactly what was not run and why; never imply success.
- Final report in Persian, concise and specific:
  1. Files changed and why
  2. Important design choices
  3. Tests/checks actually run and their results
  4. Remaining risks or uncertainties
  5. `git status --short` and diff summary
- Stop after reporting; wait for human review before the next step.
