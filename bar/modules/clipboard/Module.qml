import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * clipboard/Module.qml
 * ------------------------------------------------------------
 * clipboard: what you copied last, with an icon for its kind (link,
 * color, path, number, image or text). A color is shown as a dot.
 *   left click   open the clipboard window
 *   right click  empty the clipboard
 *   hover        card with more of the text
 * Variants (edit mode): Preview, Kind (just the icon / color dot).
 *
 * HOW TO MODIFY:
 *   openCommand: what left click runs; set "clipboardCommand" in
 *   state/bar.json to the command that opens your clipboard window,
 *   e.g. ["qs", "ipc", "call", "clipboard", "toggle"].
 *   previewLength: characters shown in the bar.
 *
 * NOTE: wl-paste --watch tells when the clipboard changes, so nothing
 * polls; the text is read once per change (at most 2000 characters).
 *
 * Category: Desktop (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "purple"
    readonly property var openCommand: BarStyle.settings.clipboardCommand ?? ["qs", "ipc", "call", "clipboard", "toggle"]
    readonly property int previewLength: 22
    // The clipboard: its MIME type, text and kind.
    property string mime: ""
    property string text: ""
    readonly property string kind: {
        const t = root.text.trim();
        if (root.mime.startsWith("image/"))
            return "image";

        if (t === "")
            return "empty";

        if (/^https?:\/\/\S+$/.test(t))
            return "link";

        if (/^(#([0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})|rgba?\([^)]*\))$/i.test(t))
            return "color";

        if (/^(~|\/)[^\s]*$/.test(t))
            return "path";

        if (/^-?[\d\s.,]+$/.test(t))
            return "number";

        return "text";
    }
    readonly property var kindIcons: ({
        "link": "\u{F0339}",
        "color": "\u{F0266}",
        "path": "\u{F0256}",
        "number": "\u{F03A0}",
        "image": "\u{F02E9}",
        "text": "\u{F0A38}",
        "empty": "\u{F014C}"
    })
    // One line, shortened: "https://wiki.hypr.la…".
    readonly property string preview: {
        const line = root.text.trim().split("\n")[0];
        return line.length > root.previewLength ? line.slice(0, root.previewLength) + "…" : line;
    }

    variants: ["preview", "kind"]
    icon: root.kindIcons[root.kind]
    textIcon: "clp"
    label: root.variant === "preview" ? (root.kind === "image" ? "image" : root.preview) : ""
    customSource: root.kind === "color" ? Qt.resolvedUrl("variants/Swatch.qml") : ""
    clickable: true
    onClicked: (mouse) => {
        if (mouse.button === Qt.RightButton) {
            Quickshell.execDetached(["wl-copy", "--clear"]);
            root.text = "";
            root.mime = "";
        } else if (mouse.button === Qt.LeftButton) {
            Quickshell.execDetached(root.openCommand);
        }
    }

    // Prints a line every time the clipboard changes.
    Process {
        running: true
        command: ["wl-paste", "--watch", "echo", "changed"]

        stdout: SplitParser {
            onRead: reader.running = true
        }

    }

    // The first MIME type, then up to 2000 characters of text.
    Process {
        id: reader

        running: true
        command: ["sh", "-c", "wl-paste --list-types 2>/dev/null | head -n1; echo '---'; wl-paste --no-newline --type text 2>/dev/null | head -c 2000"]

        stdout: StdioCollector {
            onStreamFinished: {
                const cut = text.indexOf("---\n");
                root.mime = cut >= 0 ? text.slice(0, cut).trim() : "";
                root.text = cut >= 0 ? text.slice(cut + 4) : "";
            }
        }

    }

    popout: Component {
        Column {
            spacing: 4

            PopoutRow {
                name: "Clipboard"
                value: root.kind === "empty" ? "empty" : root.kind
            }

            Text {
                visible: root.kind !== "empty" && root.kind !== "image"
                width: 280
                text: root.text.length > 300 ? root.text.slice(0, 300) + "…" : root.text
                wrapMode: Text.WrapAnywhere
                maximumLineCount: 6
                elide: Text.ElideRight
                color: BarColors.foreground
                font.family: BarStyle.font
                font.pixelSize: BarStyle.fontSize - 1
            }

            PopoutRow {
                name: "Right click"
                value: "empty the clipboard"
                valueColor: BarColors.muted
            }

        }

    }

}
