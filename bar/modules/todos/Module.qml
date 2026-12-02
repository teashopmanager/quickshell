import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * todos/Module.qml
 * ------------------------------------------------------------
 * todos: how many TODO and FIXME comments the repo you are working in has.
 *
 *   left click   open the first one in Neovim (in kitty)
 *   hover        card with the first ones; click a row to open it
 * Uses the repo from BarProject (the focused window). Searches with
 * ripgrep, which skips what .gitignore skips. Checks every minute and when
 * you switch repo. Hidden when there are none.
 * Variants (edit mode): Count (12), Split (3 FIXME · 9 TODO).
 *
 * HOW TO MODIFY:
 *   Needs ripgrep: sudo pacman -S ripgrep
 *   words: what it looks for. limit: the most it counts ("200+").
 *
 * Category: Development (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "yellow"
    readonly property var words: ["TODO", "FIXME"]
    readonly property int limit: 200
    // Found comments: [{file (relative), line, word, text}].
    property var items: []
    readonly property int fixmes: root.items.filter((t) => {
        return t.word === "FIXME";
    }).length
    readonly property string count: root.items.length >= root.limit ? root.limit + "+" : String(root.items.length)

    function check() {
        if (!BarProject.isRepo) {
            root.items = [];
            return ;
        }
        if (!search.running)
            search.running = true;

    }

    // Neovim at the line, in a terminal in the repo.
    function open(item) {
        Quickshell.execDetached(["kitty", "--directory", BarProject.root, "-e", "nvim", "+" + item.line, item.file]);
    }

    variants: ["count", "split"]
    visible: root.items.length > 0
    icon: "\u{F0756}"
    iconColor: root.fixmes > 0 ? BarColors.warning : tintColor
    textIcon: "todo"
    label: root.variant === "split" ? (root.fixmes > 0 ? root.fixmes + " FIXME · " : "") + (root.items.length - root.fixmes) + " TODO" : root.count
    clickable: true
    onClicked: (mouse) => {
        if (mouse.button === Qt.LeftButton && root.items.length > 0)
            root.open(root.items[0]);

    }
    Component.onCompleted: BarProject.use()
    Component.onDestruction: BarProject.release()

    Connections {
        function onRootChanged() {
            root.check();
        }

        target: BarProject
    }

    // "file:line:text", FIXME first, at most limit lines.
    Process {
        id: search

        command: ["sh", "-c", "cd \"$1\" && rg --line-number --no-heading --color never -w -e \"$2\" . 2>/dev/null | sed 's|^\\./||' | head -n \"$3\"", "sh", BarProject.root, root.words.join("|"), String(root.limit)]

        stdout: StdioCollector {
            onStreamFinished: {
                const words = root.words;
                const found = [];
                for (const line of text.split("\n")) {
                    const m = line.match(/^([^:]+):(\d+):(.*)$/);
                    if (!m)
                        continue;

                    const word = words.find((w) => {
                        return m[3].includes(w);
                    }) || words[0];
                    const at = m[3].indexOf(word);
                    found.push({
                        "file": m[1],
                        "line": parseInt(m[2]),
                        "word": word,
                        "text": m[3].slice(at + word.length).replace(/^[:\s(\w@)]*?[:\s]+/, "").trim()
                    });
                }
                // FIXME before TODO, then by file.
                found.sort((a, b) => {
                    return words.indexOf(b.word) - words.indexOf(a.word) || a.file.localeCompare(b.file) || a.line - b.line;
                });
                root.items = found;
            }
        }

    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.check()
    }

    popout: Component {
        Column {
            spacing: 1

            Repeater {
                model: root.items.slice(0, 8)

                delegate: Rectangle {
                    id: row

                    required property var modelData

                    width: 300
                    height: 22
                    radius: 5
                    color: rowMouse.containsMouse ? BarColors.hover : "transparent"

                    Text {
                        id: where

                        anchors.left: parent.left
                        anchors.leftMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.file.split("/").pop() + ":" + row.modelData.line
                        color: row.modelData.word === "FIXME" ? BarColors.warning : BarColors.foreground
                        font.family: BarStyle.font
                        font.pixelSize: BarStyle.fontSize - 1
                        font.bold: true
                    }

                    Text {
                        anchors.left: where.right
                        anchors.leftMargin: 8
                        anchors.right: parent.right
                        anchors.rightMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.text || row.modelData.word
                        elide: Text.ElideRight
                        color: BarColors.muted
                        font.family: BarStyle.font
                        font.pixelSize: BarStyle.fontSize - 2
                    }

                    MouseArea {
                        id: rowMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.open(row.modelData)
                    }

                }

            }

            PopoutRow {
                visible: root.items.length > 8
                name: "And"
                value: (root.items.length - 8) + " more" + (root.items.length >= root.limit ? "+" : "")
                valueColor: BarColors.muted
            }

        }

    }

}
