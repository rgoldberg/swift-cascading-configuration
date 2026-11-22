//
// LookupResult+annotated.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

import Configuration

@available(Configuration 1.0, *)
extension LookupResult {
	/// Returns this result of `lookup`, with an encoded key that also names the
	/// upstream provider & the key that `lookup` asked it for (e.g.,
	/// `providers[1]: EnvironmentVariablesProvider: a.b.setting as A_B_SETTING`).
	///
	/// - Parameters:
	///   - lookup: The lookup that produced this result.
	///   - provider: The upstream provider of `lookup`.
	/// - Returns: This result, with the annotated encoded key.
	func annotated(with lookup: CascadingLookup, provider: any ConfigProvider) -> Self {
		.init(
			encodedKey: "providers[\(lookup.upstreamIndex)]: \(provider.providerName): \(lookup.key) as \(encodedKey)",
			value: value,
		)
	}
}
