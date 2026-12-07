//
// CascadingLookupTests.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

import CascadingConfiguration
import Testing

struct CascadingLookupTests {
	@available(Configuration 1.0, *)
	@Test
	func `base scope is prepended but never removed by default`() throws {
		let recorder = KeyRecordingProvider()
		_ = try CascadingProvider(providers: .init(recorder, baseScope: ["tool"]), .init(recorder))
			.value(forKey: ["install", "limit"], type: .string)
		#expect(recorder.keys == ["tool.install.limit", "install.limit", "tool.limit", "limit"])
	}

	@available(Configuration 1.0, *)
	@Test
	func `base scope is prepended to empty key`() throws {
		let scoped = KeyRecordingProvider()
		let unscoped = KeyRecordingProvider()
		_ = try CascadingProvider(providers: .init(scoped, baseScope: ["tool"]), .init(unscoped))
			.value(forKey: [], type: .string)
		#expect(scoped.keys == ["tool"])
		#expect(unscoped.keys == [""])
	}

	@available(Configuration 1.0, *)
	@Test
	func `empty key cascades like any other key`() throws {
		let recorder = KeyRecordingProvider()
		let provider = CascadingProvider(providers: .init(recorder, baseScope: ["org", "tool"]))
		_ = try provider.value(forKey: .init([], context: .baseScopeCascadeFloor(0)), type: .string)
		#expect(recorder.keys == ["org.tool", "org", ""])
		// A nonzero cascade floor keeps the whole base scope
		_ = try provider.value(forKey: .init([], context: .cascadeFloor(1).baseScopeCascadeFloor(0)), type: .string)
		#expect(recorder.keys == ["org.tool", "org", "", "org.tool"])
	}

	@available(Configuration 1.0, *)
	@Test
	func `empty key removes cascade context & applies base scope context`() throws {
		let unscoped = KeyRecordingProvider()
		let scoped = KeyRecordingProvider()
		_ = try CascadingProvider(providers: .init(unscoped), .init(scoped, baseScope: ["tool"]))
			.value(forKey: .init([], context: ["environment": "production"].baseScope(["git"])), type: .string)
		#expect(unscoped.contexts == [["environment": "production"]])
		#expect(scoped.keys == ["git"])
	}

	@available(Configuration 1.0, *)
	@Test
	func `lookups interleave upstreams by step`() throws {
		let recorder = KeyRecordingProvider()
		_ = try CascadingProvider(
			providers: // swiftformat:disable:next wrap
			.init(recorder, baseScope: ["tool"], baseScopeCascadeFloor: 0),
			.init(recorder, baseScope: ["org", "tool"], baseScopeCascadeFloor: 0),
		)
		.value(forKey: ["pager"], type: .string)
		#expect(recorder.keys == ["tool.pager", "org.tool.pager", "pager", "org.pager", "pager"])
	}

	@available(Configuration 1.0, *)
	@Test(
		arguments: [
			(CascadingProvider.CascadeFloor?.none, ["tool.install.limit", "tool.limit"]),
			(.some(0), ["tool.install.limit", "tool.limit", "limit"]),
			(.some(1), ["tool.install.limit", "tool.limit"]),
			// A floor above the number of base scope components keeps no other scope
			// component
			(.some(2), ["tool.install.limit", "tool.limit"]),
		],
	)
	func `base scope cascade floor counts only base scope components`(
		floor: CascadingProvider.CascadeFloor?,
		expected: [String],
	) throws {
		let recorder = KeyRecordingProvider()
		_ = try CascadingProvider(providers: .init(recorder, baseScope: ["tool"])).value(
			forKey: .init(["install", "limit"], context: floor.map(ConfigKey.Context.baseScopeCascadeFloor) ?? [:]),
			type: .string,
		)
		#expect(recorder.keys == expected)
	}

