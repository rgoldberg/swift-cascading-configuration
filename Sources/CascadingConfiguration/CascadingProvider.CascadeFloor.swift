//
// CascadingProvider.CascadeFloor.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

@available(Configuration 1.0, *)
public extension CascadingProvider {
	/// A minimum number of leading scope components kept by a cascade (e.g.,
	/// `1`): a cascade floor does not count base scope components, while a base
	/// scope cascade floor counts only them. `0` keeps none of the scope
	/// components that the floor counts, while ``noCascading`` keeps every one.
	struct CascadeFloor: Hashable, Sendable {
		/// A floor that keeps every scope component that it counts.
		public static let noCascading = Self(validRawValue: .max)

		/// The minimum number of leading scope components kept by a cascade.
		public let rawValue: Int

		private init(validRawValue: Int) {
			rawValue = validRawValue
		}
	}
}

@available(Configuration 1.0, *)
extension CascadingProvider.CascadeFloor: RawRepresentable {
	/// Creates a floor of `rawValue`, or `nil` if `rawValue` is negative, for an
	/// `Int` that is known only at run time.
	public init?(rawValue: Int) {
		guard rawValue >= 0 else {
			return nil
		}
		self.init(validRawValue: rawValue)
	}
}

@available(Configuration 1.0, *)
extension CascadingProvider.CascadeFloor: ExpressibleByIntegerLiteral {
	/// Creates a floor of `value` (e.g., `1`).
	///
	/// - Precondition: `value` is not negative.
	public init(integerLiteral value: Int) {
		precondition(value >= 0, "A cascade floor cannot be negative: \(value)")
		self.init(validRawValue: value)
	}
}

@available(Configuration 1.0, *)
extension CascadingProvider.CascadeFloor: CustomStringConvertible {
	/// The raw value of the floor (e.g., `1`), or `noCascading` for
	/// ``noCascading``.
	public var description: String {
		self == .noCascading ? "noCascading" : "\(rawValue)"
	}
}
