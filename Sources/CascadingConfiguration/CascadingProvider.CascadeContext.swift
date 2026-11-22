//
// CascadingProvider.CascadeContext.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

public import Configuration

/// The name of the key context item that holds a key's cascade floor.
///
/// The cascade floor is an integer: the minimum number of scope components, not
/// counting base scope components, kept by a key tried by a cascading lookup.
/// It overrides the cascade floor of every upstream provider. A cascading
/// lookup throws if the value of this context item is not a nonnegative
/// integer.
let cascadeFloorContextKey = "cascadingConfiguration.cascadeFloor"

/// The name of the key context item that holds a key's base scope cascade
/// floor.
///
/// The base scope cascade floor is an integer: the minimum number of base scope
/// components kept by a key tried by a cascading lookup, if its cascade floor
/// is `0`. It overrides the base scope cascade floor of every upstream provider
/// whose base scope is not empty. A cascading lookup throws if the value of
/// this context item is not a nonnegative integer.
let baseScopeCascadeFloorContextKey = "cascadingConfiguration.baseScopeCascadeFloor"

/// The prefix of the names of the key context items that hold a key's base
/// scope.
///
/// A context value cannot be an array, so `baseScope(_:)` stores the base scope
/// as indexed context items (e.g., `cascadingConfiguration.baseScope.count`,
/// `cascadingConfiguration.baseScope.0` &
/// `cascadingConfiguration.baseScope.1`). A cascading lookup throws if these
/// context items do not form a base scope.
let baseScopeContextKeyPrefix = "cascadingConfiguration.baseScope"

@available(Configuration 1.0, *)
extension CascadingProvider {
	/// The context items of a key context that configure a cascade.
	struct CascadeContext {
		/// The cascade floor that overrides that of every upstream provider, if
		/// any.
		var cascadeFloor: CascadeFloor?

		/// The base scope cascade floor that overrides that of every upstream
		/// provider whose base scope is not empty, if any.
		var baseScopeCascadeFloor: CascadeFloor?

		/// The base scope that overrides that of every upstream provider whose base
		/// scope is not empty; `[]` removes every base scope, while `nil` leaves
		/// base scopes unchanged.
		var baseScope: [String]? // swiftlint:disable:this discouraged_optional_collection
	}
}

@available(Configuration 1.0, *)
extension CascadingProvider.CascadeContext {
	/// Creates a cascade context held by a key context.
	///
	/// - Parameter keyContext: The key context.
	/// - Throws: An error that holds every invalid context item of the cascade
	///   context: each floor context item whose value is not a nonnegative
	///   integer, and the base scope context items, if they do not form a base
	///   scope.
	init(keyContext: ConfigKey.Context) throws(CascadingProvider.InvalidCascadeContextError) {
		let baseScopePrefix = "\(baseScopeContextKeyPrefix)."
		let baseScopeContext = keyContext.filter { $0.key.hasPrefix(baseScopePrefix) }
		// `baseScopeContext` holds the count & each component. If the count is not
		// less than `baseScopeContext.count`, at least 1 component is missing.
		// `baseScopeContext` may contain extra components; a merge of 2 contexts
		// (e.g., by `ConfigReader.scoped(to:)`) keeps each component of the older
		// base scope beyond the newer one's count
		let count = if
			case let .int(count) = baseScopeContext["\(baseScopePrefix)count"],
			(0..<baseScopeContext.count).contains(count)
		{
			count
		} else {
			Int?.none
		}
		let components = (0..<(count ?? 0)).compactMap { index in
			if case let .string(component) = baseScopeContext["\(baseScopePrefix)\(index)"] {
				component
			} else {
				nil
			}
		}
		let invalidContext = keyContext
			.filter { key, value in
				[cascadeFloorContextKey, baseScopeCascadeFloorContextKey].contains(key)
					&& CascadingProvider.CascadeFloor(contextValue: value) == nil
			}
			.merging(baseScopeContext.isEmpty || components.count == count ? [:] : baseScopeContext) { $1 }
		guard invalidContext.isEmpty else {
			throw .init(context: invalidContext)
		}
		self.init(
			cascadeFloor: .init(contextValue: keyContext[cascadeFloorContextKey]),
			baseScopeCascadeFloor: .init(contextValue: keyContext[baseScopeCascadeFloorContextKey]),
			baseScope: baseScopeContext.isEmpty ? nil : components,
		)
	}
}

@available(Configuration 1.0, *)
extension CascadingProvider.CascadeFloor {
	/// The floor of a key context value, or `nil` if the value is not a
	/// nonnegative integer.
	init?(contextValue: ConfigContextValue?) {
		guard case let .int(rawValue) = contextValue else {
			return nil
		}
		self.init(rawValue: rawValue)
	}
}

