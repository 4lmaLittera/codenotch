import Foundation

/// Which side of the Mac's own notch a provider's ring is drawn on, once the
/// notch is merged into the hardware cutout.
///
/// Absent from `Preferences.notchSides` means "with the others": the ring stays
/// on the side the notch was put down on. Only a provider set to the *other*
/// side moves across the cutout.
enum NotchSide: String, CaseIterable, Identifiable {
    case left
    case right

    var id: String { rawValue }

    var title: String {
        switch self {
        case .left:  return L10n.t("Left of the notch")
        case .right: return L10n.t("Right of the notch")
        }
    }
}

/// The icon size beside the Mac's own notch, as a multiple of the ring the
/// cutout's depth allows.
enum NotchIconScale {
    static let range: ClosedRange<Double> = 0.6...1.5
    static let defaultValue: Double = 1
}
