//
// CascadingLookup.swift
// swift-cascading-configuration
//
// Copyright © 2026 Ross Goldberg
// SPDX-License-Identifier: MIT
//

import Configuration

/// 1 key that a cascading lookup asks 1 upstream provider for: the index of the
/// upstream provider & the key, including the base scope of the upstream
/// provider, without the cascade context.
@available(Configuration 1.0, *)
typealias CascadingLookup = (upstreamIndex: Int, key: AbsoluteConfigKey)

/// Returns every key that a cascading lookup of `key` tries, from the most
/// specific step to the least & in precedence order within each step.
///
/// Each step removes 1 more scope component from the key of every upstream
/// provider, and an upstream provider tries no key that has fewer scope
/// components than its own floor, so an upstream provider whose key has more
/// scope components than that of another continues cascading after the other
/// stops (e.g., for `pager`, with base scope cascade floor `0` & base scopes
/// `["tool"]` & `["org", "tool"]`: `tool.pager`, `org.tool.pager`, `pager`,
/// `org.pager`, then `pager`).
///
/// - Parameters:
///   - key: The requested key, whose context may hold the cascade context.
///   - upstreams: The upstream providers, in precedence order.
/// - Returns: Every key to try, each with the index of its upstream provider.
/// - Throws: An error that holds the invalid context items, if the context of
///   `key` holds an invalid cascade context.
@available(Configuration 1.0, *)
func cascadingLookups(
	forKey key: AbsoluteConfigKey,
	upstreams: [CascadingProvider.Upstream],
) throws(CascadingProvider.InvalidCascadeContextError) -> [CascadingLookup] {
	let cascadeContext = try CascadingProvider.CascadeContext(keyContext: key.context)
	let context = key.context.withoutCascadeContext
	// The last component (none for an empty key), which the cascade never removes
	let name = key.components.suffix(1)
	let scope = key.components.dropLast()
	let plans = upstreams.map { upstream in
		let baseScope = upstream.baseScope.isEmpty ? [] : cascadeContext.baseScope ?? upstream.baseScope
		let cascadeFloor = (cascadeContext.cascadeFloor ?? upstream.cascadeFloor).rawValue
		// The cascade removes a base scope only after every other scope component,
		// so a base scope cascade floor applies only if no other scope component
		// must be kept
		return (
			scope: baseScope + scope,
			floor: cascadeFloor > 0
				? baseScope.count + min(cascadeFloor, scope.count)
				: min((cascadeContext.baseScopeCascadeFloor ?? upstream.baseScopeCascadeFloor).rawValue, baseScope.count),
		)
	}
	return (0...(plans.lazy.map { $0.scope.count - $0.floor }.max() ?? 0))
		.flatMap { step in
			plans.enumerated()
				.compactMap { upstreamIndex, plan in
					let depth = plan.scope.count - step
					return depth >= plan.floor
						? (
							upstreamIndex: upstreamIndex,
							key: .init(.init(plan.scope.prefix(depth)) + name, context: context),
						)
						: nil
				}
		}
}

/// Resolves a value by trying each lookup, in order, until one finds a value.
///
/// - Parameters:
///   - lookups: The lookups to try, in order. Must not be empty.
///   - lookUp: A closure that runs a lookup.
/// - Returns: The 1st lookup result that has a value, or the result of the 1st
///   lookup if no lookup finds a value.
/// - Throws: The 1st error thrown by the closure.
@available(Configuration 1.0, *)
func cascadingValue<LookUpError: Error>(
	of lookups: [CascadingLookup],
	lookUp: (_ lookup: CascadingLookup) throws(LookUpError) -> LookupResult,
) throws(LookUpError) -> LookupResult {
	var lookups = lookups[...]
	// There is at least 1 upstream provider, and each one is asked for at least 1
	// key
	let firstResult = try lookUp(lookups.removeFirst())
	var result = firstResult
	while result.value == nil, let lookup = lookups.popFirst() {
		result = try lookUp(lookup)
	}
	return result.value == nil ? firstResult : result
}

/// Resolves a value by trying each asynchronous lookup, in order, until one
/// finds a value.
///
/// - Parameters:
///   - lookups: The lookups to try, in order. Must not be empty.
///   - lookUp: A closure that runs a lookup.
/// - Returns: The 1st lookup result that has a value, or the result of the 1st
///   lookup if no lookup finds a value.
/// - Throws: The 1st error thrown by the closure.
@available(Configuration 1.0, *)
func cascadingValue<LookUpError: Error>(
	of lookups: [CascadingLookup],
	lookUp: (_ lookup: CascadingLookup) async throws(LookUpError) -> LookupResult,
) async throws(LookUpError) -> LookupResult {
	var lookups = lookups[...]
	// There is at least 1 upstream provider, and each one is asked for at least 1
	// key
	let firstResult = try await lookUp(lookups.removeFirst())
	var result = firstResult
	while result.value == nil, let lookup = lookups.popFirst() {
		result = try await lookUp(lookup)
	}
	return result.value == nil ? firstResult : result
}
