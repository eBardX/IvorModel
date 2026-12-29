// © 2026 John Gary Pusey (see LICENSE.md)

private import IvorTiming
private import XestiMarkov

extension Template {

    // MARK: Public Instance Methods

    /// Returns a new template without this one’s rare transitions, so that generation follows its
    /// sources’ habits rather than their one-off moments.
    ///
    /// Every transition seen fewer than `minimumCount` times is removed, at `lowestOrder` and
    /// above, from each of the template’s chains. Transitions at order 0 are always kept, and
    /// with a `lowestOrder` of 1, so are those from the beginning of a sequence or to its end, of
    /// which a template learned from one part may have only one each.
    ///
    /// At higher orders, pruning can leave a context with nowhere to go. Generation stops there
    /// unless it backs off (see ``GenerationOptions/backsOff``) or can’t stop where the source
    /// ends (see ``GenerationOptions/stopsAtEnd``).
    ///
    /// Variants are counted too: a template that learned a transposed copy of intervals or
    /// durations may have seen everything at least twice. Use
    /// ``pruningPreview(minimumCount:lowestOrder:)`` to see what would go.
    ///
    /// This template is unchanged, and may be locked. The new one records the pruning in its
    /// model’s ``Model/derivations``; its vocabulary, recipe, sources and setting are this
    /// template’s.
    ///
    /// - Parameter minimumCount:   The fewest times a transition must have been seen to be kept: 2
    ///                             or more. Defaults to 2.
    /// - Parameter lowestOrder:    The lowest order to prune: 1 or more. Defaults to 2, so that
    ///                             every state can still be left.
    /// - Parameter name:           The display name of the new template. Its whitespace is
    ///                             normalized to a single line.
    ///
    /// - Returns:  A new ``Template``, with a new ID.
    ///
    /// - Throws:   ``Template/Error/invalidPruning`` if `minimumCount` or `lowestOrder` is too
    ///             low.
    public func pruning(minimumCount: Int = 2,
                        lowestOrder: Int = 2,
                        name: String) throws(Error) -> Self {
        let rule = try PruningRule(minimumCount: minimumCount,
                                   lowestOrder: lowestOrder)

        return try derived(name: name,
                           by: Pruner(rule: rule,
                                      sourceCount: sources.count))
    }

    /// Returns how many transitions ``pruning(minimumCount:lowestOrder:name:)`` would remove and
    /// keep, without pruning.
    ///
    /// - Parameter minimumCount:   The fewest times a transition must have been seen to be kept: 2
    ///                             or more. Defaults to 2.
    /// - Parameter lowestOrder:    The lowest order to prune: 1 or more. Defaults to 2.
    ///
    /// - Returns:  The counts at each order.
    ///
    /// - Throws:   ``Template/Error/invalidPruning`` if `minimumCount` or `lowestOrder` is too
    ///             low.
    public func pruningPreview(minimumCount: Int = 2,
                               lowestOrder: Int = 2) throws(Error) -> PruningPreview {
        try accept(PreviewVisitor(rule: PruningRule(minimumCount: minimumCount,
                                                    lowestOrder: lowestOrder)))
    }

    // MARK: Private Nested Types

    private struct PreviewVisitor: ContentVisitor {
        fileprivate let rule: PruningRule

        //
        // Called only through its protocol, which swiftformat can’t see.
        //
        // swiftformat:disable:next unusedPrivateDeclarations
        fileprivate func visit<TimeType>(_ model: Model<TimeType, some Any>) -> PruningPreview where TimeType.DurationType: TemplateDuration {
            var counts: [Int: (kept: Int, pruned: Int)] = [:]

            for role in model.chains.roles {
                model.chains.chain(for: role)?.forEach { transition in
                    if rule.keeps(transition) {
                        counts[transition.source.order, default: (0, 0)].kept += 1
                    } else {
                        counts[transition.source.order, default: (0, 0)].pruned += 1
                    }
                }
            }

            return PruningPreview(orderCounts: counts
                .sorted { $0.key < $1.key }
                .map { PruningPreview.OrderCount(keptCount: $1.kept, order: $0, prunedCount: $1.pruned) })
        }
    }

    private struct Pruner: ModelTransformer {
        fileprivate let rule: PruningRule
        fileprivate let sourceCount: Int

        //
        // Called only through its protocol, which swiftformat can’t see.
        //
        // swiftformat:disable:next unusedPrivateDeclarations
        fileprivate func transform<T, P>(_ model: Model<T, P>) -> Model<T, P> where T.DurationType: TemplateDuration {
            let chains = model.chains.mapped { $1.filtered { rule.keeps($0) } }
            let derivation = Model<T, P>.Derivation(kind: .pruned(minimumCount: rule.minimumCount,
                                                                  lowestOrder: rule.lowestOrder),
                                                    transitionCount: model.chains.transitionCount - chains.transitionCount,
                                                    sourceCount: sourceCount)

            return Model(chains: chains,
                         vocabulary: model.vocabulary,
                         derivations: model.derivations + [derivation])
        }
    }
}
