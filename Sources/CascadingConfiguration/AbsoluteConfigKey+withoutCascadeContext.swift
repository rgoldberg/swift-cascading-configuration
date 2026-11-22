//
// AbsoluteConfigKey+withoutCascadeContext.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

import Configuration

@available(Configuration 1.0, *)
extension AbsoluteConfigKey {
	/// This key, without the cascade context in its context.
	var withoutCascadeContext: Self {
		.init(components, context: context.withoutCascadeContext)
	}
}
