//
// ConfigProvider+ignoringCascadeContext.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

public import Configuration

@available(Configuration 1.0, *)
public extension ConfigProvider {
	/// Returns a configuration provider that removes the cascade context from the
	/// context of each key before a lookup.
	///
	/// The cascade context (the cascade floor, the base scope cascade floor & the
	/// base scope) is only meaningful to ``CascadingProvider``, which removes it
	/// before it queries its own upstream providers. Every other provider in the
	/// same ``ConfigReader`` receives the key with the cascade context still in
	/// its context, which can change the result of a provider that uses the
	/// context: ``InMemoryProvider``, for example, only returns a value whose key
	/// has the same context.
	///
	/// Apply this method to every provider that you combine with a
	/// ``CascadingProvider`` without passing it to that ``CascadingProvider``
	/// (except another ``CascadingProvider`` or a provider that wraps one, which
	/// would then ignore the cascade context), even one that ignores the context
	/// today, so that lookups continue working if the provider starts to use the
	/// context (``ConfigProvider/ignoringCascadeContextUnlessCascading`` applies
	/// this method only where it is needed):
	///
	/// ```swift
	/// let config = ConfigReader(
	///   providers: [
	///     overridesProvider.ignoringCascadeContext(),
	///     CascadingProvider(providers: .init(envProvider), .init(fileProvider)),
	///   ],
	/// )
	///
	/// // The overrides provider looks up "a.setting" with an empty context
	/// let value = config.string(forKey: .init("a.setting", context: .cascadeFloor(1)))
	/// ```
	///
	/// The returned provider has the same ``ConfigProvider/providerName`` as this
	/// one, so that an access report names this provider, not the removal.
	///
	/// - Returns: A provider that removes the cascade context from the context of
	///   each key: this provider, if this method returned it, else a new one.
	func ignoringCascadeContext() -> some ConfigProvider {
		self as? CascadeContextIgnoringProvider ?? .init(upstream: self)
	}
}
