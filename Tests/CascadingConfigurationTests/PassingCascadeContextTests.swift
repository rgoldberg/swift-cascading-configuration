//
// PassingCascadeContextTests.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

import CascadingConfiguration
import Testing

struct PassingCascadeContextTests {
	@available(Configuration 1.0, *)
	@Test(.timeLimit(.minutes(1)))
	func `passing cascade context keeps the cascade context for every kind of lookup`() async throws {
		// The in-memory provider only matches a key with the same context
		let key = AbsoluteConfigKey(["foo"], context: .baseScope(["tool"]).cascadeFloor(1))
		let passing = InMemoryProvider(values: [key: "bar"]).passingCascadeContext()
		#expect(try passing.value(forKey: key, type: .string).value?.content == "bar")
		#expect(try await passing.fetchValue(forKey: key, type: .string).value?.content == "bar")
		#expect(try passing.snapshot().value(forKey: key, type: .string).value?.content == "bar")
		let watchedResult = try await Task {
			try await passing.watchValue(forKey: key, type: .string) { updates in
				var iterator = updates.makeAsyncIterator()
				return try await iterator.next()?.get().value?.content
			}
		}
		.value
		#expect(watchedResult == "bar")
		let watchedSnapshotResult = try await Task {
			try await passing.watchSnapshot { updates in
				var iterator = updates.makeAsyncIterator()
				return try await iterator.next()?.value(forKey: key, type: .string).value?.content
			}
		}
		.value
		#expect(watchedSnapshotResult == "bar")
	}

	@available(Configuration 1.0, *)
	@Test
	func `passing cascade context keeps the provider name & descriptions`() {
		let upstream = InMemoryProvider(name: "user", values: [:])
		let passing = upstream.passingCascadeContext()
		#expect(passing.providerName == upstream.providerName)
		#expect(passing.snapshot().providerName == upstream.snapshot().providerName)
		#expect(String(describing: passing) == String(describing: upstream))
		#expect(String(reflecting: passing) == String(reflecting: upstream))
	}
}
