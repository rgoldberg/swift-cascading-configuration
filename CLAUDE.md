# Project Guidelines

## Purpose & Scope

Before changing a file, follow each rule file in `.claude/rules` whose `paths`
front matter matches it.

Record a convention that a change settles in this file or in a rule file, in the
same change, iff it helps AI work better enough to justify the context that it
uses, which restating what another file states (e.g., a workflow's matrix or a
script's arguments) never does.

When a change fixes a kind of problem that a tool can detect (e.g., via a Vale
rule in `.vale/scc`, or a SwiftLint custom rule), add a check for it in the same
change, so that `Scripts/check` catches each recurrence.

Never make a change that [Rejected Changes](#rejected-changes) lists; record
each rejected change there, with its reason.

Before changing anything, check its history (e.g., `git log -S`), so that no
change reverts an earlier one, unless the change says why the earlier one was
wrong.

## Minimum Versions

When bumping a minimum version, update every occurrence of it (e.g., in
`README.md`'s badges). `.xcode-version` names the preferred Xcode (the latest
stable one), not the minimum.

Record each tool version only in its `Brewfile` comment (e.g., `# 0.65.1`),
never in a config file's header (e.g., that of `.swiftlint.yml`) if it does not
serve a functional purpose like in a URL to a JSON schema; the version is the
latest one known to work, from which to review the tool's changes (e.g., when a
new version breaks a check); update it only after checking a newer version.

Set each dependency's `from:` in `Package.swift` to its oldest version with
which the package builds & passes all tests, as
`Scripts/test-dependency-versions` checks.

## Design

- Keep `CascadingConfiguration` re-exporting Swift Configuration, so that a
  package that depends on `CascadingConfiguration` needs no direct dependency on
  Swift Configuration
- Link each mention of a Swift Configuration symbol in DocC, except one that
  needs a trait (e.g., `JSONSnapshot`), which DocC cannot resolve, without a
  `Configuration/` prefix (e.g., ``` ``ConfigReader`` ```), which the re-export
  requires
- Declare no `platforms` in `Package.swift`; instead, mark each declaration that
  uses Swift Configuration with `@available(Configuration 1.0, *)` (each `@Test`
  function, never its suite, which Swift Testing rejects), so that a package
  that supports older platforms can depend on `CascadingConfiguration`
- Name a `ConfigKey.Context` value (e.g., a property or a parameter) `context`
  or `…Context`, never `contextItems`, which suits only a sequence of name-value
  pairs (e.g., `[(String, ConfigContextValue)]`)

## Code From Other Projects

- Keep each file copied verbatim from another project (e.g., a vendored copy of
  an upstream API that is not public) in a `Vendored` folder of its target
  (e.g., `Sources/CascadingConfiguration/Vendored`), which the formatting &
  linting tools skip, so that it stays easy to compare with its upstream; record
  each change to such a file in its `Vendored copy` comment
- List each such file in `NOTICE.md`, with its upstream project & the
  attribution notices that the upstream's `NOTICE` file holds, and keep the text
  of each license under which such a file is available in `LICENSES` (e.g.,
  `LICENSES/Apache-2.0.txt`), as the license requires

## Git Workflow

- Label each pull request that breaks the API `breaking`, so that
  `api-breakage.yaml` skips it & its release notes list it under breaking
  changes
- Before committing:
  1. Add or edit tests for all new or changed behavior
  2. Repeatedly run `Scripts/format` until it makes no modifications, reviewing
     each run's modifications
  3. Repeatedly run `Scripts/check` (with `-A` if Xcode is not installed) & fix
     every failure until none are reported, skipping `Scripts/api-breakage` (via
     `-S api-breakage`) only for an intentional API break; ignore each `todo`
     violation unless a release is being prepared, but never suppress one (e.g.,
     via `// swiftlint:disable:next todo`)
  4. Manually check rules that linters do not enforce: Oxford commas; `second` &
     adjective `one` written as digits; `and` after a comma, which must separate
     distinct clauses or end a parenthetical or a subordinate clause; &
     judgment-based rules (e.g., 1 `return` per function, `if` / `switch`
     expressions)
- **Commit messages:** Follow [commit message conventions](
    https://tbaggery.com/2008/04/19/a-note-about-git-commit-messages.html
  ), except end each subject line with a period (or with a colon iff the subject
  introduces a list)
- Never check or rewrite the formatting of an existing commit message (e.g., in
  a review); apply the commit message conventions only to a message being
  written
- Sign off every commit (`git commit -s`)

## File Naming

Give each file the longest standard extension for its file type that works for
its purpose (e.g., `.swiftlint.yml`, because `.swiftlint.yaml` does not work;
`ci.yaml`, because both work), except always use `.md` for Markdown & never add
an extension to a conventionally extensionless name (e.g., `LICENSE`,
`Brewfile`).

## Content Formatting

- **Quoting:** Quote strings only when necessary, preferring the most literal
  format that works; among functionally equivalent quote syntaxes, prefer the
  visually lightest (e.g., single quotes over double quotes), except use double
  quotes in `Brewfile`, as `brew bundle dump` writes it
- **Text:** Applies to all prose, wherever it appears (e.g., comments, strings,
  markup, commit messages & documentation):
  - **Commas:** Use Oxford commas for lists
  - **Ampersands:** Prefer `&` to `and` (omit Oxford comma before `&`), except
    use `and` in `and/or`, after a comma that separates distinct clauses (but
    not in a list) & after a comma that ends a parenthetical or a subordinate
    clause (e.g., `matches a value, which has text, and coerces it`); end a
    restrictive subordinate clause with such a comma iff a conjunct that follows
    it, but is not part of it, could otherwise be misread as part of it (e.g.,
    `applies to a provider whose scope is empty, and only if …`)
  - **Quotes**: The quotation marks of a quote that ends a sentence (iff the
    whole sentence is not a quote) do not enclose the sentence's terminal
    punctuation mark
  - **Iff**: Use `iff` as `if & only if`
  - **Contractions:** Never use contractions (e.g., write `it is`, not `it's`),
    not even in test data
  - **Numbers:** Write numbers as digits (e.g., `at most 1`, `2nd`), except the
    pronoun `one` (e.g., `the last one wins`)

### Markdown Guidelines

These also govern Markdown inside DocC (`///`) comments.

- **Style:** GitHub-Flavored Markdown (GFM), ATX headings, backtick-fenced code
  blocks with language identifier, underscore emphasis, asterisk strong & hyphen
  bullets
- **HTML:** Use only GFM-supported HTML that has no native GFM equivalent,
  adding each newly used element to the `allowed_elements` of `no-inline-html`
  in `.markdownlint-cli2.yaml`, which rejects each element that it does not list
- **Cross-references:** Link a referenced file from relevant inline text, never
  from the file's name (a word naming a general concept, e.g., `README`, is not
  a file name, even if a file is named after it); reference a section only via a
  link whose URL fragment targets it, except in a code comment, which names the
  file & quotes the section's heading (e.g., `CLAUDE.md "Git Workflow"`)

