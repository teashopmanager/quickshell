/**
 * SearchField.qml
 * ------------------------------------------------------------
 * Provides a reusable search field for list-based popups. Builds on
 * CustomTextField and adds a search icon and keyboard navigation for lists.
 *
 * HOW TO MODIFY:
 * - Change the navigation keys in the Connections handler.
 * - To extend it:
 *     2. Emit them from the Connections handler.
 *     3. Handle other keys in the parent through onKeyPressed.
 *
 * NOTE:
 * - Down or Ctrl+N emits moveRequested(1).
 * - Up or Ctrl+P emits moveRequested(-1).
 * - Enter emits accepted() (inherited from CustomTextField).
 * - Escape emits cancelled().
 * - The parent decides what each action does.
 * - Uses the shared Theme singleton through CustomTextField.
 */

import QtQuick

CustomTextField {
    id: root

    // Requests moving the selection up (-1) or down (1).
    signal moveRequested(int direction)
    // Requests closing or cancelling.
    signal cancelled()

    icon: "󰍉"
    placeholder: "Search..."
    bold: true
    implicitHeight: 48

    // Translates navigation keys into signals.
    // Other keys stay available to the parent through onKeyPressed.
    Connections {
        function onKeyPressed(event) {
            const ctrl = event.modifiers & Qt.ControlModifier;
            if (event.key === Qt.Key_Down || (ctrl && event.key === Qt.Key_N)) {
                root.moveRequested(1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Up || (ctrl && event.key === Qt.Key_P)) {
                root.moveRequested(-1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Escape) {
                root.cancelled();
                event.accepted = true;
            }
        }

        target: root
    }

}
