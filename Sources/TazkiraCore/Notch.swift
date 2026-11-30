import CoreGraphics

/// The camera housing cut into the top of some MacBook screens.
public struct Notch: Equatable, Sendable {
    public var width: CGFloat
    public var height: CGFloat

    public init(width: CGFloat, height: CGFloat) {
        self.width = width
        self.height = height
    }

    /// A stand-in, so notched layouts can be checked on a Mac without one.
    public static let fake = Notch(width: 185, height: 32)
    static let typicalWidth: CGFloat = 185

    /// macOS reports the notch as a top inset, and the menu bar either side of it as two areas.
    public static func measure(screenWidth: CGFloat, topInset: CGFloat,
                               leftArea: CGFloat?, rightArea: CGFloat?, fake: Bool) -> Notch? {
        guard topInset > 0 else { return fake ? .fake : nil }
        let sides = (leftArea ?? 0) + (rightArea ?? 0)
        // Without both side areas the width can't be worked out, so use a typical one.
        let known = leftArea != nil && rightArea != nil && sides > 0 && sides < screenWidth
        return Notch(width: known ? screenWidth - sides : typicalWidth, height: topInset)
    }
}
