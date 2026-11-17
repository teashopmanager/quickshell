/**
 * PageHeader.qml
 * ------------------------------------------------------------
 * Provides a reusable themed page header for Quickshell. Displays a main title
 * and an optional description.
 *
 * HOW TO MODIFY:
 * - Modify the first Text element to customize the title.
 * - Modify the second Text element to customize the description.
 * - Modify shared text colors in themes/<id>/theme.json.
 * - Change fontFamily in Theme.qml to use another font.
 * - To extend it:
 *     3. Add new elements inside the layout if needed.
 *     4. Use Layout properties to control their positioning.
 *
 * NOTE:
 * - The description is automatically hidden when empty.
 * - The component uses implicit sizing based on its content.
 * - Text colors and font family are inherited from Theme.qml.
 * - Text sizes are defined locally in this component.
 * - This component is independent of Dashboard-specific modules.
 */

import "../appearance" as Style
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root

    // Defines the main heading displayed at the top of the page.
    property string title: ""
    // Defines an optional description displayed below the title.
    property string description: ""

    spacing: 6

    // Displays the main page title using primary theme typography.
    Text {
        text: root.title
        color: Style.Theme.textPrimary
        font.family: Style.Theme.fontFamily
        font.pixelSize: 22
        font.bold: true
    }

    // Displays the optional description using secondary theme typography.
    Text {
        text: root.description
        color: Style.Theme.textSecondary
        font.family: Style.Theme.fontFamily
        font.pixelSize: 12
        // Hides the description when no text is provided.
        visible: root.description !== ""
    }

}
