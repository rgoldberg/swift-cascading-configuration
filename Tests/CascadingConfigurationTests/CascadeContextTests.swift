//
// CascadeContextTests.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

import CascadingConfiguration
import Testing

struct CascadeContextTests {
	@available(Configuration 1.0, *)
	@Test
	func `cascade floor context items`() {
		#expect(ConfigKey.Context.cascadeFloor(1) == ["cascadingConfiguration.cascadeFloor": 1])
		#expect(ConfigKey.Context.cascadeFloor(.noCascading) == ["cascadingConfiguration.cascadeFloor": .int(.max)])
	}

	@available(Configuration 1.0, *)
	@Test
	func `base scope cascade floor context items`() {
		#expect(ConfigKey.Context.baseScopeCascadeFloor(0) == ["cascadingConfiguration.baseScopeCascadeFloor": 0])
	}

	@available(Configuration 1.0, *)
	@Test
	func `base scope context items`() {
		#expect(ConfigKey.Context.baseScope([]) == ["cascadingConfiguration.baseScope.count": 0])
		#expect(
			ConfigKey.Context.baseScope(["org", "tool"])
				== [
					"cascadingConfiguration.baseScope.count": 2,
					"cascadingConfiguration.baseScope.0": "org",
					"cascadingConfiguration.baseScope.1": "tool",
				],
		)
	}

	@available(Configuration 1.0, *)
	@Test
	func `context items replace their own kind only`() {
		#expect(
			["environment": "production", "cascadingConfiguration.baseScopeCount": "kept"]
				.cascadeFloor(2)
				.baseScopeCascadeFloor(1)
				.baseScope(["org", "tool"])
				.cascadeFloor(1)
				.baseScopeCascadeFloor(0)
				// Leaves no context item of the replaced base scope
				.baseScope(["git"])
				== [
					"environment": "production",
					"cascadingConfiguration.baseScopeCount": "kept",
					"cascadingConfiguration.cascadeFloor": 1,
					"cascadingConfiguration.baseScopeCascadeFloor": 0,
					"cascadingConfiguration.baseScope.count": 1,
					"cascadingConfiguration.baseScope.0": "git",
				],
		)
	}

	@available(Configuration 1.0, *)
	@Test
	func `cascade context removed from upstream context`() throws {
		let upstream = KeyRecordingProvider()
		let key = AbsoluteConfigKey(
			["a", "setting"],
			context: [
				"environment": "production",
				// Not in the cascade context, despite sharing its name with the base
				// scope context items
				"baseScope.0": "kept",
			]
				.baseScope(["tool"])
				.cascadeFloor(1)
				.baseScopeCascadeFloor(0),
		)
		_ = try CascadingProvider(providers: .init(upstream)).value(forKey: key, type: .string)
		#expect(upstream.contexts == [["baseScope.0": "kept", "environment": "production"]])
	}

	@available(Configuration 1.0, *)
	@Test(
		arguments: // swiftformat:disable:next wrap
		["cascadingConfiguration.cascadeFloor", "cascadingConfiguration.baseScopeCascadeFloor"],
		[ConfigContextValue("0"), -1],
	)
	func `floor throws unless nonnegative integer`(contextKey: String, floor: ConfigContextValue) {
		let recorder = KeyRecordingProvider()
		let error = #expect(throws: CascadingProvider.InvalidCascadeContextError.self) {
			try CascadingProvider(providers: .init(recorder, baseScope: ["tool"]))
				.value(
					forKey: .init(["a", "setting"], context: ["environment": "production", contextKey: floor]),
					type: .string,
				)
		}
		#expect(error?.context == [contextKey: floor])
		#expect(recorder.keys.isEmpty)
	}

	@available(Configuration 1.0, *)
	@Test
	func `invalid cascade context error holds every invalid context item`() {
		let context = [
			"cascadingConfiguration.cascadeFloor": ConfigContextValue(-1),
			"cascadingConfiguration.baseScopeCascadeFloor": "0",
			"cascadingConfiguration.baseScope.0": "git",
		]
		let error = #expect(throws: CascadingProvider.InvalidCascadeContextError.self) {
			try CascadingProvider(providers: .init(KeyRecordingProvider()))
				.value(
					forKey: .init(["setting"], context: context.merging(["environment": "production"]) { $1 }),
					type: .string,
				)
		}
		#expect(error?.context == context)
	}

	@available(Configuration 1.0, *)
	@Test(
		arguments: [
			// The base scope claims 2 components, but has only 1
			[
				"cascadingConfiguration.baseScope.count": ConfigContextValue(2),
				"cascadingConfiguration.baseScope.0": "git",
			],
			// The base scope claims more components than any context can hold
			["cascadingConfiguration.baseScope.count": .int(.max)],
			// The base scope claims a negative number of components
			["cascadingConfiguration.baseScope.count": -1],
			// A base scope component is not a string
			["cascadingConfiguration.baseScope.count": 1, "cascadingConfiguration.baseScope.0": 1],
			// The base scope has a component, but no count
			["cascadingConfiguration.baseScope.0": "git"],
			// The count of the base scope is not an integer
			["cascadingConfiguration.baseScope.count": "1", "cascadingConfiguration.baseScope.0": "git"],
			// The base scope has as many components as it claims, but lacks the
			// component at index 1
			[
				"cascadingConfiguration.baseScope.count": 2,
				"cascadingConfiguration.baseScope.0": "org",
				"cascadingConfiguration.baseScope.2": "git",
			],
		],
	)
	func `invalid base scope context throws`(context: ConfigKey.Context) {
		let recorder = KeyRecordingProvider()
		let error = #expect(throws: CascadingProvider.InvalidCascadeContextError.self) {
			try CascadingProvider(providers: .init(recorder, baseScope: ["tool"]))
				.value(forKey: .init(["pager"], context: ["environment": "production"].merging(context) { $1 }), type: .string)
		}
		#expect(error?.context == context)
		#expect(recorder.keys.isEmpty)
	}

	@available(Configuration 1.0, *)
	@Test(.timeLimit(.minutes(1)))
	func `invalid cascade context throws from every kind of lookup`() async {
		let recorder = KeyRecordingProvider()
		let provider = CascadingProvider(providers: .init(recorder))
		let key = AbsoluteConfigKey(["pager"], context: ["cascadingConfiguration.baseScope.0": "git"])
		await #expect(throws: CascadingProvider.InvalidCascadeContextError.self) {
			try await provider.fetchValue(forKey: key, type: .string)
		}
		#expect(throws: CascadingProvider.InvalidCascadeContextError.self) {
			try provider.snapshot().value(forKey: key, type: .string)
		}
		await #expect(throws: CascadingProvider.InvalidCascadeContextError.self) {
			try await provider.watchValue(forKey: key, type: .string) { _ in }
		}
		#expect(recorder.keys.isEmpty)
	}

	@available(Configuration 1.0, *)
	@Test(
		arguments: [
			// The merged context holds the component of index 1 of the reader's base
			// scope beyond the count of the key's base scope
			(["org", "tool"], ["git"], ["git.x.pager", "git.pager"]),
			(["org"], [], ["x.pager", "pager"]),
		],
	)
	func `base scope context of key overrides that of scoped reader`(
		readerBaseScope: [String],
		keyBaseScope: [String],
		expected: [String],
	) {
		let recorder = KeyRecordingProvider()
		_ = ConfigReader(provider: CascadingProvider(providers: .init(recorder, baseScope: ["tool"])))
			.scoped(to: .init("x", context: .baseScope(readerBaseScope)))
			.string(forKey: .init("pager", context: .baseScope(keyBaseScope)))
		#expect(recorder.keys == expected)
	}
}
