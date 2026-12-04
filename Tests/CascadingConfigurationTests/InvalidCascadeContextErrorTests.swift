//
// InvalidCascadeContextErrorTests.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

import CascadingConfiguration
import Testing

struct InvalidCascadeContextErrorTests {
	@available(Configuration 1.0, *)
	@Test
	func description() {
		let error = #expect(throws: CascadingProvider.InvalidCascadeContextError.self) {
			try CascadingProvider(providers: .init(KeyRecordingProvider()))
				.value(
					forKey: .init(
						["setting"],
						context: [
							"environment": "production",
							"cascadingConfiguration.cascadeFloor": -1,
							// A string, unlike the integer that it spells
							"cascadingConfiguration.baseScopeCascadeFloor": "0",
						],
					),
					type: .string,
				)
		}
		#expect(
			error?.description
				==
				#"""
				Invalid cascade context: cascadingConfiguration.baseScopeCascadeFloor="0", \#
				cascadingConfiguration.cascadeFloor=-1
				"""#,
		)
	}
}
