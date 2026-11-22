//
// CascadingProvider.InvalidCascadeContextError.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

public import Configuration

@available(Configuration 1.0, *)
public extension CascadingProvider {
	/// An error that a lookup of a ``CascadingProvider`` throws if the context of
	/// its key holds context items of the cascade context that are invalid (e.g.,
	/// base scope context items that claim more components than they hold).
	struct InvalidCascadeContextError: Error {
		/// The invalid context items of the cascade context.
		public let context: ConfigKey.Context
	}
}
