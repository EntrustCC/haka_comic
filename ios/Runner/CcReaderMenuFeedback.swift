import UIKit

/// Ephemeral status, not a modal or a view that participates in reader hit testing.
final class CcReaderMenuFeedbackPresenter {
  private var owner: Int?
  private var badge: UIView?
  private var dismissal: DispatchWorkItem?

  deinit {
    dismissal?.cancel()
    badge?.removeFromSuperview()
  }

  func show(locked: Bool, owner: Int, in view: UIView) {
    remove()
    self.owner = owner

    let text = locked ? "菜单已锁定" : "菜单已解锁"
    let label = UILabel()
    label.text = text
    label.textColor = .white
    let base = UIFont.preferredFont(forTextStyle: .subheadline, compatibleWith: view.traitCollection)
    label.font = base.fontDescriptor.withSymbolicTraits(.traitBold)
      .map { UIFont(descriptor: $0, size: 0) } ?? base
    label.adjustsFontForContentSizeCategory = true
    label.numberOfLines = 0

    let symbol = UIImageView(image: UIImage(systemName: locked ? "lock.fill" : "lock.open",
      withConfiguration: UIImage.SymbolConfiguration(textStyle: .subheadline, scale: .small)))
    symbol.tintColor = .white
    symbol.adjustsImageSizeForAccessibilityContentSizeCategory = true
    symbol.setContentHuggingPriority(.required, for: .horizontal)
    symbol.setContentCompressionResistancePriority(.required, for: .horizontal)

    let badge = UIStackView(arrangedSubviews: [symbol, label])
    badge.alignment = .center
    badge.spacing = 8
    badge.isLayoutMarginsRelativeArrangement = true
    badge.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 9, leading: 14, bottom: 9, trailing: 14)
    // An opaque neutral surface stays readable over both bright and dark artwork.
    badge.backgroundColor = UIColor(white: 0.10, alpha: 1)
    badge.layer.cornerCurve = .continuous
    badge.layer.cornerRadius = 14
    badge.layer.borderColor = UIColor(white: 1, alpha: 0.18).cgColor
    badge.layer.borderWidth = 1 / max(view.traitCollection.displayScale, 1)
    badge.isUserInteractionEnabled = false
    badge.accessibilityElementsHidden = true
    badge.accessibilityIdentifier = "reader.menuFeedback"
    badge.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(badge)
    self.badge = badge
    let safe = view.safeAreaLayoutGuide
    NSLayoutConstraint.activate([
      badge.centerXAnchor.constraint(equalTo: safe.centerXAnchor),
      badge.leadingAnchor.constraint(greaterThanOrEqualTo: safe.leadingAnchor, constant: 20),
      badge.trailingAnchor.constraint(lessThanOrEqualTo: safe.trailingAnchor, constant: -20),
      badge.widthAnchor.constraint(lessThanOrEqualToConstant: 360),
      badge.topAnchor.constraint(greaterThanOrEqualTo: safe.topAnchor, constant: 12),
      badge.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -20),
    ])

    let reduced = UIAccessibility.isReduceMotionEnabled
    if !reduced {
      badge.alpha = 0
      UIView.animate(withDuration: 0.12, delay: 0, options: [.allowUserInteraction]) { badge.alpha = 1 }
    }
    if UIAccessibility.isVoiceOverRunning {
      UIAccessibility.post(notification: .announcement, argument: text)
    }

    let task = DispatchWorkItem { [weak self, weak badge] in
      guard let self, let badge, self.badge === badge else { return }
      if reduced {
        self.remove()
      } else {
        UIView.animate(withDuration: 0.16, delay: 0,
          options: [.allowUserInteraction, .beginFromCurrentState],
          animations: { badge.alpha = 0 },
          completion: { [weak self, weak badge] _ in
            if let self, let badge, self.badge === badge { self.remove() }
          })
      }
    }
    dismissal = task
    let accessibility = UIAccessibility.isVoiceOverRunning || view.traitCollection.preferredContentSizeCategory.isAccessibilityCategory
    DispatchQueue.main.asyncAfter(deadline: .now() + (accessibility ? 2.8 : 1.65), execute: task)
  }

  func hide(owner: Int) {
    if self.owner == owner { remove() }
  }

  private func remove() {
    dismissal?.cancel()
    dismissal = nil
    badge?.removeFromSuperview()
    badge = nil
    owner = nil
  }
}
