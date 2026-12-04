//
// ConfigProvider+passingCascadeContext.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

public import Configuration

@available(Configuration 1.0, *)
public extension ConfigProvider {
	/// Returns this provider, marked so that
	/// ``ConfigProvider/ignoringCascadeContextUnlessCascading`` returns it
	/// unchanged, so that it receives the cascade context of each lookup.
	///
	/// Mark each provider that wraps a ``CascadingProvider``, which would
	/// otherwise ignore the cascade context:
	///
	/// ```swift
	/// let providers =
	///   [overridesProvider, cascadingProvider.prefixKeys(with: "tool").passingCascadeContext()] as [any ConfigProvider]
	/// let config = ConfigReader(providers: providers.map(\.ignoringCascadeContextUnlessCascading))
	/// ```
	///
	/// Anywhere else, the returned provider is equivalent to this one, with the
	/// same ``ConfigProvider/providerName``.
	///
	/// - Returns: This provider, marked to receive the cascade context.
	func passingCascadeContext() -> some ConfigProvider {
		CascadeContextPassingProvider(upstream: self)
	}
}
