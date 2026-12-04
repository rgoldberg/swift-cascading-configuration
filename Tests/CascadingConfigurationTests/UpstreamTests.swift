//
// UpstreamTests.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

import CascadingConfiguration
import Testing

struct UpstreamTests {
	// Swift Testing has exit tests only on macOS, Linux, FreeBSD, OpenBSD &
	// Windows (e.g., not on Android or iOS)
	#if os(macOS) || os(Linux) || os(FreeBSD) || os(OpenBSD) || os(Windows)
	@available(Configuration 1.0, *)
	@Test
	func `cascading upstream provider fails`() async {
		await #expect(processExitsWith: .failure) {
			// Avoids the deprecated initializer that warns of a CascadingProvider
			let provider = CascadingProvider(providers: .init(InMemoryProvider(values: [:]))) as any ConfigProvider
			_ = CascadingProvider.Upstream(provider)
		}
	}

	@available(*, deprecated, message: "Calls the deprecated initializer of a CascadingProvider")
	@available(Configuration 1.0, *)
	@Test
	func `deprecated cascading upstream provider fails`() async {
		await #expect(processExitsWith: .failure) {
			_ = CascadingProvider.Upstream(CascadingProvider(providers: .init(InMemoryProvider(values: [:]))))
		}
	}
	#endif
}
