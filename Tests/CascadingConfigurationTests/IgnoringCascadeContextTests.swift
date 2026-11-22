//
// IgnoringCascadeContextTests.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

import CascadingConfiguration
import Testing

struct IgnoringCascadeContextTests {
	@available(Configuration 1.0, *)
	@Test
	func `ignoring cascade context removes only the cascade context`() throws {
		let upstream =
			InMemoryProvider(values: [.init(["foo"]): "bar", .init(["baz"], context: ["environment": "production"]): "qux"])
		let cascadeContext = ConfigKey.Context.baseScope(["tool"]).cascadeFloor(1).baseScopeCascadeFloor(0)

		// The in-memory provider only matches a key with the same context, so the
		// cascade context hides its value
		let cascadeContextKey = AbsoluteConfigKey(["foo"], context: cascadeContext)
		#expect(try upstream.value(forKey: cascadeContextKey, type: .string).value == nil)

		let ignoring = upstream.ignoringCascadeContext()
		#expect(try ignoring.value(forKey: cascadeContextKey, type: .string).value?.content == "bar")
		#expect(try ignoring.value(forKey: ["foo"], type: .string).value?.content == "bar")

		// The rest of the context is kept
		let cascadeAndOtherContextKey =
			AbsoluteConfigKey(["baz"], context: cascadeContext.merging(["environment": "production"]) { $1 })
		#expect(try ignoring.value(forKey: cascadeAndOtherContextKey, type: .string).value?.content == "qux")
	}

	@available(Configuration 1.0, *)
	@Test
	func `ignoring cascade context removes an invalid cascade context`() throws {
		let key = AbsoluteConfigKey(
			["foo"],
			context: ["cascadingConfiguration.baseScope.count": 2, "cascadingConfiguration.baseScope.0": "git"],
		)
		let ignoring = InMemoryProvider(values: [.init(["foo"]): "bar"]).ignoringCascadeContext()
		#expect(try ignoring.value(forKey: key, type: .string).value?.content == "bar")
	}

	@available(Configuration 1.0, *)
	@Test
	func `ignoring cascade context does not wrap a provider that it returned`() {
		let ignoring = InMemoryProvider(values: [:]).ignoringCascadeContext().ignoringCascadeContext()
		#expect(Mirror(reflecting: ignoring).descendant("upstream") is InMemoryProvider)
	}

	@available(Configuration 1.0, *)
	@Test
	func `ignoring cascade context keeps the provider name & descriptions`() {
		let upstream = InMemoryProvider(name: "user", values: [:])
		let ignoring = upstream.ignoringCascadeContext()
		#expect(ignoring.providerName == upstream.providerName)
		#expect(ignoring.snapshot().providerName == upstream.snapshot().providerName)
		#expect(String(describing: ignoring) == String(describing: upstream))
		#expect(String(reflecting: ignoring) == String(reflecting: upstream))
	}

	@available(Configuration 1.0, *)
	@Test(.timeLimit(.minutes(1)))
	func `ignoring cascade context applies to every kind of lookup`() async throws {
		let ignoring = InMemoryProvider(values: [.init(["foo"]): "bar"]).ignoringCascadeContext()
		let key = AbsoluteConfigKey(["foo"], context: .baseScope(["tool"]).cascadeFloor(1))
		#expect(try await ignoring.fetchValue(forKey: key, type: .string).value?.content == "bar")
		#expect(try ignoring.snapshot().value(forKey: key, type: .string).value?.content == "bar")
		let watchedResult = try await Task {
			try await ignoring.watchValue(forKey: key, type: .string) { updates in
				var iterator = updates.makeAsyncIterator()
				return try await iterator.next()?.get().value?.content
			}
		}
		.value
		#expect(watchedResult == "bar")
		let watchedSnapshotResult = try await Task {
			try await ignoring.watchSnapshot { updates in
				var iterator = updates.makeAsyncIterator()
				return try await iterator.next()?.value(forKey: key, type: .string).value?.content
			}
		}
		.value
		#expect(watchedSnapshotResult == "bar")
	}
}
