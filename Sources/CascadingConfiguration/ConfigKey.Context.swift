//
// ConfigKey.Context.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

import Configuration

@available(Configuration 1.0, *)
public extension ConfigKey {
	/// A key context, which maps the name of each of its context items to the
	/// item's value.
	typealias Context = [String: ConfigContextValue]
}