	@available(Configuration 1.0, *)
	@Test
	func `base scope cascade floor keeps leading base scope components`() throws {
		let recorder = KeyRecordingProvider()
		_ = try CascadingProvider(providers: .init(recorder, baseScope: ["org", "tool"], baseScopeCascadeFloor: 1))
			.value(forKey: ["a", "limit"], type: .string)
		#expect(recorder.keys == ["org.tool.a.limit", "org.tool.limit", "org.limit"])
	}

	@available(Configuration 1.0, *)
	@Test
	func `context base scope cascade floor overrides upstream base scope cascade floor`() throws {
		let recorder = KeyRecordingProvider()
		_ = try CascadingProvider(providers: .init(recorder, baseScope: ["tool"], baseScopeCascadeFloor: 0))
			.value(forKey: .init(["install", "limit"], context: .baseScopeCascadeFloor(.noCascading)), type: .string)
		#expect(recorder.keys == ["tool.install.limit", "tool.limit"])
	}

	@available(Configuration 1.0, *)
	@Test(
		arguments: [
			(CascadingProvider.CascadeFloor?.none, CascadingProvider.CascadeFloor(1)),
			(1, 0),
			(.noCascading, 0),
		],
	)
	func `nonzero cascade floor keeps whole base scope`(
		contextFloor: CascadingProvider.CascadeFloor?,
		upstreamFloor: CascadingProvider.CascadeFloor,
	) throws {
		let recorder = KeyRecordingProvider()
		_ = try CascadingProvider(
			providers: .init(recorder, baseScope: ["tool"], cascadeFloor: upstreamFloor, baseScopeCascadeFloor: 0),
		)
		.value(
			forKey: .init(["install", "limit"], context: contextFloor.map(ConfigKey.Context.cascadeFloor) ?? [:]),
			type: .string,
		)
		#expect(recorder.keys == ["tool.install.limit"])
	}

	@available(Configuration 1.0, *)
	@Test
	func `context cascade floor of 0 applies base scope cascade floor`() throws {
		let recorder = KeyRecordingProvider()
		_ =
			try CascadingProvider(providers: .init(recorder, baseScope: ["tool"], cascadeFloor: 1, baseScopeCascadeFloor: 0))
			.value(forKey: .init(["install", "limit"], context: .cascadeFloor(0)), type: .string)
		#expect(recorder.keys == ["tool.install.limit", "tool.limit", "limit"])
	}

	@available(Configuration 1.0, *)
	@Test
	func `base scope cascade floor ignored without base scope`() throws {
		let recorder = KeyRecordingProvider()
		_ = try CascadingProvider(providers: .init(recorder, cascadeFloor: 1, baseScopeCascadeFloor: 0))
			.value(forKey: ["install", "limit"], type: .string)
		#expect(recorder.keys == ["install.limit"])
	}

	@available(Configuration 1.0, *)
	@Test(
		arguments: [
			([String](), ["pager"], ["pager"]),
			(["git"], ["git.pager"], ["pager"]),
		],
	)
	func `base scope context overrides only nonempty base scopes`(
		baseScope: [String],
		expectedScoped: [String],
		expectedUnscoped: [String],
	) throws {
		let scoped = KeyRecordingProvider()
		let unscoped = KeyRecordingProvider()
		_ = try CascadingProvider(providers: .init(scoped, baseScope: ["tool"]), .init(unscoped))
			.value(forKey: .init(["pager"], context: .baseScope(baseScope)), type: .string)
		#expect(scoped.keys == expectedScoped)
		#expect(unscoped.keys == expectedUnscoped)
	}

	@available(Configuration 1.0, *)
	@Test(
		arguments: [
			(
				ConfigKey.Context.baseScope(["org", "git"]).baseScopeCascadeFloor(1),
				["org.git.a.pager", "org.git.pager", "org.pager"],
			),
			// The example of the documentation of the cascade context functions
			(.cascadeFloor(1).baseScope(["git"]), ["git.a.pager"]),
			// A nonzero cascade floor keeps the whole base scope of the key, whatever
			// its length
			(.cascadeFloor(1).baseScope(["org", "git"]), ["org.git.a.pager"]),
			(.cascadeFloor(1).baseScope([]), ["a.pager"]),
		],
	)
	func `cascade context items combine`(context: ConfigKey.Context, expected: [String]) throws {
		let recorder = KeyRecordingProvider()
		_ = try CascadingProvider(providers: .init(recorder, baseScope: ["tool"]))
			.value(forKey: .init(["a", "pager"], context: context), type: .string)
		#expect(recorder.keys == expected)
	}

