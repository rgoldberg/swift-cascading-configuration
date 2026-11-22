//
// CascadingProvider.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

public import Configuration

/// A configuration provider that falls back to less specific keys when its
/// upstream providers have no value for the requested key.
///
/// Every key component except the last is a scope component.
///
/// If no upstream provider has a value for a requested key, `CascadingProvider`
/// removes the innermost scope component & tries again, until a value is found
/// or the floors (see <doc:CascadingProvider#Limiting-the-cascade>) of every
/// upstream provider stop the cascade.
///
/// For example, a lookup of `a.b.setting` tries the following keys in order:
///
/// 1. `a.b.setting`
/// 2. `a.setting`
/// 3. `setting`
///
/// ## Value resolution order
///
/// Key specificity takes precedence over provider order: each step of a cascade
/// removes 1 more scope component from the key of every upstream provider, then
/// queries, before the next step, each upstream provider whose floors (see
/// <doc:CascadingProvider#Limiting-the-cascade>) allow its shorter key. Within
/// 1 step, upstream providers are queried in the order in which they were
/// provided. A lookup returns the result of the 1st key that has a value, or
/// that of the 1st key tried if no key has one.
///
/// The encoded key of that result also names its upstream provider (by index &
/// name) & the key that the upstream provider was asked for, so that, e.g., an
/// ``AccessReporter`` reports which key of which upstream provider supplied
/// each value:
///
/// ```text
/// providers[1]: EnvironmentVariablesProvider: a.b.setting as A_B_SETTING
/// ```
///
/// An upstream provider cannot be a `CascadingProvider`, whose own upstream
/// providers can be listed instead. Avoid an upstream provider that wraps a
/// `CascadingProvider` (e.g., `cascading.prefixKeys(with: "tool")`), too: it
/// cascades each key by itself, without the cascade context, so, e.g., it
/// supplies the value of `setting` for `a.setting`, even with
/// `.cascadeFloor(1)`, before any later upstream provider is asked for
/// `a.setting`; list the upstream providers of the wrapped `CascadingProvider`
/// instead (e.g., each with base scope `["tool"]`). The encoded key of a result
/// from such a wrapper ends with the annotation of the wrapped
/// `CascadingProvider` (e.g.,
/// `… as providers[0]: InMemoryProvider[]: setting as setting`).
///
/// ```swift
/// let provider = CascadingProvider(providers: .init(x), .init(y))
///
/// // Looking up "a.setting" queries, in order:
/// // 1. "a.setting" from x
/// // 2. "a.setting" from y
/// // 3. "setting" from x
/// // 4. "setting" from y
/// ```
///
/// ## Base scopes
///
/// An upstream provider can have a base scope: scope components that are
/// prepended to every key that it is asked for, like a namespace. Unlike a key
/// prefix (see ``ConfigProvider/prefixKeys(with:)``), a cascade can remove base
/// scope components, but only down to a separate floor. The key prefix of a
/// scoped reader (see ``ConfigReader/scoped(to:)``), by contrast, is part of
/// the requested key, so a cascade removes it like any other scope component.
///
/// ```swift
/// let provider =
///   CascadingProvider(providers: .init(EnvironmentVariablesProvider(), baseScope: ["tool"]), .init(fileProvider))
///
/// // Looking up "install.limit" queries, in order:
/// // 1. TOOL_INSTALL_LIMIT from the environment
/// // 2. "install.limit" from the file
/// // 3. TOOL_LIMIT from the environment
/// // 4. "limit" from the file
/// ```
///
/// ## Limiting the cascade
///
/// A cascade floor is the minimum number of scope components kept by a key
/// tried by a cascade, not counting base scope components: `0` cascades until
/// no scope components remain, while ``CascadeFloor/noCascading`` disables
/// cascading. Each upstream provider has its own floor, which a key overrides
/// via its context:
///
/// ```swift
/// let config = ConfigReader(provider: CascadingProvider(providers: .init(env), .init(file)))
///
/// // Tries "a.b.setting", then "a.setting", then "setting"
/// let setting = config.string(forKey: "a.b.setting")
///
/// // Tries "a.b.setting", then "a.setting"
/// let limitedSetting = config.string(forKey: .init("a.b.setting", context: .cascadeFloor(1)))
/// ```
///
/// A base scope cascade floor is the minimum number of base scope components
/// kept by a key tried by a cascade, which applies only to an upstream provider
/// whose base scope is not empty, and only if the cascade floor is `0`, because
/// the cascade removes a base scope only after every other scope component.
/// ``CascadeFloor/noCascading`` (the default) keeps the whole base scope, while
/// `0` lets the cascade remove it (e.g., `0` reaches `PAGER` for `pager`, with
/// base scope `["tool"]`). A key overrides that floor via its context, too
/// (e.g., `.baseScopeCascadeFloor(0)`).
///
/// A key overrides a base scope via its context (e.g., `.baseScope([])`): an
/// empty base scope removes the base scope of every upstream provider, while
/// any other base scope replaces each base scope that is not empty.
///
/// Chain these context functions to set several context items (e.g.,
/// `.cascadeFloor(1).baseScope(["git"])`), or call them on a context that holds
/// other context items (e.g., `["environment": "production"].baseScope([])`).
///
/// `CascadingProvider` removes every context item of the cascade context (the
/// floors & the base scope) from the context before it queries its upstream
/// providers. Wrap each other provider in the same ``ConfigReader`` (except
/// another `CascadingProvider` or a provider that wraps one, which would then
/// ignore the cascade context) using
/// ``ConfigProvider/ignoringCascadeContext()``, so that the cascade context
/// cannot affect its lookups.
/// ``ConfigProvider/ignoringCascadeContextUnlessCascading`` wraps each provider
/// that needs it (e.g.,
/// `providers.map(\.ignoringCascadeContextUnlessCascading)`), once
/// ``ConfigProvider/passingCascadeContext()`` marks each provider that wraps a
/// `CascadingProvider`.
///
/// ## Combining with other providers
///
/// `CascadingProvider` is an ordinary provider, so a ``ConfigReader`` can
/// combine it with others. A provider that follows it is only consulted after
/// the whole cascade finds no value:
///
/// ```swift
/// let config = ConfigReader(
///   providers: [
///     CommandLineArgumentsProvider().ignoringCascadeContext(),   // Exact keys only
///     CascadingProvider(providers: .init(env), .init(userFile)), // Cascades across both
///     CascadingProvider(providers: .init(defaultsFile)),         // Cascades after the above find nothing
///   ],
/// )
/// ```
///
/// `CommandLineArgumentsProvider` needs the `CommandLineArguments` trait of
/// Swift Configuration.
///
/// ## Watching & errors
///
/// Snapshots, fetching values, watching values & watching snapshots follow the
/// same cascade as a synchronous lookup. When an upstream provider throws an
/// error for a key tried by the cascade, `CascadingProvider` propagates it
/// instead of the result of any later provider or key. When the context of a
/// key holds an invalid cascade context, `CascadingProvider` throws an
/// ``InvalidCascadeContextError`` instead of querying any upstream provider.
@available(Configuration 1.0, *)
public struct CascadingProvider: Sendable {
	/// The upstream providers, in precedence order.
	let upstreams: [Upstream]

