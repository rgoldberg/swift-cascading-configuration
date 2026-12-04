//
// CascadingProviderTests.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

import CascadingConfiguration
import ConfigurationTesting
import Testing

/// The bytes of a byte configuration value that the compat test expects.
private let magic = [UInt8(0x6d), 0x61, 0x67, 0x69, 0x63]

/// The bytes of another byte configuration value that the compat test expects.
private let magic2 = [UInt8(0x6d), 0x61, 0x67, 0x69, 0x63, 0x32]

struct CascadingProviderTests {
	@available(Configuration 1.0, *)
	@Test
	func `get value prefers most specific key`() throws {
		let result = try CascadingProvider(
			providers: // swiftformat:disable:next wrap
			.init(InMemoryProvider(values: ["a.b.setting": "specific", "a.setting": "middle", "setting": "general"])),
		)
		.value(forKey: ["a", "b", "setting"], type: .string)
		#expect(result.value?.content == "specific")
		#expect(result.encodedKey == "providers[0]: InMemoryProvider[]: a.b.setting as a.b.setting")
	}

	@available(Configuration 1.0, *)
	@Test
	func `get value cascades to less specific keys`() throws {
		let provider =
			CascadingProvider(providers: .init(InMemoryProvider(values: ["a.setting": "middle", "setting": "general"])))

		let middleResult = try provider.value(forKey: ["a", "b", "c", "setting"], type: .string)
		#expect(middleResult.value?.content == "middle")
		#expect(middleResult.encodedKey == "providers[0]: InMemoryProvider[]: a.setting as a.setting")

		let generalResult = try provider.value(forKey: ["x", "setting"], type: .string)
		#expect(generalResult.value?.content == "general")
		#expect(generalResult.encodedKey == "providers[0]: InMemoryProvider[]: setting as setting")
	}

	@available(Configuration 1.0, *)
	@Test
	func `get value only removes innermost scope components`() throws {
		// "b.setting" is not a cascading key of "a.b.setting", whose scope
		// components are removed from the inside out
		let result = try CascadingProvider(providers: .init(InMemoryProvider(values: ["b.setting": "unrelated"])))
			.value(forKey: ["a", "b", "setting"], type: .string)
		#expect(result.value == nil)
		#expect(result.encodedKey == "providers[0]: InMemoryProvider[]: a.b.setting as a.b.setting")
	}

	@available(Configuration 1.0, *)
	@Test
	func `get value key specificity over provider order`() throws {
		let result = try CascadingProvider(
			providers: // swiftformat:disable:next wrap
			.init(InMemoryProvider(name: "1st", values: ["setting": "1st general"])),
			.init(InMemoryProvider(name: "2nd", values: ["a.setting": "2nd specific"])),
		)
		.value(forKey: ["a", "setting"], type: .string)
		#expect(result.value?.content == "2nd specific")
	}

	@available(Configuration 1.0, *)
	@Test
	func `get value provider order within key`() throws {
		let result = try CascadingProvider(
			providers: // swiftformat:disable:next wrap
			.init(InMemoryProvider(name: "1st", values: ["setting": "1st"])),
			.init(InMemoryProvider(name: "2nd", values: ["setting": "2nd"])),
		)
		.value(forKey: ["a", "setting"], type: .string)
		#expect(result.value?.content == "1st")
	}

	@available(Configuration 1.0, *)
	@Test
	func `get value encoded key names upstream provider of same type & cascaded key`() throws {
		let result = try CascadingProvider(
			providers: // swiftformat:disable:next wrap
			.init(InMemoryProvider(name: "1st", values: [:])),
			.init(InMemoryProvider(name: "2nd", values: ["tool.a.setting": "2nd"]), baseScope: ["tool"]),
		)
		.value(forKey: ["a", "b", "setting"], type: .string)
		#expect(result.encodedKey == "providers[1]: InMemoryProvider[2nd]: tool.a.setting as tool.a.setting")
	}