## Refactoring Rules

Unless necessary for functionality, a fix, or a standards violation, never
reformat, rename, reorder, respace, or reword anything, never remove comments &
never refactor in a way that worsens the caller interface.

Refactoring should:

- Keep clean abstractions
- Inline a utility iff it is single-use
- Replace a utility iff the new version is more correct, performant, and/or
  simpler than the existing version, in descending order of priority

Apply every rename throughout the repository (e.g., specs, code identifiers,
comments, tests & docs), including to every name derived from the renamed one
(e.g., renaming a type renames the identifiers named after it).

## Rejected Changes

Each item is a change that was rejected, with its reason.

- Building the keys of a cascading lookup lazily, which needs more than a
  `.lazy`, because the gain (skipping the keys after the 1st that finds a value)
  does not yet justify the complexity
- A Dependabot `cooldown`, because a maintainer can wait to merge a Dependabot
  pull request instead
- A check that each tool version that a `Brewfile` comment records matches the
  installed version, because each records only the latest version known to work,
  which a newer version need not break
- A `timeout-minutes` for a workflow job, because a maintainer starts each rare
  run & can cancel it
- Dependabot updates of Swift packages, because nightly CI tests the newest
  release within each version range & `outdated-dependencies.yaml` reports each
  release outside it, while, without `Package.resolved`, Dependabot could only
  propose raising a `from:`, which [Minimum Versions](#minimum-versions) forbids
- Pinning a tool that nightly CI runs (e.g., a Homebrew formula, Swiftly, or a
  Swift container's patch version) to an exact version, because running the
  latest one reveals each breaking release promptly; only what Dependabot
  updates (e.g., an action) is pinned
- Installing Swiftly via Homebrew in CI, because the unversioned `swiftly.pkg`
  is already the latest one, needs no build & needs no Homebrew on an x86_64
  runner
- Testing Swift 6.3 on fewer macOS runners, because dropping its 3 jobs that do
  not run on `macos-26` would save only about 5 minutes per run
- Rejecting a `passingCascadeContext()` wrapper of a `CascadingProvider` as an
  upstream provider, as `CascadingProvider.Upstream` rejects a bare
  `CascadingProvider`, because the DocC of `CascadingProvider` already says to
  avoid an upstream provider that wraps one & no check can detect every other
  kind of wrapper