	/// Creates a new provider.
	///
	/// - Parameter providers: The upstream providers in precedence order (the 1st
	///   provider has the highest precedence for any single key).
	/// - Precondition: `providers` must not be empty.
	public init(providers: [Upstream]) {
		precondition(!providers.isEmpty, "CascadingProvider requires at least 1 upstream provider")
		upstreams = providers
	}

	/// Creates a new provider of at least 1 upstream provider, listed without an
	/// array (e.g., `CascadingProvider(providers: .init(env), .init(file))`).
	///
	/// - Parameters:
	///   - provider: The upstream provider that has the highest precedence for
	///     any single key.
	///   - otherProviders: The other upstream providers, in precedence order.
	public init(providers provider: Upstream, _ otherProviders: Upstream...) {
		self.init(providers: [provider] + otherProviders)
	}
}

// MARK: - ConfigProvider

@available(Configuration 1.0, *)
extension CascadingProvider: ConfigProvider {
	/// The name of each upstream provider, in precedence order, e.g.:
	///
	/// ```text
	/// CascadingProvider[providers: InMemoryProvider[1st], InMemoryProvider[2nd]]
	/// ```
	public var providerName: String {
		"CascadingProvider[providers: \(upstreams.map(\.provider.providerName).joined(separator: ", "))]"
	}

