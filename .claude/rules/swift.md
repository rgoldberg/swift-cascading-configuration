---
paths:
  - '**/*.swift'
  - README.md
---

# Swift

## Style Essentials

- Name most function parameters
- Capitalize acronym & initialism characters consistently (e.g., `ADAM`, `API`,
  `HTTPRequest`, `JSON`)
- Shadow variables if the respective original will no longer be used
- Strongify weak references instead of evaluating them multiple times
- Initialize a `let` / `var` from an `if` / `switch` **expression** rather than
  declaring it, then assigning it separately in each branch
- Add a `// TODO:` comment to each parameter that is only temporarily unused
- Where grouping `enum` or `switch` cases by shared behavior is clearer than
  sorting them alphabetically, disable the applicable rule inline (e.g.,
  `// swiftformat:disable:this sortSwitchCases`)
- Avoid extra / redundant comparisons or operations whose result is already
  known statically, substituting the known result directly
- Prefer 1 `return` per function / closure over multiple; condense multiple
  `return`s into a single trailing expression (e.g., an `if` / `switch`
  **expression**) wherever feasible
- Give each protocol conformance that requires explicit implementation (e.g.,
  `CustomStringConvertible`) its own `extension X: Protocol { … }`, separate
  from `X`'s primary declaration (which lists only protocols needing no explicit
  implementation, e.g., `Equatable`); similarly, split a large type's members
  into separate `extension X { … }` blocks by logical grouping, each labeled by
  a `// MARK: …` comment above the extension, rather than by sub-`MARK`s inside
  1 big type body
- Avoid optional collections (`[X]?`); use an empty collection unless `nil`
  carries meaning distinct from empty, in which case silence
  `discouraged_optional_collection` locally with a comment explaining why
- Suffix a `Set`-typed value's name with `Set` (e.g., `terminatorSet`,
  `nameSet`) to distinguish it from an `Array` / other `Sequence`
- Prefer `Self` to spelling out the enclosing type's own name
- Reference a same-named top-level symbol from another module with
  `Module::symbol` (not `Module.symbol`), but only when needed to disambiguate
  it from an instance / extension member found via lookup in the current scope
  (e.g., `Swift::max(...)`, not `Swift.max(...)`)
- Add a `// swiftlint:disable` / `// swiftformat:disable` comment only after
  `Scripts/lint` / a step of `Scripts/format` flags the line, using the exact
  rule name reported. Prefer, in descending order:
  1. Ignoring only the line(s) that need it
  2. Appending it to a line of code rather than inserting a comment-only line,
     iff that causes no new violation (e.g., of line length)
  3. As few ignore comments as possible: ignore individual lines (subject to 1
     & 2) iff only 1 or 2 contiguous lines need the same ignore, else use a
     `disable` / `enable` block
  4. `:this`, then `:next`, then `:previous`. If a SwiftLint comment & a
     SwiftFormat comment must both apply to the same line, put SwiftLint's on
     the earlier line, unless fitting both without a line-length violation or a
     comment-only line requires the reverse
