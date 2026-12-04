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

@available(Configuration 1.0, *)
extension CascadingProvider.InvalidCascadeContextError: CustomStringConvertible {
	/// A message that names each invalid context item & its value (quoted iff it
	/// is a string), sorted by name, e.g.:
	///
	/// ```text
	/// Invalid cascade context: cascadingConfiguration.baseScope.0="git", cascadingConfiguration.cascadeFloor=-1
	/// ```
	public var description: String {
		"""
		Invalid cascade context: \(
			context.sorted { $0.key < $1.key }
				.map { key, value in
					let valueDescription = if case let .string(string) = value {
						String(reflecting: string)
					} else {
						value.description
					}
					return "\(key)=\(valueDescription)"
				}
				.joined(separator: ", ")
		)
		"""
	}
}
