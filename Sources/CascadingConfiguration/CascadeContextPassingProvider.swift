//
// CascadeContextPassingProvider.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

import Configuration

/// A provider that ``ConfigProvider/ignoringCascadeContextUnlessCascading``
/// returns unchanged, which otherwise behaves exactly like its upstream
/// provider.
@available(Configuration 1.0, *)
struct CascadeContextPassingProvider {
	/// The provider that looks up each key with its cascade context.
	let upstream: any ConfigProvider
}

@available(Configuration 1.0, *)
extension CascadeContextPassingProvider: ConfigProvider {
	/// The name of the upstream provider.
	var providerName: String {
		upstream.providerName
	}

	func value(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
		try upstream.value(forKey: key, type: type)
	}

	func fetchValue(forKey key: AbsoluteConfigKey, type: ConfigType) async throws -> LookupResult {
		try await upstream.fetchValue(forKey: key, type: type)
	}

	func watchValue<Return: ~Copyable>(
		forKey key: AbsoluteConfigKey,
		type: ConfigType,
		updatesHandler: (
			_ updates: ConfigUpdatesAsyncSequence<Result<LookupResult, any Error>, Never>,
		) async throws -> Return,
	) async throws -> Return {
		try await upstream.watchValue(forKey: key, type: type, updatesHandler: updatesHandler)
	}

	func snapshot() -> any ConfigSnapshot {
		upstream.snapshot()
	}

	func watchSnapshot<Return: ~Copyable>(
		updatesHandler: (_ updates: ConfigUpdatesAsyncSequence<any ConfigSnapshot, Never>) async throws -> Return,
	) async throws -> Return {
		try await upstream.watchSnapshot(updatesHandler: updatesHandler)
	}
}

@available(Configuration 1.0, *)
extension CascadeContextPassingProvider: CustomStringConvertible {
	/// The description of the upstream provider.
	var description: String {
		.init(describing: upstream)
	}
}

@available(Configuration 1.0, *)
extension CascadeContextPassingProvider: CustomDebugStringConvertible {
	/// The debug description of the upstream provider.
	var debugDescription: String {
		.init(reflecting: upstream)
	}
}
