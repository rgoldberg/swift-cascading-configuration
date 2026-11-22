//===----------------------------------------------------------------------===//
//
// This source file is part of the SwiftConfiguration open source project
//
// Copyright (c) 2025 Apple Inc. and the SwiftConfiguration project authors
// Licensed under Apache License v2.0
//
// See LICENSE.txt for license information
// See CONTRIBUTORS.txt for the list of SwiftConfiguration project authors
//
// SPDX-License-Identifier: Apache-2.0
//
//===----------------------------------------------------------------------===//

import Configuration

// Vendored copy of `withProvidersWatchingValue` & `withProvidersWatchingSnapshot` from
// https://github.com/apple/swift-configuration/blob/1.5.0/Sources/Configuration/MultiProvider.swift,
// without their `private` modifiers, with `withProvidersWatchingValue` generalized to
// `withTargetsWatchingValue`, which watches a separate key on each provider

@available(Configuration 1.0, *)
nonisolated(nonsending) func withTargetsWatchingValue<Return: ~Copyable>(
    targets: ArraySlice<(provider: any ConfigProvider, key: AbsoluteConfigKey)>,
    updateSequences: inout [any (AsyncSequence<Result<LookupResult, any Error>, Never> & Sendable)],
    configType: ConfigType,
    body: ([any (AsyncSequence<Result<LookupResult, any Error>, Never> & Sendable)]) async throws -> Return
) async throws -> Return {
    guard let target = targets.first else {
        // Recursion termination, once we've collected all update sequences, execute the body.
        return try await body(updateSequences)
    }
    return try await target.provider.watchValue(forKey: target.key, type: configType) { updates in
        updateSequences.append(updates)
        return try await withTargetsWatchingValue(
            targets: targets.dropFirst(),
            updateSequences: &updateSequences,
            configType: configType,
            body: body
        )
    }
}

@available(Configuration 1.0, *)
nonisolated(nonsending) func withProvidersWatchingSnapshot<Return: ~Copyable>(
    providers: ArraySlice<any ConfigProvider>,
    updateSequences: inout [any (AsyncSequence<any ConfigSnapshot, Never> & Sendable)],
    body: ([any (AsyncSequence<any ConfigSnapshot, Never> & Sendable)]) async throws -> Return
) async throws -> Return {
    guard let provider = providers.first else {
        // Recursion termination, once we've collected all update sequences, execute the body.
        return try await body(updateSequences)
    }
    return try await provider.watchSnapshot { updates in
        updateSequences.append(updates)
        return try await withProvidersWatchingSnapshot(
            providers: providers.dropFirst(),
            updateSequences: &updateSequences,
            body: body
        )
    }
}
