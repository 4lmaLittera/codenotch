import Foundation

/// How the notch folds away when merged with the MacBook's hardware notch.
///
/// The default is the original behaviour: the bar shrinks vertically toward the
/// bezel and its contents slide up under it. The alternative slides each wing
/// horizontally into the hardware notch — the left wing retracts rightward, the
/// right wing retracts leftward — with no vertical movement and no fade. This
/// reads as the notch simply disappearing behind the Mac's own cutout.
enum NotchFoldAnimation: String, CaseIterable, Identifiable {
    /// The original fold: vertical shrink toward the bezel, contents slide up.
    case `default`

    /// Each wing slides horizontally into the hardware notch.
    /// Left wing moves right, right wing moves left. No vertical movement.
    /// No fade — the shape itself clips the contents as it closes.
    case slideIntoHardwareNotch

    var id: String { rawValue }

    var title: String {
        switch self {
        case .default:                return L10n.t("Default (vertical)")
        case .slideIntoHardwareNotch: return L10n.t("Slide into hardware notch (horizontal)")
        }
    }

    var explanation: String {
        switch self {
        case .default:
            return L10n.t("The notch shrinks toward the screen edge. Enlarged notches also shrink vertically to the hardware notch depth.")
        case .slideIntoHardwareNotch:
            return L10n.t("When merged with the MacBook notch, the left and right sides slide horizontally into the cutout. No vertical movement, no fade.")
        }
    }
}