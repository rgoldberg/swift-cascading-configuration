//
// CascadingProvider.Upstream.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

public import Configuration

@available(Configuration 1.0, *)
public extension CascadingProvider {
	/// An upstream provider of a cascading provider, with its own base scope &
	/// floors.
	struct Upstream: Sendable {
		/// The provider to query, which cannot be a ``CascadingProvider``.
		public let provider: any ConfigProvider

		/// The scope components that are prepended to every key that the provider
		/// is asked for (e.g., `["tool"]`), unless the key's context overrides
		/// them.
		public var baseScope: [String]

		/// The minimum number of scope components, not counting base scope
		/// components, kept by a key tried by a cascade, unless the key's context
		/// overrides it.
		public var cascadeFloor: CascadeFloor

		/// The minimum number of base scope components kept by a key tried by a
		/// cascade, if the base scope is not empty & the cascade floor is `0`,
		/// unless the key's context overrides it.
		public var baseScopeCascadeFloor: CascadeFloor

		/// Creates an upstream provider.
		///
		/// - Parameters:
		///   - provider: The provider to query.
		///   - baseScope: The scope components that are prepended to every key that
		///     `provider` is asked for.
		///   - cascadeFloor: The minimum number of scope components, not counting
		///     base scope components, kept by a key tried by a cascade.
		///   - baseScopeCascadeFloor: The minimum number of base scope components
		///     kept by a key tried by a cascade, if `baseScope` is not empty & the
		///     cascade floor is `0`; ``CascadeFloor/noCascading`` keeps the whole
		///     base scope.
		/// - Precondition: `provider` is not a ``CascadingProvider``, whose own
		///   upstream providers can be listed instead.
		public init(
			_ provider: some ConfigProvider,
			baseScope: [String] = [],
			cascadeFloor: CascadeFloor = 0,
			baseScopeCascadeFloor: CascadeFloor = .noCascading,
		) {
			precondition(
				!(provider is CascadingProvider),
				"An upstream provider cannot be a CascadingProvider, whose own upstream providers can be listed instead",
			)
			self.provider = provider
			self.baseScope = baseScope
			self.cascadeFloor = cascadeFloor
			self.baseScopeCascadeFloor = baseScopeCascadeFloor
		}

		/// Always fails a precondition, because an upstream provider cannot be a
		/// ``CascadingProvider``, whose own upstream providers can be listed
		/// instead; this initializer is deprecated, so that each call to it warns
		/// at compile time.
		///
		/// - Parameters:
		///   - provider: The provider to query.
		///   - baseScope: The scope components that are prepended to every key that
		///     `provider` is asked for.
		///   - cascadeFloor: The minimum number of scope components, not counting
		///     base scope components, kept by a key tried by a cascade.
		///   - baseScopeCascadeFloor: The minimum number of base scope components
		///     kept by a key tried by a cascade, if `baseScope` is not empty & the
		///     cascade floor is `0`; ``CascadeFloor/noCascading`` keeps the whole
		///     base scope.
		@available(
			*,
			deprecated,
			message: "An upstream provider cannot be a CascadingProvider, whose own upstream providers can be listed instead"
		)
		public init(
			_ provider: CascadingProvider,
			baseScope: [String] = [],
			cascadeFloor: CascadeFloor = 0,
			baseScopeCascadeFloor: CascadeFloor = .noCascading,
		) {
			// An explicit type, unlike `as any ConfigProvider`, lets the call open
			// the existential, so that it calls the generic initializer, which fails
			// its precondition, not this one
			let provider: any ConfigProvider = provider
			self.init(
				provider,
				baseScope: baseScope,
				cascadeFloor: cascadeFloor,
				baseScopeCascadeFloor: baseScopeCascadeFloor,
			)
		}
	}
}

@available(Configuration 1.0, *)
extension CascadingProvider.Upstream: CustomStringConvertible {
	/// The description of the provider, the base scope & the floors, e.g.:
	///
	/// ```text
	/// Upstream[provider: …, baseScope: ["tool"], cascadeFloor: 0, baseScopeCascadeFloor: noCascading]
	/// ```
	public var description: String {
		description(withProvider: .init(describing: provider))
	}
}

@available(Configuration 1.0, *)
extension CascadingProvider.Upstream: CustomDebugStringConvertible {
	/// The debug description of the provider, the base scope & the floors.
	public var debugDescription: String {
		description(withProvider: .init(reflecting: provider))
	}
}

@available(Configuration 1.0, *)
private extension CascadingProvider.Upstream {
	/// Returns the description of this upstream provider, whose provider has the
	/// description `providerDescription`.
	func description(withProvider providerDescription: String) -> String {
		"""
		Upstream[provider: \(providerDescription), baseScope: \(baseScope), \
		cascadeFloor: \(cascadeFloor), baseScopeCascadeFloor: \(baseScopeCascadeFloor)]
		"""
	}
}
