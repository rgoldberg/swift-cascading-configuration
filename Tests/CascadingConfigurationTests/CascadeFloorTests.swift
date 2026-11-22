//
// CascadeFloorTests.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

import CascadingConfiguration
import Testing

struct CascadeFloorTests {
	@available(Configuration 1.0, *)
	@Test
	func `raw value`() {
		#expect(CascadingProvider.CascadeFloor(rawValue: 0) == 0)
		#expect(CascadingProvider.CascadeFloor(rawValue: 1) == 1)
		#expect(CascadingProvider.CascadeFloor(rawValue: -1) == nil)
		#expect(CascadingProvider.CascadeFloor(rawValue: .max) == .noCascading)
		#expect(CascadingProvider.CascadeFloor.noCascading.rawValue == .max)
	}

	@available(Configuration 1.0, *)
	@Test
	func description() {
		#expect(CascadingProvider.CascadeFloor(1).description == "1")
		#expect(CascadingProvider.CascadeFloor.noCascading.description == "noCascading")
	}

	// Swift Testing has exit tests only on macOS, Linux, FreeBSD, OpenBSD &
	// Windows (e.g., not on Android or iOS)
	#if os(macOS) || os(Linux) || os(FreeBSD) || os(OpenBSD) || os(Windows)
	@available(Configuration 1.0, *)
	@Test
	func `negative literal fails`() async {
		await #expect(processExitsWith: .failure) { _ = CascadingProvider.CascadeFloor(integerLiteral: -1) }
	}
	#endif
}
