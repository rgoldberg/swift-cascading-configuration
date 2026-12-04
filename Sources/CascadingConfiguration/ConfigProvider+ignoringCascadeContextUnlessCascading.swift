//
// ConfigProvider+ignoringCascadeContextUnlessCascading.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

public import Configuration

@available(Configuration 1.0, *)
public extension ConfigProvider {
	/// This provider, if it is a ``CascadingProvider`` or marked by
	/// ``ConfigProvider/passingCascadeContext()``, else this provider, removing
	/// the cascade context from the context of each key, like
	/// ``ConfigProvider/ignoringCascadeContext()``.
	///
	/// Apply it to every provider of a ``ConfigReader`` that combines a
	/// ``CascadingProvider`` with other providers, so that the cascade context
	/// affects only cascades:
	///
	/// ```swift
	/// let providers = [
	///   overridesProvider,
	///   CascadingProvider(providers: .init(envProvider), .init(fileProvider)),
	/// ] as [any ConfigProvider]
	/// let config = ConfigReader(providers: providers.map(\.ignoringCascadeContextUnlessCascading))
	///
	/// // The overrides provider looks up "a.setting" with an empty context
	/// let value = config.string(forKey: .init("a.setting", context: .cascadeFloor(1)))
	/// ```
	var ignoringCascadeContextUnlessCascading: any ConfigProvider {
		self is CascadingProvider || self is CascadeContextPassingProvider ? self : ignoringCascadeContext()
	}
}
