/**
 * SectionHeader.qml
 * ------------------------------------------------------------
 * Provides a reusable themed section heading for Quickshell. Displays
 * consistent headings within pages using the shared Theme singleton for
 * typography and text color.
 *
 * HOW TO MODIFY:
 * - Modify textPrimary in themes/<id>/theme.json to change the text color.
 * - Change fontFamily in Theme.qml to use another font.
 * - Set wrapMode to Text.Wrap to allow multiline headings.
 *
 * NOTE:
 * - This component inherits all standard QtQuick Text properties.
 * - Use PageHeader for main page headings.
 * - Use SectionHeader for headings within a page.
 * - Text colors automatically update when the active theme changes.
 */

import "../appearance" as Style
import QtQuick

Text {
    id: root

    color: Style.Theme.textPrimary
    font.family: Style.Theme.fontFamily
    font.pixelSize: 16
    font.bold: true
}
