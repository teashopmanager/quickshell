import "../.."
import "../../../appearance"
import "../../components"
import QtQuick
import Quickshell
import Quickshell.Services.UPower

/**
 * powerprofile/Module.qml
 * ------------------------------------------------------------
 * powerprofile: power saver, balanced or performance.
 *   click  next profile (saver → balanced → performance → saver)
 * Needs power-profiles-daemon:
 *     sudo pacman -S power-profiles-daemon
 *     sudo systemctl enable --now power-profiles-daemon
 *
 * Category: System (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "lime"
    readonly property int profile: PowerProfiles.profile
    // Profiles in click order; performance only if the computer has it.
    readonly property var order: PowerProfiles.hasPerformanceProfile ? [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance] : [PowerProfile.PowerSaver, PowerProfile.Balanced]

    icon: root.profile === PowerProfile.PowerSaver ? "\u{F032A}" : root.profile === PowerProfile.Performance ? "\u{F04C5}" : "\u{F05D1}"
    textIcon: "pwr"
    label: root.profile === PowerProfile.PowerSaver ? "" : root.profile === PowerProfile.Performance ? "" : ""
    iconColor: root.profile === PowerProfile.PowerSaver ? Theme.named("green") : root.profile === PowerProfile.Performance ? Theme.named("red") : tintColor
    clickable: true
    onClicked: {
        const index = root.order.indexOf(root.profile);
        PowerProfiles.profile = root.order[(index + 1) % root.order.length];
    }
}
