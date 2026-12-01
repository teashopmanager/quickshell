/**
 * network/variants/Signal.qml
 * ------------------------------------------------------------
 * Purpose: the Wi-Fi signal as rising bars instead of the icon and name
 * (edit mode › Variant › Signal). Uses the Steps display, so it looks
 * like Display › Steps on other modules.
 *
 * HOW TO MODIFY:
 *   The bars themselves: components/displays/Steps.qml.
 */
import "../../.."
import "../../../components/displays"
import QtQuick

Steps {
    // The network module (set by BarModule).
    property Item module: null

    value: module ? module.strength / 100 : 0
    color: module && module.onColor ? BarColors.onAccent : module ? module.paint : BarColors.accent
}