- Do not dismiss unimplemented / incomplete work with a bare comment (e.g., "out
  of scope", "not implemented"); write a `// TODO:` comment with actual
  instructions for what fixing / implementing it would involve

## Code Preference Hierarchies

Each subsection contains code preferences in descending order.

Within this section & all subsections, `X` is a placeholder for any type name.

### Simple Preferences

- Concise code to verbose code
- Functional code to nonfunctional code
- Framework / library calls to custom code
- Trailing closures to inline closures

### Naming

1. Standardized name
2. Concise name
3. Verbose name

### Architecture

1. Composition
2. Protocol conformance
3. Class inheritance

### Typing

1. Inferred type, e.g.:
   - `var a = [X]()`
   - `var o = X?.none`
   - `var c: X { .init() }`
   - `f(array: .init())`
   - `f(dictionary: .init())`
   - `xs.map { x in x.y }`
   - `[("a", X.y), ("b", .z)]` (in a collection literal lacking a contextual
     type, qualify only the 1st element's members that inference needs)
   - `[X?.some(.y), .z, nil]`
2. Cast type, e.g.:
   - `var a = [] as [X]`
   - `var o = nil as X?`
   - `[("a", .y), ("b", .z)] as [(String, X)]`
   - `[(nil, 1), (2, 0)] as [(X?, X)]` (in a collection literal lacking a
     contextual type, iff qualifying only the 1st element's members does not
     compile)
3. Explicit type, e.g.:
   - `var a: [X] = .init()`
   - `var o: X? = nil`
   - `var c: X { X() }`
   - `f(array: [])`
   - `f(dictionary: [:])`
   - `xs.map { x -> Y in x.y }`

In an example (e.g., in a DocC comment or in Markdown), a binding may take an
explicit type instead of a cast (e.g., `let xs: [any X] = [a, b]`, instead of
`let xs = [a, b] as [any X]`).

### Value Inlining / Binding

1. Inlined single-use value, unless the formatted inlined code would be more
   than 1 line longer than the binding & its use (e.g., a 3-line value used in a
   1-line statement may be inlined into at most 5 lines)
2. `let` multiple-use value
3. `var` multiple-use value

### Code Inlining / Reuse

1. Inlined single-use code (unless inlined code is much more complex)
2. Computed property
3. Function

### Optional Handling

1. Nil-coalescing operator (`??`)
2. Ternary operator
3. `Optional.map(_:)` / `Optional.flatMap(_:)`
4. Single `guard`
5. `if` / `else` (no `else if`)
6. `switch`
7. Multiple `guard`
8. `if` / `else if`… / `else`
9. `preconditionFailure(_:file:line:)`
10. Forced unwrapping (`!` suffix)
11. `fatalError(_:file:line:)`

### Throwing

1. Typed throws (`throws(ErrorType)`)
2. Untyped rethrows (`rethrows`)
3. Untyped throws (`throws`)

### Constants

1. Global `let`
2. `enum` `static let`
3. `struct` `static let`
4. `class` `static let`

### Preferred Types

1. Unaliased infrequent closure / tuple whose elements need no documentation
2. Type-aliased frequent closure / tuple whose elements need no documentation
3. `enum`, iff the values of the type are a closed set of cases (e.g., an error
   without a payload)
4. `struct`
5. `actor`
6. `final class`
7. `class`

### Type Abstraction

1. `X` (a concrete type, where only 1 type is ever needed)
2. `some X` (where nothing else needs to name the type, e.g., a parameter used
   once, or a return type whose concrete type stays hidden)
3. `<T: X>` (a named generic parameter, where the type must be named, e.g.,
   reused across multiple parameters, or referenced in the return type)
4. `where T.Element == X` (a `where` clause, for a constraint that `<T: X>`
   cannot express)
5. `each T` (a parameter pack, for a variable number of types)
6. `enum` with associated values (where the type varies at runtime within a
   closed set of types)
7. `any X` (where the type varies at runtime within an open set of types, e.g.,
   a mixed-type collection, a stored property of a nongeneric type, or a dynamic
   cast)
8. `AnyX` (a type-erasing wrapper, e.g., `AnySequence`, where `any X` cannot
   work, such as where the value itself must conform to `X`)

Constrain `some X` & `any X` by primary associated types where possible (e.g.,
`some Sequence<X>`).

Return `some X` instead of a concrete type from a public API whose callers need
not name the concrete type (e.g., a provider wrapper), so that a later version
can change the concrete type without breaking callers.

### Closure Arguments

1. Shorthand argument names (e.g., `$0`) iff 1-line closure
2. Explicit argument names for multi-line closure

### Functional Arguments

1. KeyPath
2. Function reference
3. Closure

### Strict Memory Safety

1. Memory-safe code (i.e., not `unsafe`)
2. `unsafe` code iff a memory-safe alternative:
   - Is not available from frameworks / libraries
   - Is too difficult to implement properly & performantly

### Line Wrapping

1. Move an over-long value onto a new line as a whole (disabling the formatter's
   indent adjustment locally if needed), keeping the value itself intact
2. Split the value's own internal structure (e.g., a collection literal's
   brackets & elements) across multiple lines

### Nested Scopes

1. Open only 1 unclosed scope per line
2. Close only 1 scope opened on a previous line per line

## File Naming

- Name a file that declares a nested type after the type's qualified name (e.g.,
  `CascadingProvider.CascadeFloor.swift`), reserving `+` for a file that adds
  members or conformances to an existing type
- Spell the part of a file name after `+` exactly as the only nonprivate member
  that the file adds, iff that part names that member (e.g.,
  `ConfigProvider+ignoringCascadeContext.swift`), else in upper camel case
  (e.g., `Foo+CustomStringConvertible.swift`, even if it adds only
  `description`)

## Testing

- Derive each test file path from its source file path by replacing the
  `Sources/X` prefix with `Tests/XTests` & appending `Tests` to the file name
  (e.g., `Sources/X/Foo.swift` → `Tests/XTests/FooTests.swift`), naming the test
  suite after the file; for an extension file, drop the extended type &
  capitalize the rest (e.g., `ConfigProvider+bar.swift` → `BarTests.swift`),
  and, for a nested type's file, drop its parent types (e.g., `Foo.Bar.swift` →
  `BarTests.swift`), because `file_name` requires each file to declare a type
  matching its name
- Unwrap an optional in a test via `try #require(…)`, never `!`, so that a `nil`
  fails only that test, instead of crashing the whole test run
