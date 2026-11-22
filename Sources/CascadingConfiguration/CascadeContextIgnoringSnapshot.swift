//
// CascadeContextIgnoringSnapshot.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

import Configuration

/// A snapshot that removes the cascade context from the context of each key
/// before its upstream snapshot looks it up.
@available(Configuration 1.0, *)
struct CascadeContextIgnoringSnapshot {
	/// The snapshot that looks up each key without its cascade context.
	let upstream: any ConfigSnapshot
}

@available(Configuration 1.0, *)
extension CascadeContextIgnoringSnapshot: ConfigSnapshot {
	/// The name of the provider of the upstream snapshot.
	var providerName: String {
		upstream.providerName
	}

	func value(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
		try upstream.value(forKey: key.withoutCascadeContext, type: type)
	}
}
