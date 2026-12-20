import AppKit
import QuartzCore

/// Borderless panel that can still receive clicks on its buttons.
private final class KeyablePanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

/// A frosted-glass card with a draining gradient ring that counts down, then fades away.
final class CountdownWindow {
    var onFinish: (() -> Void)?

    private let total: Int
    private var secondsLeft: Int
    private var timer: Timer?
    private var finished = false

    private let panel: KeyablePanel
    private let numberLabel = NSTextField(labelWithString: "")
    private let titleLabel = NSTextField(labelWithString: "Look out of the window")
    private let subtitleLabel = NSTextField(labelWithString: "Find the farthest thing you can see")
    private let ringView = RingView()
    private let skipButton = NSButton(title: "Skip", target: nil, action: nil)

    init(seconds: Int) {
        total = seconds
        secondsLeft = seconds

        let size = NSSize(width: 300, height: 360)
        panel = KeyablePanel(contentRect: NSRect(origin: .zero, size: size),
                             styleMask: [.borderless, .nonactivatingPanel],
                             backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isReleasedWhenClosed = false

        buildContent(size: size)
    }

    // MARK: - Layout

    private func buildContent(size: NSSize) {
        let card = NSVisualEffectView(frame: NSRect(origin: .zero, size: size))
        card.material = .hudWindow
        card.blendingMode = .behindWindow
        card.state = .active
        card.wantsLayer = true
        card.layer?.cornerRadius = 30
        card.layer?.cornerCurve = .continuous
        card.layer?.masksToBounds = true
        card.layer?.borderWidth = 0.5
        card.layer?.borderColor = NSColor.white.withAlphaComponent(0.15).cgColor
        panel.contentView = card

        // Soft sky-coloured glow at the top of the card.
        let glow = NSView(frame: card.bounds)
        glow.wantsLayer = true
        let gradient = CAGradientLayer()
        gradient.frame = card.bounds
        gradient.colors = [
            NSColor.systemTeal.withAlphaComponent(0.22).cgColor,
            NSColor.systemBlue.withAlphaComponent(0.0).cgColor,
        ]
        gradient.startPoint = CGPoint(x: 0.5, y: 1)
        gradient.endPoint = CGPoint(x: 0.5, y: 0.35)
        glow.layer?.addSublayer(gradient)
        glow.autoresizingMask = [.width, .height]
        card.addSubview(glow)

        ringView.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(ringView)

        numberLabel.font = .monospacedDigitSystemFont(ofSize: 64, weight: .light)
        numberLabel.textColor = .labelColor
        numberLabel.alignment = .center
        numberLabel.stringValue = "\(secondsLeft)"
        numberLabel.wantsLayer = true
        numberLabel.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(numberLabel)

        let secLabel = NSTextField(labelWithString: "SECONDS")
        secLabel.font = .systemFont(ofSize: 10, weight: .semibold)
        secLabel.textColor = .tertiaryLabelColor
        secLabel.attributedStringValue = NSAttributedString(
            string: "SECONDS",
            attributes: [.kern: 2.0, .font: secLabel.font!, .foregroundColor: NSColor.tertiaryLabelColor])
        secLabel.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(secLabel)

        titleLabel.font = .systemFont(ofSize: 18, weight: .semibold)
        titleLabel.textColor = .labelColor
        titleLabel.alignment = .center

        subtitleLabel.font = .systemFont(ofSize: 13, weight: .regular)
        subtitleLabel.textColor = .secondaryLabelColor
        subtitleLabel.alignment = .center

        let text = NSStackView(views: [titleLabel, subtitleLabel])
        text.orientation = .vertical
        text.spacing = 4
        text.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(text)

        skipButton.bezelStyle = .inline
        skipButton.isBordered = false
        skipButton.attributedTitle = NSAttributedString(
            string: "Skip",
            attributes: [.font: NSFont.systemFont(ofSize: 12, weight: .medium),
                         .foregroundColor: NSColor.tertiaryLabelColor])
        skipButton.target = self
        skipButton.action = #selector(skip)
        skipButton.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(skipButton)

        NSLayoutConstraint.activate([
            ringView.centerXAnchor.constraint(equalTo: card.centerXAnchor),
            ringView.topAnchor.constraint(equalTo: card.topAnchor, constant: 40),
            ringView.widthAnchor.constraint(equalToConstant: 170),
            ringView.heightAnchor.constraint(equalToConstant: 170),

            numberLabel.centerXAnchor.constraint(equalTo: ringView.centerXAnchor),
            numberLabel.centerYAnchor.constraint(equalTo: ringView.centerYAnchor, constant: -6),

            secLabel.centerXAnchor.constraint(equalTo: ringView.centerXAnchor),
            secLabel.topAnchor.constraint(equalTo: numberLabel.bottomAnchor, constant: -4),

            text.centerXAnchor.constraint(equalTo: card.centerXAnchor),
            text.topAnchor.constraint(equalTo: ringView.bottomAnchor, constant: 28),

            skipButton.centerXAnchor.constraint(equalTo: card.centerXAnchor),
            skipButton.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -18),
        ])
    }

