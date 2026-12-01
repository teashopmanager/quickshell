/**
 * DiffView.qml
 * ------------------------------------------------------------
 * Shows ctl.diff: a changed file, a commit or a stash. Green added, red
 * removed, "▸ path" starts a file (commits and stashes).
 *
 * HOW TO MODIFY:
 * - COLORS: the delegate (kind = file, hunk, add, del).
 * - SCROLL STEP: lineHeight.
 *
 * NOTE:
 * - RepoView scrolls it with scrollLines() / scrollPage() while
 *   ctl.diffFocus is true; the border shows that.
 * - empty: the text shown when there is nothing to show.
 */

import "../../appearance" as Style
import "../../ui" as Common
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: diffView

    property var ctl
    property bool active: true
    property string empty: "Nothing to show"
    readonly property int lineHeight: 18

    function scrollLines(count) {
        list.contentY = Math.max(0, Math.min(list.contentY + count * diffView.lineHeight, Math.max(0, list.contentHeight - list.height)));
    }

    function scrollPage(direction) {
        diffView.scrollLines(direction * Math.max(1, Math.floor(list.height / diffView.lineHeight) - 2));
    }

    radius: Style.Theme.radiusMd
    color: Style.Theme.background
    border.width: diffView.ctl.diffFocus && diffView.active ? 1 : 0
    border.color: Style.Theme.accent

    // A click gives the diff the keyboard (to scroll).
    MouseArea {
        anchors.fill: parent
        onClicked: {
            if (diffView.ctl.diff)
                diffView.ctl.diffFocus = true;
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Style.Theme.spacingMd
        spacing: Style.Theme.spacingSm
        visible: diffView.ctl.diff !== null

        Common.CustomText {
            Layout.fillWidth: true
            text: diffView.ctl.diff ? diffView.ctl.diff.title : ""
            font.bold: true
            wrapMode: Text.NoWrap
            elide: Text.ElideMiddle
        }

        ListView {
            id: list

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: diffView.active && diffView.ctl.diff ? diffView.ctl.diff.lines : []
            // A new file / commit starts at the top.
            onModelChanged: list.contentY = 0

            delegate: Rectangle {
                id: line

                required property var modelData
                readonly property string kind: modelData.startsWith("▸ ") ? "file" : modelData.startsWith("@@") ? "hunk" : modelData.startsWith("+") ? "add" : modelData.startsWith("-") ? "del" : ""

                width: list.width
                implicitHeight: lineText.implicitHeight + 3
                color: line.kind === "add" ? Style.Theme.tint(Style.Theme.background, Style.Theme.success, 0.15) : line.kind === "del" ? Style.Theme.tint(Style.Theme.background, Style.Theme.error, 0.15) : line.kind === "file" ? Style.Theme.surface : "transparent"

                Common.CustomText {
                    id: lineText

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: Style.Theme.spacingSm
                    anchors.verticalCenter: parent.verticalCenter
                    text: line.modelData === "" ? " " : line.modelData
                    textFormat: Text.PlainText
                    wrapMode: Text.WrapAnywhere
                    font.pixelSize: Style.Theme.fontSmall
                    font.bold: line.kind === "file"
                    color: line.kind === "add" ? Style.Theme.success : line.kind === "del" ? Style.Theme.error : line.kind === "hunk" || line.kind === "file" ? Style.Theme.accent : Style.Theme.textPrimary
                }
            }
        }
    }

    Common.CustomText {
        anchors.centerIn: parent
        width: parent.width * 0.8
        horizontalAlignment: Text.AlignHCenter
        text: diffView.empty
        color: Style.Theme.textSecondary
        visible: diffView.ctl.diff === null
    }
}
