//
//  SafeAreaBanner.swift
//  ContractWriterUser
//
//  Created by Dharmani Apps on 06/01/26.
//

import UIKit
import BRYXBanner

/// `Banner` derives its top content inset from the deprecated `UIApplication.shared.statusBarFrame`
/// in `adjustHeightOffset()`, which is unreliable on scene-based apps and often returns 0 — so the
/// title/subtitle render under the status bar / notch / Dynamic Island.
///
/// `adjustHeightOffset()` runs on every `layoutSubviews()` pass and keeps resetting the same
/// constraint, so correcting it from an overridden `layoutSubviews()` would fight the library's own
/// correction on every pass, causing re-entrant `layoutIfNeeded()` calls and a stack overflow.
///
/// Instead, this swaps the broken constraint out for a correct one exactly once, in
/// `didMoveToSuperview()`. After the swap, the library's own per-pass logic only ever writes a
/// `.constant` on a deactivated constraint — a harmless no-op — so there's nothing left to fight.
final class SafeAreaBanner: Banner {
    private var didApplySafeAreaFix = false

    override func didMoveToSuperview() {
        super.didMoveToSuperview()
        applySafeAreaFixIfNeeded()
    }

    private func applySafeAreaFixIfNeeded() {
        guard !didApplySafeAreaFix else { return }
        guard let backgroundView = subviews.first,
              let contentView = backgroundView.subviews.first else { return }

        // Banner's private `contentTopOffsetConstraint`: contentView.top == backgroundView.top.
        guard let brokenTopConstraint = backgroundView.constraints.first(where: {
            ($0.firstItem as? UIView) === contentView &&
            $0.firstAttribute == .top &&
            ($0.secondItem as? UIView) === backgroundView &&
            $0.secondAttribute == .top
        }) else { return }

        brokenTopConstraint.isActive = false

        let safeTopInset = max(window?.safeAreaInsets.top ?? 0, 20)
        let fixedTopConstraint = contentView.topAnchor.constraint(equalTo: backgroundView.topAnchor, constant: safeTopInset)
        fixedTopConstraint.isActive = true

        didApplySafeAreaFix = true
    }
}