    // MARK: - Lifecycle

    func present() {
        panel.center()
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        panel.contentView?.layoutSubtreeIfNeeded()
        panel.invalidateShadow()

        // Fade + gentle rise in.
        var frame = panel.frame
        let target = frame
        frame.origin.y -= 12
        panel.setFrame(frame, display: false)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.35
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
            panel.animator().setFrame(target, display: true)
        }

        ringView.startDraining(duration: TimeInterval(total))

        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    private func tick() {
        secondsLeft -= 1
        if secondsLeft <= 0 {
            complete()
        } else {
            setNumber("\(secondsLeft)")
        }
    }

    private func setNumber(_ value: String) {
        numberLabel.stringValue = value
    }

    /// Finished the full 20 seconds: show a short "well done" and fade out.
    private func complete() {
        timer?.invalidate()
        timer = nil
        ringView.showComplete()
        setNumber("✓")
        titleLabel.stringValue = "Nice, eyes rested"
        subtitleLabel.stringValue = "See you in 20 minutes"
        skipButton.isHidden = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { [weak self] in
            self?.dismiss()
        }
    }

    @objc private func skip() {
        dismiss()
    }

    func dismiss() {
        guard !finished else { return }
        finished = true
        timer?.invalidate()
        timer = nil
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.3
            ctx.timingFunction = CAMediaTimingFunction(name: .easeIn)
            panel.animator().alphaValue = 0
        }, completionHandler: { [self] in
            panel.close()
            onFinish?()
        })
    }
}

/// Circular progress ring with a teal→blue gradient that drains smoothly.
private final class RingView: NSView {
    private let track = CAShapeLayer()
    private let progress = CAShapeLayer()
    private let gradient = CAGradientLayer()
    private let lineWidth: CGFloat = 8

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true

        track.fillColor = nil
        track.strokeColor = NSColor.labelColor.withAlphaComponent(0.08).cgColor
        track.lineWidth = lineWidth
        layer?.addSublayer(track)

        progress.fillColor = nil
        progress.strokeColor = NSColor.black.cgColor
        progress.lineWidth = lineWidth
        progress.lineCap = .round

        gradient.type = .conic
        gradient.startPoint = CGPoint(x: 0.5, y: 0.5)
        gradient.endPoint = CGPoint(x: 0.5, y: 1)
        gradient.colors = [
            NSColor.systemTeal.cgColor,
            NSColor.systemBlue.cgColor,
            NSColor.systemIndigo.cgColor,
            NSColor.systemTeal.cgColor,
        ]
        gradient.mask = progress
        layer?.addSublayer(gradient)

        // Subtle glow under the ring.
        gradient.shadowColor = NSColor.systemTeal.cgColor
        gradient.shadowOpacity = 0.5
        gradient.shadowRadius = 8
        gradient.shadowOffset = .zero
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layout() {
        super.layout()
        let inset = lineWidth / 2 + 2
        let rect = bounds.insetBy(dx: inset, dy: inset)
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let path = CGMutablePath()
        // Start at 12 o'clock and go clockwise.
        path.addArc(center: center, radius: rect.width / 2,
                    startAngle: .pi / 2, endAngle: .pi / 2 - 2 * .pi, clockwise: true)
        track.frame = bounds
        track.path = path
        gradient.frame = bounds
        progress.frame = bounds
        progress.path = path
    }

    func startDraining(duration: TimeInterval) {
        let anim = CABasicAnimation(keyPath: "strokeEnd")
        anim.fromValue = 1
        anim.toValue = 0
        anim.duration = duration
        anim.timingFunction = CAMediaTimingFunction(name: .linear)
        progress.strokeEnd = 0
        progress.add(anim, forKey: "drain")
    }

    func showComplete() {
        progress.removeAllAnimations()
        CATransaction.begin()
        CATransaction.setAnimationDuration(0.4)
        progress.strokeEnd = 1
        gradient.colors = [NSColor.systemGreen.cgColor, NSColor.systemMint.cgColor, NSColor.systemGreen.cgColor]
        gradient.shadowColor = NSColor.systemGreen.cgColor
        CATransaction.commit()
    }
}
