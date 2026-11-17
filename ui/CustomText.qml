/**
 * CustomText.qml
 * ------------------------------------------------------------
 * Provides a reusable themed text component for Quickshell. Applies consistent
 * typography and colors using the shared Theme singleton.
 *
 * HOW TO MODIFY:
 * - Change variant to select a different typography style.
 * - Modify the font.pixelSize switch to change variant mappings.
 * - Change global font sizes in Appearance Settings.
 * - Change shared text colors in themes/<id>/theme.json.
 * - To extend it:
 *     1. Add a new variant name to the font.pixelSize switch.
 *     2. Map the variant to a font size property in Theme.qml.
 *     3. Update font.bold if the variant requires bold text.
 *     4. Add the variant to the color switch if needed.
 *     5. Use the variant in components that display text.
 *
 * NOTE:
 * - Supported variants are body, title, caption and secondary.
 * - Unknown variants fall back to the body text appearance.
 * - Typography updates automatically when Theme.qml changes.
 * - This component inherits standard QtQuick Text properties.
 */

import "../appearance" as Style
import QtQuick

Text {
    id: root

    // Selects the typography variant used for text styling.
    property string variant: "body"

    font.family: Style.Theme.fontFamily
    // Determines font size using the shared theme typography.
    font.pixelSize: {
        switch (root.variant) {
        case "title":
            return Style.Theme.fontTitle;
        case "caption":
            return Style.Theme.fontSmall;
        case "secondary":
            return Style.Theme.fontMedium;
        default:
            return Style.Theme.fontMedium;
        }
    }
    font.bold: root.variant === "title"
    color: {
        switch (root.variant) {
        case "secondary":
        case "caption":
            return Style.Theme.textSecondary;
        default:
            return Style.Theme.textPrimary;
        }
    }
    // Allows text to wrap onto multiple lines.
    wrapMode: Text.Wrap
}
