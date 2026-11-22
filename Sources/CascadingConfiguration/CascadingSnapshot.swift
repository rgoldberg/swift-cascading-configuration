//
// CascadingSnapshot.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

import Configuration

/// A configuration snapshot that falls back to less specific keys when its
/// upstream snapshots have no value for the requested key.
@available(Configuration 1.0, *)
struct CascadingSnapshot {
	/// The provider that created this snapshot, for its name & the settings of
	/// its upstream providers.
	var provider: CascadingProvider

	/// The upstream snapshots, in precedence order.
	var snapshots: [any ConfigSnapshot]
}

@available(Configuration 1.0, *)
extension CascadingSnapshot: ConfigSnapshot {
	/// The human-readable name of the snapshot, which matches that of the
	/// provider that created it.
	var providerName: String {
		provider.providerName
	}

	/// Returns the value for the specified key, or for the most specific
	/// cascading key that has one.
	///
	/// - Parameters:
	///   - key: The configuration key to look up.
	///   - type: The expected configuration value type.
	/// - Returns: The 1st lookup result that has a value, or the result of the
	///   1st lookup if no upstream snapshot has a value, with an encoded key that
	///   also names its upstream provider & the key that the upstream snapshot
	///   was asked for.
	/// - Throws: A ``CascadingProvider/InvalidCascadeContextError`` if the
	///   context of `key` holds an invalid cascade context, else the 1st error
	///   thrown by an upstream snapshot.
	func value(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
		try cascadingValue(of: cascadingLookups(forKey: key, upstreams: provider.upstreams)) { lookup in
			// Names the upstream provider, not its snapshot, like a lookup of the
			// provider
			try snapshots[lookup.upstreamIndex]
				.value(forKey: lookup.key, type: type)
				.annotated(with: lookup, provider: provider.upstreams[lookup.upstreamIndex].provider)
		}
	}
}