	public func value(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
		try cascadingValue(of: cascadingLookups(forKey: key, upstreams: upstreams)) { lookup in
			let provider = upstreams[lookup.upstreamIndex].provider
			return try provider.value(forKey: lookup.key, type: type).annotated(with: lookup, provider: provider)
		}
	}

	public func fetchValue(forKey key: AbsoluteConfigKey, type: ConfigType) async throws -> LookupResult {
		try await cascadingValue(of: cascadingLookups(forKey: key, upstreams: upstreams)) { lookup in
			let provider = upstreams[lookup.upstreamIndex].provider
			return try await provider.fetchValue(forKey: lookup.key, type: type).annotated(with: lookup, provider: provider)
		}
	}

	public func watchValue<Return: ~Copyable>(
		forKey key: AbsoluteConfigKey,
		type: ConfigType,
		updatesHandler: // swiftformat:disable:next indent
			(_ updates: ConfigUpdatesAsyncSequence<Result<LookupResult, any Error>, Never>) async throws -> Return,
	) async throws -> Return {
		// Ordered like a synchronous lookup
		let lookups = try cascadingLookups(forKey: key, upstreams: upstreams)
		let targets = lookups.map { lookup in
			(provider: upstreams[lookup.upstreamIndex].provider, key: lookup.key)
		}
		var updateSequences = [any AsyncSequence<Result<LookupResult, any Error>, Never> & Sendable]()
		updateSequences.reserveCapacity(targets.count)
		return try await withTargetsWatchingValue(
			targets: .init(targets),
			updateSequences: &updateSequences,
			configType: type,
		) { targetUpdateSequences in
			try await updatesHandler(
				.init(
					combineLatestMany(targetUpdateSequences)
						.map { results in
							// Return the 1st error or non-nil success, in lookup order; if
							// every result is a nil success, return the 1st one
							let index = results.firstIndex { result in
								if case let .success(lookupResult) = result {
									lookupResult.value != nil
								} else {
									true
								}
							}
								?? 0
							return results[index].map { $0.annotated(with: lookups[index], provider: targets[index].provider) }
						},
				),
			)
		}
	}

	public func snapshot() -> any ConfigSnapshot {
		CascadingSnapshot(provider: self, snapshots: upstreams.map { $0.provider.snapshot() })
	}

	public func watchSnapshot<Return: ~Copyable>(
		updatesHandler: (_ updates: ConfigUpdatesAsyncSequence<any ConfigSnapshot, Never>) async throws -> Return,
	) async throws -> Return {
		var updateSequences = [any AsyncSequence<any ConfigSnapshot, Never> & Sendable]()
		updateSequences.reserveCapacity(upstreams.count)
		return try await withProvidersWatchingSnapshot(
			providers: .init(upstreams.map(\.provider)),
			updateSequences: &updateSequences,
		) { providerUpdateSequences in
			try await updatesHandler(
				.init(
					combineLatestMany(providerUpdateSequences)
						.map { [self] in CascadingSnapshot(provider: self, snapshots: $0) },
				),
			)
		}
	}
}

// MARK: - Descriptions

@available(Configuration 1.0, *)
extension CascadingProvider: CustomStringConvertible {
	/// The description of each upstream provider, in precedence order, e.g.:
	///
	/// ```text
	/// CascadingProvider[providers: Upstream[provider: …, baseScope: ["tool"], …], Upstream[…]]
	/// ```
	public var description: String {
		"CascadingProvider[providers: \(upstreams.map(\.description).joined(separator: ", "))]"
	}
}

@available(Configuration 1.0, *)
extension CascadingProvider: CustomDebugStringConvertible {
	/// The debug description of each upstream provider, in precedence order.
	public var debugDescription: String {
		"CascadingProvider[providers: \(upstreams.map(\.debugDescription).joined(separator: ", "))]"
	}
}