/// The functions that set the cascade context (which only ``CascadingProvider``
/// reads) of a key context.
///
/// Each static function creates a key context that holds only its context
/// items, while each instance method returns a copy of a key context, with its
/// context items replacing any that the context holds, so that calls chain:
///
/// ```swift
/// // Looks up only GIT_A_PAGER in an environment provider whose base scope is ["tool"]
/// let pager = config.string(forKey: .init("a.pager", context: .cascadeFloor(1).baseScope(["git"])))
/// ```
@available(Configuration 1.0, *)
public extension ConfigKey.Context {
	/// Returns a key context whose cascade floor overrides that of every upstream
	/// provider of a ``CascadingProvider``.
	///
	/// ```swift
	/// // Tries "a.b.setting", then "a.setting"
	/// let setting = config.string(forKey: .init("a.b.setting", context: .cascadeFloor(1)))
	/// ```
	///
	/// - Parameter floor: The minimum number of scope components, not counting
	///   base scope components, kept by a key tried by a cascade.
	/// - Returns: A key context that holds only `floor`.
	static func cascadeFloor(_ floor: CascadingProvider.CascadeFloor) -> Self {
		.init().cascadeFloor(floor)
	}

	/// Returns a key context whose base scope cascade floor overrides that of
	/// every upstream provider of a ``CascadingProvider`` whose base scope is not
	/// empty.
	///
	/// ```swift
	/// // Tries TOOL_PAGER, then PAGER, in an environment provider whose base scope is ["tool"]
	/// let pager = config.string(forKey: .init("pager", context: .baseScopeCascadeFloor(0)))
	/// ```
	///
	/// - Parameter floor: The minimum number of base scope components kept by a
	///   key tried by a cascade, if its cascade floor is `0`.
	/// - Returns: A key context that holds only `floor`.
	static func baseScopeCascadeFloor(_ floor: CascadingProvider.CascadeFloor) -> Self {
		.init().baseScopeCascadeFloor(floor)
	}

	/// Returns a key context whose base scope overrides that of upstream
	/// providers of a ``CascadingProvider``.
	///
	/// An empty base scope removes the base scope of every upstream provider,
	/// while any other base scope replaces each base scope that is not empty:
	///
	/// ```swift
	/// // Looks up only PAGER, even in an environment provider whose base scope is ["tool"]
	/// let pager = config.string(forKey: .init("pager", context: .baseScope([])))
	/// ```
	///
	/// - Parameter baseScope: The base scope of the key.
	/// - Returns: A key context that holds only `baseScope`.
	static func baseScope(_ baseScope: [String]) -> Self {
		.init().baseScope(baseScope)
	}

	/// Returns this key context with a cascade floor that overrides that of every
	/// upstream provider of a ``CascadingProvider``.
	///
	/// - Parameter floor: The minimum number of scope components, not counting
	///   base scope components, kept by a key tried by a cascade.
	/// - Returns: This key context, with `floor` replacing any cascade floor.
	func cascadeFloor(_ floor: CascadingProvider.CascadeFloor) -> Self {
		merging([cascadeFloorContextKey: .int(floor.rawValue)]) { $1 }
	}

	/// Returns this key context with a base scope cascade floor that overrides
	/// that of every upstream provider of a ``CascadingProvider`` whose base
	/// scope is not empty.
	///
	/// - Parameter floor: The minimum number of base scope components kept by a
	///   key tried by a cascade, if its cascade floor is `0`.
	/// - Returns: This key context, with `floor` replacing any base scope cascade
	///   floor.
	func baseScopeCascadeFloor(_ floor: CascadingProvider.CascadeFloor) -> Self {
		merging([baseScopeCascadeFloorContextKey: .int(floor.rawValue)]) { $1 }
	}

	/// Returns this key context with a base scope that overrides that of upstream
	/// providers of a ``CascadingProvider``.
	///
	/// An empty base scope removes the base scope of every upstream provider,
	/// while any other base scope replaces each base scope that is not empty.
	///
	/// - Parameter baseScope: The base scope of the key.
	/// - Returns: This key context, with `baseScope` replacing any base scope.
	func baseScope(_ baseScope: [String]) -> Self {
		let prefix = "\(baseScopeContextKeyPrefix)."
		return baseScope.enumerated()
			.reduce(into: filter { !$0.key.hasPrefix(prefix) }) { context, element in
				context["\(prefix)\(element.offset)"] = .string(element.element)
			}
			.merging(["\(prefix)count": .int(baseScope.count)]) { $1 }
	}
}

@available(Configuration 1.0, *)
extension ConfigKey.Context {
	/// This key context, without the context items of the cascade context.
	var withoutCascadeContext: Self {
		let baseScopePrefix = "\(baseScopeContextKeyPrefix)."
		return filter { key, _ in
			key != cascadeFloorContextKey && key != baseScopeCascadeFloorContextKey && !key.hasPrefix(baseScopePrefix)
		}
	}
}