	@available(Configuration 1.0, *)
	@Test
	func `cascading value stops at 1st value`() throws {
		let recorder = KeyRecordingProvider()
		let result = try CascadingProvider(
			providers: // swiftformat:disable:next wrap
			.init(InMemoryProvider(values: ["a.setting": "specific"])),
			.init(recorder),
			.init(FailingProvider(failingKey: ["setting"])),
		)
		.value(forKey: ["a", "setting"], type: .string)
		#expect(result.value?.content == "specific")
		#expect(recorder.keys.isEmpty)
	}

	@available(Configuration 1.0, *)
	@Test
	func `type mismatch at more specific key halts cascading`() {
		// InMemoryProvider throws for a value of another type
		let recorder = KeyRecordingProvider()
		#expect(throws: (any Error).self) {
			try CascadingProvider(
				providers: // swiftformat:disable:next wrap
				.init(InMemoryProvider(values: ["a.setting": 1, "setting": "general"])),
				.init(recorder),
			)
			.value(forKey: ["a", "setting"], type: .string)
		}
		#expect(recorder.keys.isEmpty)
	}

	@available(Configuration 1.0, *)
	@Test(
		arguments: [
			(CascadingProvider.CascadeFloor?.none, Optional("1 scope component")),
			(0, "1 scope component"),
			(1, "1 scope component"),
			(2, nil),
			(3, nil),
			(4, nil),
		],
	)
	func `cascade floor limits cascade`(cascadeFloor: CascadingProvider.CascadeFloor?, expected: ConfigContent?) throws {
		// The only value is at a key with 1 scope component, so the lookup finds it
		// unless the floor is above 1
		let provider = CascadingProvider(providers: .init(InMemoryProvider(values: ["a.setting": "1 scope component"])))
		let key =
			AbsoluteConfigKey(["a", "b", "c", "setting"], context: cascadeFloor.map(ConfigKey.Context.cascadeFloor) ?? [:])
		#expect(try provider.value(forKey: key, type: .string).value?.content == expected)
		#expect(try provider.snapshot().value(forKey: key, type: .string).value?.content == expected)
	}

	@available(Configuration 1.0, *)
	@Test
	func `upstream cascade floor limits only its upstream`() throws {
		let provider = CascadingProvider(
			providers: // swiftformat:disable:next wrap
			.init(InMemoryProvider(name: "floored", values: ["setting": "floored"]), cascadeFloor: 1),
			.init(InMemoryProvider(name: "full", values: ["setting": "full"])),
		)
		#expect(try provider.value(forKey: ["a", "setting"], type: .string).value?.content == "full")
	}

	@available(Configuration 1.0, *)
	@Test
	func `context cascade floor overrides upstream cascade floor`() throws {
		let provider =
			CascadingProvider(providers: .init(InMemoryProvider(values: ["setting": "general"]), cascadeFloor: .noCascading))
		let key = AbsoluteConfigKey(["a", "setting"], context: .cascadeFloor(0))
		#expect(try provider.value(forKey: key, type: .string).value?.content == "general")
	}

	@available(Configuration 1.0, *)
	@Test
	func `cascade floor stops at no cascading`() throws {
		let recorder = KeyRecordingProvider()
		_ = try CascadingProvider(providers: .init(recorder, baseScope: ["tool"], cascadeFloor: .noCascading))
			.value(forKey: ["install", "limit"], type: .string)
		#expect(recorder.keys == ["tool.install.limit"])
	}
}
