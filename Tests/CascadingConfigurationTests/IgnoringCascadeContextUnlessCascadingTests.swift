//
// IgnoringCascadeContextUnlessCascadingTests.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

import CascadingConfiguration
import Testing

struct IgnoringCascadeContextUnlessCascadingTests { // swiftlint:disable:this type_name
	@available(Configuration 1.0, *)
	@Test
	func `other provider ignores the cascade context`() throws {
		// The in-memory provider only matches a key with the same context, so the
		// cascade context would hide its value
		let provider = InMemoryProvider(values: [.init(["foo"]): "bar"]).ignoringCascadeContextUnlessCascading
		let key = AbsoluteConfigKey(["foo"], context: .cascadeFloor(1))
		#expect(try provider.value(forKey: key, type: .string).value?.content == "bar")
	}

	@available(Configuration 1.0, *)
	@Test
	func `cascading provider keeps the cascade context`() throws {
		// The cascade floor stops the cascade before "setting"
		let provider = CascadingProvider(providers: .init(InMemoryProvider(values: ["setting": "general"])))
			.ignoringCascadeContextUnlessCascading
		let key = AbsoluteConfigKey(["a", "setting"], context: .cascadeFloor(1))
		#expect(try provider.value(forKey: key, type: .string).value == nil)
	}

	@available(Configuration 1.0, *)
	@Test(
		arguments: [
			(false, ConfigContent?.some("general")),
			(true, nil),
		],
	)
	func `provider marked by passing cascade context keeps the cascade context`(
		isPassing: Bool,
		expected: ConfigContent?,
	) throws {
		// Without the cascade floor, the wrapped cascade reaches "setting"
		let wrapped = CascadingProvider(providers: .init(InMemoryProvider(values: ["setting": "general"]))).mapKeys(\.self)
		let provider: any ConfigProvider = isPassing ? wrapped.passingCascadeContext() : wrapped
		let key = AbsoluteConfigKey(["a", "setting"], context: .cascadeFloor(1))
		#expect(
			try provider.ignoringCascadeContextUnlessCascading.value(forKey: key, type: .string).value?.content == expected,
		)
	}

	@available(Configuration 1.0, *)
	@Test
	func `mapping the providers of a reader`() {
		let config = ConfigReader(
			providers: [
				InMemoryProvider(name: "overrides", values: [.init(["a", "other"]): "override"]) as any ConfigProvider,
				CascadingProvider(providers: .init(InMemoryProvider(name: "cascaded", values: ["setting": "general"]))),
			]
				.map(\.ignoringCascadeContextUnlessCascading),
		)
		#expect(config.string(forKey: .init("a.other", context: .cascadeFloor(1))) == "override")
		#expect(config.string(forKey: .init("a.setting", context: .cascadeFloor(1))) == nil)
		#expect(config.string(forKey: "a.setting") == "general")
	}
}
