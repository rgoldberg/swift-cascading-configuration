<!--editorconfig-checker-disable-->
<!--markdownlint-disable-next-line first-line-h1-->
[![current version](https://img.shields.io/github/v/release/ro-ss/swift-cascading-configuration.svg?style=for-the-badge)](https://github.com/ro-ss/swift-cascading-configuration/releases/latest)
[![CI status](https://img.shields.io/github/actions/workflow/status/ro-ss/swift-cascading-configuration/ci.yaml?label=ci&style=for-the-badge)](https://github.com/ro-ss/swift-cascading-configuration/actions/workflows/ci.yaml?query=branch%3Amain)
[![Swift 6.2+](https://img.shields.io/badge/Swift-6.2+-F05138.svg?style=for-the-badge)](https://www.swift.org)
[![Swift Configuration 1.0.2+](https://img.shields.io/badge/Swift_Configuration-1.0.2+-royalblue.svg?style=for-the-badge)](https://github.com/apple/swift-configuration)
[![MIT license](https://img.shields.io/badge/license-MIT-750014.svg?style=for-the-badge)](LICENSE)
<!--editorconfig-checker-enable-->

# Swift Cascading Configuration

Cascading scoped value lookup for [Swift
Configuration](https://github.com/apple/swift-configuration).

`CascadingProvider` is a Swift Configuration provider that falls back to less
specific keys when its upstream providers have no value for the requested key
(e.g., `a.b.setting`, then `a.setting`, then `setting`), so that a setting can
be set once for every scope, then overridden for a specific scope.

The [API documentation](
  https://swiftpackageindex.com/ro-ss/swift-cascading-configuration/documentation/cascadingconfiguration
) describes every public symbol.

## Usage

```swift
import CascadingConfiguration

let config = ConfigReader(
  provider: CascadingProvider(
    providers: // swiftformat:disable:next wrap
    .init(EnvironmentVariablesProvider(), baseScope: ["tool"]),
    .init(try await FileProvider<JSONSnapshot>(filePath: "tool.json")),
  ),
)

// Tries, in order:
// 1. TOOL_INSTALL_LIMIT from the environment
// 2. "install.limit" from the file
// 3. TOOL_LIMIT from the environment
// 4. "limit" from the file
let limit = config.int(forKey: "install.limit")
```

`FileProvider<JSONSnapshot>` needs the `JSON` trait of Swift Configuration (see
[Traits](#traits)).

`CascadingConfiguration` re-exports Swift Configuration, so
`import CascadingConfiguration` also imports `Configuration`.

### Value Resolution Order

Every key component except the last is a scope component. Key specificity takes
precedence over provider order: each step of a cascade removes 1 more scope
component from the key of every upstream provider, then queries each upstream
provider whose floors (see [Limiting the Cascade](#limiting-the-cascade)) allow
its shorter key, in the order in which they were provided, before the next step.

The encoded key of a lookup's result also names its upstream provider (by index
& name) & the key that the upstream provider was asked for, so that, e.g., an
`AccessReporter` reports which key of which upstream provider supplied each
value:

```text
providers[0]: EnvironmentVariablesProvider: tool.install.limit as TOOL_INSTALL_LIMIT
```

### Base Scopes

An upstream provider can have a base scope (e.g., `["tool"]`): scope components
that are prepended to every key that it is asked for, like a namespace. Unlike a
key prefix (see `ConfigProvider.prefixKeys(with:)`), a base scope can be removed
by a cascade, but only once no other scope components remain, and only down to a
separate floor: the base scope cascade floor, the minimum number of base scope
components kept by a key tried by a cascade. That floor applies only if the
cascade floor (see [Limiting the Cascade](#limiting-the-cascade)) is `0`; the
default base scope cascade floor, `.noCascading`, keeps the whole base scope,
while `0` lets the cascade remove it (e.g., `0` reaches `PAGER` for `pager`,
with base scope `["tool"]`). A key overrides that floor via its context:

```swift
// Tries TOOL_PAGER, then PAGER, in an environment provider whose base scope is ["tool"]
let pager = config.string(forKey: .init("pager", context: .baseScopeCascadeFloor(0)))
```

A key overrides the base scope of upstream providers via its context, too: an
empty base scope removes every base scope, while any other base scope replaces
each base scope that is not empty:

```swift
// Looks up only PAGER, even in an environment provider whose base scope is ["tool"]
let pager = config.string(forKey: .init("pager", context: .baseScope([])))
```

### Limiting the Cascade

A cascade floor is the minimum number of scope components, not counting base
scope components, kept by a key tried by a cascade: `0` (the default) cascades
until no scope components remain, while `.noCascading` disables cascading. Each
upstream provider has its own floors (e.g., `.init(file, cascadeFloor: 1)`, or
`.init(env, baseScope: ["tool"], baseScopeCascadeFloor: 0)`), which a key
overrides via its context:

```swift
// Tries TOOL_A_B_SETTING, "a.b.setting", TOOL_A_SETTING, then "a.setting"
let setting = config.string(forKey: .init("a.b.setting", context: .cascadeFloor(1)))
```

Chain these context functions to set several context items (e.g.,
`.cascadeFloor(1).baseScope(["git"])`), or call them on a context that holds
other context items (e.g., `["environment": "production"].baseScope([])`).

### Combining with Other Providers

`CascadingProvider` is an ordinary provider, so a `ConfigReader` can combine it
with others. A provider that follows it is only consulted after the whole
cascade finds no value.

`CascadingProvider` removes the cascade context (the floors & the base scope)
from the context of each key before it queries its upstream providers; wrap each
other provider in the same `ConfigReader` (except another `CascadingProvider` or
a provider that wraps one, either of which would then ignore the cascade
context) with `ignoringCascadeContext()`, so that the cascade context cannot
affect its lookups:

```swift
let config = ConfigReader(
  providers: [
    CommandLineArgumentsProvider().ignoringCascadeContext(), // Exact keys only
    CascadingProvider(providers: .init(env), .init(userFile)), // Cascades across both
    CascadingProvider(providers: .init(defaultsFile)), // Cascades after the above find nothing
  ],
)
```

`ignoringCascadeContextUnlessCascading` wraps each provider that needs it, once
`passingCascadeContext()` marks each provider that wraps a `CascadingProvider`:

```swift
let providers: [any ConfigProvider] = [
  CommandLineArgumentsProvider(),
  CascadingProvider(providers: .init(env), .init(userFile)).prefixKeys(with: "tool").passingCascadeContext(),
]
let config = ConfigReader(providers: providers.map(\.ignoringCascadeContextUnlessCascading))
```

`CommandLineArgumentsProvider` needs the `CommandLineArguments` trait of Swift
Configuration (see [Traits](#traits)).

### Watching & Errors

Snapshots, fetching values, watching values & watching snapshots follow the same
cascade as a synchronous lookup. When an upstream provider throws an error for a
key tried by the cascade, `CascadingProvider` propagates it instead of the
result of any later provider or key. When the context of a key holds an invalid
cascade context, `CascadingProvider` throws a
`CascadingProvider.InvalidCascadeContextError` instead of querying any upstream
provider.

## Installation

Add the package to the dependencies of your `Package.swift`:

```swift
.package(url: "https://github.com/ro-ss/swift-cascading-configuration", .upToNextMinor(from: "0.1.0")),
```

Until version 1.0.0, each minor version (e.g., 0.2.0) may break the API, so
`.upToNextMinor(from: "0.1.0")` accepts only 0.1 versions (e.g., 0.1.1).

Then add the `CascadingConfiguration` product to the dependencies of each target
that uses it:

```swift
.product(name: "CascadingConfiguration", package: "swift-cascading-configuration"),
```

### Traits

`CascadingConfiguration` enables no trait of Swift Configuration, so that a
package that depends on it enables only the traits that it uses. A package
enables each trait that it uses (e.g., `JSON` for `JSONSnapshot`, or
`CommandLineArguments` for `CommandLineArgumentsProvider`) by depending on Swift
Configuration directly:

```swift
.package(
  url: "https://github.com/apple/swift-configuration",
  from: "1.0.2",
  traits: ["CommandLineArguments", "JSON"],
),
```

## Requirements

| Requirement         | Minimum                                                                              |
| ------------------- | ------------------------------------------------------------------------------------ |
| Build               | Swift 6.2 (6.3 for Android) or Xcode 26                                              |
| Run                 | macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, Linux, Windows, or Android API 28 |
| Swift Configuration | 1.0.2 (1.3.0 for Windows)                                                            |

Swift Cascading Configuration declares no `platforms`, so a package that
supports older platforms can depend on `CascadingConfiguration`, each of whose
declarations is available wherever Swift Configuration is.

## Contributing

Pull requests are welcome; see the [contribution guidelines](CONTRIBUTING.md) &
the [code of conduct](CODE_OF_CONDUCT.md). Report vulnerabilities as described
in the [security policy](SECURITY.md).

## License

Swift Cascading Configuration is available under the [MIT License](LICENSE),
except for the files copied from other projects, which the [notices](NOTICE.md)
list with their licenses.