	@available(Configuration 1.0, *)
	@Test
	func `get value encoded key names each level of wrapped cascading providers`() throws {
		let result = try CascadingProvider(
			providers: // swiftformat:disable:next wrap
			.init(InMemoryProvider(name: "1st", values: [:])),
			.init(
				CascadingProvider(providers: .init(InMemoryProvider(name: "inner", values: ["setting": "inner"])))
					.ignoringCascadeContext(),
			),
		)
		.value(forKey: ["a", "setting"], type: .string)
		#expect(
			result.encodedKey == """
				providers[1]: CascadingProvider[providers: InMemoryProvider[inner]]: a.setting \
				as providers[0]: InMemoryProvider[inner]: setting as setting
				""",
		)
	}

	@available(Configuration 1.0, *)
	@Test
	func `get value encoded key names cascaded key without cascade context`() throws {
		let result = try CascadingProvider(
			providers: .init(
				InMemoryProvider(values: [.init(["setting"], context: ["environment": "production"]): "general"]),
			),
		)
		.value(forKey: .init(["a", "setting"], context: ["environment": "production"].cascadeFloor(0)), type: .string)
		#expect(
			result.encodedKey
				== "providers[0]: InMemoryProvider[]: setting [environment=production] as setting [environment=production]",
		)
	}

	@available(Configuration 1.0, *)
	@Test
	func `get value error halts cascading`() {
		let recorder = KeyRecordingProvider()
		#expect(throws: FailingProvider.TestError.self) {
			try CascadingProvider(
				providers: // swiftformat:disable:next wrap
				.init(FailingProvider(failingKey: ["a", "setting"])),
				.init(recorder),
				.init(InMemoryProvider(values: ["setting": "unreachable"])),
			)
			.value(forKey: ["a", "setting"], type: .string)
		}
		#expect(recorder.keys.isEmpty)
	}

	@available(Configuration 1.0, *)
	@Test
	func `fetch value error halts cascading`() async {
		let recorder = KeyRecordingProvider()
		await #expect(throws: FailingProvider.TestError.self) {
			try await CascadingProvider(
				providers: // swiftformat:disable:next wrap
				.init(FailingProvider(failingKey: ["a", "setting"])),
				.init(recorder),
				.init(InMemoryProvider(values: ["setting": "unreachable"])),
			)
			.fetchValue(forKey: ["a", "setting"], type: .string)
		}
		#expect(recorder.keys.isEmpty)
	}

	@available(Configuration 1.0, *)
	@Test(.timeLimit(.minutes(1)))
	func `watch value error halts cascading`() async throws {
		try await CascadingProvider(
			providers: // swiftformat:disable:next wrap
			.init(FailingProvider(failingKey: ["a", "setting"])),
			.init(InMemoryProvider(values: ["setting": "unreachable"])),
		)
		.watchValue(forKey: ["a", "setting"], type: .string) { updates in
			var iterator = updates.makeAsyncIterator()
			await #expect(throws: FailingProvider.TestError.self) { try await iterator.next(isolation: #isolation)?.get() }
		}
	}

	@available(Configuration 1.0, *)
	@Test(.timeLimit(.minutes(1)))
	func `watch value prefers more specific value over less specific error`() async throws {
		try await CascadingProvider(
			providers: // swiftformat:disable:next wrap
			.init(InMemoryProvider(values: ["a.setting": "specific"])),
			.init(FailingProvider(failingKey: ["setting"])),
		)
		.watchValue(forKey: ["a", "setting"], type: .string) { updates in
			var iterator = updates.makeAsyncIterator()
			let result = try await iterator.next(isolation: #isolation)?.get()
			#expect(result?.value?.content == "specific")
		}
	}

	@available(Configuration 1.0, *)
	@Test(.timeLimit(.minutes(1)))
	func `watch value without value returns result of 1st lookup`() async throws {
		try await CascadingProvider(
			providers: // swiftformat:disable:next wrap
			.init(InMemoryProvider(name: "1st", values: [:])),
			.init(InMemoryProvider(name: "2nd", values: [:]), baseScope: ["tool"]),
		)
		.watchValue(forKey: ["a", "setting"], type: .string) { updates in
			var iterator = updates.makeAsyncIterator()
			let result = try await iterator.next(isolation: #isolation)?.get()
			#expect(result?.value == nil)
			#expect(result?.encodedKey == "providers[0]: InMemoryProvider[1st]: a.setting as a.setting")
		}
	}

	@available(Configuration 1.0, *)
	@Test(.timeLimit(.minutes(1)))
	func `watch value encoded key names upstream provider of same type & cascaded key`() async throws {
		try await CascadingProvider(
			providers: // swiftformat:disable:next wrap
			.init(InMemoryProvider(name: "1st", values: [:])),
			.init(InMemoryProvider(name: "2nd", values: ["tool.a.setting": "2nd"]), baseScope: ["tool"]),
		)
		.watchValue(forKey: ["a", "b", "setting"], type: .string) { updates in
			var iterator = updates.makeAsyncIterator()
			let result = try await iterator.next(isolation: #isolation)?.get()
			#expect(result?.encodedKey == "providers[1]: InMemoryProvider[2nd]: tool.a.setting as tool.a.setting")
		}
	}

	@available(Configuration 1.0, *)
	@Test
	func `cascade floor through reader`() {
		let config =
			ConfigReader(provider: CascadingProvider(providers: .init(InMemoryProvider(values: ["setting": "general"]))))
		#expect(config.string(forKey: "a.setting") == "general")
		#expect(config.string(forKey: .init("a.setting", context: .cascadeFloor(1))) == nil)
	}

	@available(Configuration 1.0, *)
	@Test
	func `cascade floor limits fetch`() async throws {
		let result = try await CascadingProvider(providers: .init(InMemoryProvider(values: ["setting": "general"])))
			.fetchValue(forKey: .init(["a", "b", "setting"], context: .cascadeFloor(1)), type: .string)
		#expect(result.value == nil)
		#expect(result.encodedKey == "providers[0]: InMemoryProvider[]: a.b.setting as a.b.setting")
	}

	@available(Configuration 1.0, *)
	@Test(.timeLimit(.minutes(1)))
	func `cascade floor limits watch`() async throws {
		let upstream = MutableInMemoryProvider(initialValues: ["setting": "general"])
		try await withThrowingTaskGroup(of: Void.self) { group in
			let future1 = TestFuture<ConfigContent?>(name: "future1")
			let future2 = TestFuture<ConfigContent?>(name: "future2")
			group.addTask {
				try await CascadingProvider(providers: .init(upstream))
					.watchValue(forKey: .init(["a", "b", "setting"], context: .cascadeFloor(1)), type: .string) { updates in
						var iterator = updates.makeAsyncIterator()
						try await future1.fulfill(iterator.next()?.get().value?.content)
						try await future2.fulfill(iterator.next()?.get().value?.content)
					}
			}
			// "setting" has fewer scope components than the floor, so its value is
			// not found
			await #expect(future1.value == nil)

			upstream.setValue("middle", forKey: "a.setting")
			await #expect(future2.value == "middle")
			try await group.waitForAll()
		}
	}

	@available(Configuration 1.0, *)
	@Test
	func `fetch value cascades`() async throws {
		let provider = CascadingProvider(
			providers: // swiftformat:disable:next wrap
			.init(InMemoryProvider(name: "1st", values: ["setting": "1st general"])),
			.init(InMemoryProvider(name: "2nd", values: ["a.setting": "2nd specific"])),
		)

		let specificResult = try await provider.fetchValue(forKey: ["a", "b", "setting"], type: .string)
		#expect(specificResult.value?.content == "2nd specific")
		#expect(specificResult.encodedKey == "providers[1]: InMemoryProvider[2nd]: a.setting as a.setting")

		let absentResult = try await provider.fetchValue(forKey: ["a", "other"], type: .string)
		#expect(absentResult.value == nil)
		#expect(absentResult.encodedKey == "providers[0]: InMemoryProvider[1st]: a.other as a.other")
	}

	@available(Configuration 1.0, *)
	@Test(
		arguments: [
			AbsoluteConfigKey(["a", "setting"]),
			["setting"],
		],
	)
	func `fetch value fetches from upstreams`(fetchableKey: AbsoluteConfigKey) async throws {
		// The upstream provider has the value only when fetching it, for either the
		// requested key or a cascaded key
		let result = try await CascadingProvider(providers: .init(FetchOnlyProvider(fetchableKey: fetchableKey)))
			.fetchValue(forKey: ["a", "setting"], type: .string)
		#expect(result.value?.content == "fetched")
	}

	@available(Configuration 1.0, *)
	@Test(.timeLimit(.minutes(1)))
	func `watch value cascades`() async throws {
		let upstream = MutableInMemoryProvider(initialValues: ["setting": "general"])
		try await withThrowingTaskGroup(of: Void.self) { group in
			let future1 = TestFuture<ConfigContent?>(name: "future1")
			let future2 = TestFuture<ConfigContent?>(name: "future2")
			group.addTask {
				try await CascadingProvider(providers: .init(upstream))
					.watchValue(forKey: ["a", "setting"], type: .string) { updates in
						var iterator = updates.makeAsyncIterator()
						try await future1.fulfill(iterator.next()?.get().value?.content)
						try await future2.fulfill(iterator.next()?.get().value?.content)
					}
			}
			await #expect(future1.value == "general")

			upstream.setValue("specific", forKey: "a.setting")
			await #expect(future2.value == "specific")
			try await group.waitForAll()
		}
	}

	@available(Configuration 1.0, *)
	@Test(.timeLimit(.minutes(1)))
	func `watch value cascades once more specific value is removed`() async throws {
		let upstream = MutableInMemoryProvider(initialValues: ["a.setting": "specific", "setting": "general"])
		try await withThrowingTaskGroup(of: Void.self) { group in
			let future1 = TestFuture<ConfigContent?>(name: "future1")
			let future2 = TestFuture<ConfigContent?>(name: "future2")
			group.addTask {
				try await CascadingProvider(providers: .init(upstream))
					.watchValue(forKey: ["a", "setting"], type: .string) { updates in
						var iterator = updates.makeAsyncIterator()
						try await future1.fulfill(iterator.next()?.get().value?.content)
						try await future2.fulfill(iterator.next()?.get().value?.content)
					}
			}
			await #expect(future1.value == "specific")

			upstream.setValue(nil, forKey: "a.setting")
			await #expect(future2.value == "general")
			try await group.waitForAll()
		}
	}

	@available(Configuration 1.0, *)
	@Test(.timeLimit(.minutes(1)))
	func `watch value key specificity over provider order`() async throws {
		let first = MutableInMemoryProvider(name: "1st", initialValues: ["setting": "1st general"])
		let second = MutableInMemoryProvider(name: "2nd", initialValues: [:])
		try await withThrowingTaskGroup(of: Void.self) { group in
			let future1 = TestFuture<ConfigContent?>(name: "future1")
			let future2 = TestFuture<ConfigContent?>(name: "future2")
			let future3 = TestFuture<ConfigContent?>(name: "future3")
			group.addTask {
				try await CascadingProvider(providers: .init(first), .init(second))
					.watchValue(forKey: ["a", "setting"], type: .string) { updates in
						var iterator = updates.makeAsyncIterator()
						try await future1.fulfill(iterator.next()?.get().value?.content)
						try await future2.fulfill(iterator.next()?.get().value?.content)
						try await future3.fulfill(iterator.next()?.get().value?.content)
					}
			}
			await #expect(future1.value == "1st general")

			// The 2nd provider's specific value beats the 1st provider's general
			// value
			second.setValue("2nd specific", forKey: "a.setting")
			await #expect(future2.value == "2nd specific")

			// Within 1 key, the 1st provider's value beats the 2nd provider's value
			first.setValue("1st specific", forKey: "a.setting")
			await #expect(future3.value == "1st specific")
			try await group.waitForAll()
		}
	}

	@available(Configuration 1.0, *)
	@Test(.timeLimit(.minutes(1)))
	func `watch snapshot key specificity over provider order`() async throws {
		let first = MutableInMemoryProvider(name: "1st", initialValues: ["setting": "1st general"])
		let second = MutableInMemoryProvider(name: "2nd", initialValues: ["setting": "2nd general"])
		try await withThrowingTaskGroup(of: Void.self) { group in
			let future1 = TestFuture<ConfigContent?>(name: "future1")
			let future2 = TestFuture<ConfigContent?>(name: "future2")
			group.addTask {
				try await CascadingProvider(providers: .init(first), .init(second)).watchSnapshot { updates in
					var iterator = updates.makeAsyncIterator()
					let key = AbsoluteConfigKey(["a", "setting"])
					try await future1.fulfill(iterator.next()?.value(forKey: key, type: .string).value?.content)
					try await future2.fulfill(iterator.next()?.value(forKey: key, type: .string).value?.content)
				}
			}
			// Within 1 key, the 1st provider's value beats the 2nd provider's value
			await #expect(future1.value == "1st general")

			// The 2nd provider's specific value beats the 1st provider's general
			// value
			second.setValue("2nd specific", forKey: "a.setting")
			await #expect(future2.value == "2nd specific")
			try await group.waitForAll()
		}
	}

	@available(Configuration 1.0, *)
	@Test(.timeLimit(.minutes(1)))
	func `canceling watch value ends updates`() async throws {
		let upstream = MutableInMemoryProvider(initialValues: [:])
		let future = TestFuture<Void>(name: "future")
		let task = Task {
			try await CascadingProvider(providers: .init(upstream), .init(upstream))
				.watchValue(forKey: ["a", "setting"], type: .string) { updates in
					var iterator = updates.makeAsyncIterator()
					_ = try await iterator.next()
					future.fulfill(())
					// Ends iff canceling the task ends the updates
					while try await iterator.next() != nil {}
				}
		}
		await future.value
		task.cancel()
		try await task.value
	}

	@available(Configuration 1.0, *)
	@Test(.timeLimit(.minutes(1)))
	func `canceling watch snapshot ends updates`() async throws {
		let upstream = MutableInMemoryProvider(initialValues: [:])
		let future = TestFuture<Void>(name: "future")
		let task = Task {
			try await CascadingProvider(providers: .init(upstream), .init(upstream)).watchSnapshot { updates in
				var iterator = updates.makeAsyncIterator()
				_ = try await iterator.next()
				future.fulfill(())
				// Ends iff canceling the task ends the updates
				while try await iterator.next() != nil {}
			}
		}
		await future.value
		task.cancel()
		try await task.value
	}

	@available(Configuration 1.0, *)
	@Test
	func `snapshot ignores later upstream changes`() throws {
		let upstream = MutableInMemoryProvider(initialValues: ["setting": "old"])
		let snapshot = CascadingProvider(providers: .init(upstream)).snapshot()
		upstream.setValue("new", forKey: "setting")
		#expect(try snapshot.value(forKey: ["a", "setting"], type: .string).value?.content == "old")
	}

	@available(Configuration 1.0, *)
	@Test
	func `later provider consulted after whole cascade`() {
		let config = ConfigReader(
			providers: [
				CascadingProvider(providers: .init(InMemoryProvider(name: "primary", values: ["setting": "primary"]))),
				CascadingProvider(
					providers: .init(InMemoryProvider(name: "later", values: ["a.setting": "later specific", "other": "later"])),
				),
			],
		)
		// The primary cascade's general value beats the later provider's specific
		// value
		#expect(config.string(forKey: "a.setting") == "primary")
		// The later provider cascades by itself once the primary cascade finds
		// nothing
		#expect(config.string(forKey: "a.b.other") == "later")
	}

	@available(Configuration 1.0, *)
	@Test(.timeLimit(.minutes(1)))
	func compat() async throws {
		let upstream = InMemoryProvider(
			name: "test",
			values: [
				"string": "Hello",
				"other.string": "Other Hello",
				"int": 42,
				"other.int": 24,
				"double": 3.14,
				"other.double": 2.72,
				"bool": true,
				"other.bool": false,
				"bytes": .init(.bytes(magic), isSecret: false),
				"other.bytes": .init(.bytes(magic2), isSecret: false),
				"stringy.array": .init(.stringArray(["Hello", "World"]), isSecret: false),
				"other.stringy.array": .init(.stringArray(["Hello", "Swift"]), isSecret: false),
				"inty.array": .init(.intArray([42, 24]), isSecret: false),
				"other.inty.array": .init(.intArray([16, 32]), isSecret: false),
				"doubly.array": .init(.doubleArray([3.14, 2.72]), isSecret: false),
				"other.doubly.array": .init(.doubleArray([0.9, 1.8]), isSecret: false),
				"booly.array": .init(.boolArray([true, false]), isSecret: false),
				"other.booly.array": .init(.boolArray([false, true, true]), isSecret: false),
				"byteChunky.array": .init(.byteChunkArray([magic, magic2]), isSecret: false),
				"other.byteChunky.array": .init(.byteChunkArray([magic, magic2, magic]), isSecret: false),
			],
		)

		// The compat test expects no value for keys like "absent.string", which a
		// cascade would find at "string", so give every key a cascade floor that
		// prevents cascading
		try await ProviderCompatTest(provider: CascadingProvider(providers: .init(upstream, cascadeFloor: .noCascading)))
			.runTest()
	}

	@available(Configuration 1.0, *)
	@Test
	func `provider name`() {
		#expect(
			CascadingProvider(
				providers: // swiftformat:disable:next wrap
				.init(InMemoryProvider(name: "1st", values: [:])),
				.init(InMemoryProvider(name: "2nd", values: [:])),
			)
			.providerName == "CascadingProvider[providers: InMemoryProvider[1st], InMemoryProvider[2nd]]",
		)
	}

	@available(Configuration 1.0, *)
	@Test
	func description() {
		#expect(
			CascadingProvider(
				providers: // swiftformat:disable:next wrap
				.init(InMemoryProvider(name: "1st", values: [:]), baseScope: ["org", "tool"], cascadeFloor: 1),
				.init(InMemoryProvider(name: "2nd", values: [:]), baseScopeCascadeFloor: 0),
			)
			.description == """
				CascadingProvider[providers: \
				Upstream[provider: InMemoryProvider[1st, 0 values], baseScope: ["org", "tool"], \
				cascadeFloor: 1, baseScopeCascadeFloor: noCascading], \
				Upstream[provider: InMemoryProvider[2nd, 0 values], baseScope: [], \
				cascadeFloor: 0, baseScopeCascadeFloor: 0]]
				""",
		)
	}

	@available(Configuration 1.0, *)
	@Test
	func `debug description`() {
		#expect(
			CascadingProvider(providers: .init(InMemoryProvider(name: "1st", values: [:]))).debugDescription == """
				CascadingProvider[providers: Upstream[provider: InMemoryProvider[1st, 0 values: ], baseScope: [], \
				cascadeFloor: 0, baseScopeCascadeFloor: noCascading]]
				""",
		)
	}

	@available(Configuration 1.0, *)
	@Test
	func `variadic upstream providers keep their order`() {
		let first = CascadingProvider.Upstream(InMemoryProvider(name: "1st", values: [:]))
		let second = CascadingProvider.Upstream(InMemoryProvider(name: "2nd", values: [:]))
		#expect(
			CascadingProvider(providers: first, second).description
				== CascadingProvider(providers: [first, second]).description,
		)
	}

	// Swift Testing has exit tests only on macOS, Linux, FreeBSD, OpenBSD &
	// Windows (e.g., not on Android or iOS)
	#if os(macOS) || os(Linux) || os(FreeBSD) || os(OpenBSD) || os(Windows)
	@available(Configuration 1.0, *)
	@Test
	func `no upstream providers fails`() async {
		await #expect(processExitsWith: .failure) { _ = CascadingProvider(providers: []) }
	}
	#endif
}
