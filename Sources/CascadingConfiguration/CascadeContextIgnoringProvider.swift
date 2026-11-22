//
// CascadeContextIgnoringProvider.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

import Configuration

/// A provider that removes the cascade context from the context of each key
/// before its upstream provider looks it up.
@available(Configuration 1.0, *)
struct CascadeContextIgnoringProvider {
	/// The provider that looks up each key without its cascade context.
	///
	/// An existential, so that `ignoringCascadeContext()` can cast to this type
	/// without naming the type of its upstream provider.
	let upstream: any ConfigProvider
}

@available(Configuration 1.0, *)
extension CascadeContextIgnoringProvider: ConfigProvider {
	/// The name of the upstream provider.
	var providerName: String {
		upstream.providerName
	}

	func value(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
		try upstream.value(forKey: key.withoutCascadeContext, type: type)
	}

	func fetchValue(forKey key: AbsoluteConfigKey, type: ConfigType) async throws -> LookupResult {
		try await upstream.fetchValue(forKey: key.withoutCascadeContext, type: type)
	}

	func watchValue<Return: ~Copyable>(
		forKey key: AbsoluteConfigKey,
		type: ConfigType,
		updatesHandler: (
			_ updates: ConfigUpdatesAsyncSequence<Result<LookupResult, any Error>, Never>,
		) async throws -> Return,
	) async throws -> Return {
		try await upstream.watchValue(forKey: key.withoutCascadeContext, type: type, updatesHandler: updatesHandler)
	}

	func snapshot() -> any ConfigSnapshot {
		CascadeContextIgnoringSnapshot(upstream: upstream.snapshot())
	}

	func watchSnapshot<Return: ~Copyable>(
		updatesHandler: (_ updates: ConfigUpdatesAsyncSequence<any ConfigSnapshot, Never>) async throws -> Return,
	) async throws -> Return {
		try await upstream.watchSnapshot { updates in
			try await updatesHandler(.init(updates.map { CascadeContextIgnoringSnapshot(upstream: $0) }))
		}
	}
}

@available(Configuration 1.0, *)
extension CascadeContextIgnoringProvider: CustomStringConvertible {
	/// The description of the upstream provider.
	var description: String {
		.init(describing: upstream)
	}
}

@available(Configuration 1.0, *)
extension CascadeContextIgnoringProvider: CustomDebugStringConvertible {
	/// The debug description of the upstream provider.
	var debugDescription: String {
		.init(reflecting: upstream)
	}
}
