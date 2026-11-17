/**
 * ClipboardEntry.qml
 * ------------------------------------------------------------
 * Displays a single clipboard history entry. Supports text and image previews
 * with highlighted matches.
 *
 * HOW TO MODIFY:
 * - Change iconSize to adjust preview dimensions.
 * - Change selection colors in ui/SelectableItem.qml.
 * - Modify Theme.qml to change colors and typography.
 * - To extend it:
 *     - Add additional entry types if supported by the backend.
 *     - Modify the preview layout for larger image thumbnails.
 *
 * NOTE:
 * - Clipboard.qml handles keyboard navigation.
 * - ClipboardService.qml handles clipboard operations.
 * - Entry height adapts to typography changes.
 * - Preview text stays on one line and truncates when necessary.
 */

import "../../../appearance" as Style
import "../../../ui" as Common
import "../../../ui/TextUtils.js" as TextUtils
import QtQuick
import QtQuick.Layouts

Common.SelectableItem {
    // --- Generic: things prose almost never has ---
    // --- Python ---
    // --- Java ---
    // --- C ---
    // --- Lua ---
    // --- JavaScript / JSX ---
    // --- HTML ---
    // --- CSS ---
    // --- QML ---

    id: root

    // Clipboard entry data from ClipboardService.
    property var entryData: ({
    })
    // Search query used to highlight matching text.
    property string searchQuery: ""
    // Size of the entry preview icon.
    readonly property int iconSize: 28
    // The clipboard's color, a theme color name (see Theme.named()).
    property string tintName: "cyan"
    readonly property color tintColor: Style.Theme.named(root.tintName)
    // The entry's text without surrounding spaces.
    readonly property string previewText: String(root.entryData.preview || "").trim()
    // Entry types: glyph and theme color. "color" has no glyph (the box
    // shows the color itself), "image" shows the thumbnail.
    // ADD A TYPE: add it here and a rule in kindOf().
    readonly property var kinds: ({
        "link": {
            "icon": "\u{F0339}",
            "tint": "blue"
        },
        "color": {
            "icon": "",
            "tint": ""
        },
        "path": {
            "icon": "\u{F024B}",
            "tint": "yellow"
        },
        "command": {
            "icon": "\u{F018D}",
            "tint": "green"
        },
        "image": {
            "icon": "",
            "tint": "magenta"
        },
        "text": {
            "icon": "\u{F09A8}",
            "tint": ""
        },
        "code": {
            "icon": "\u{F0169}",
            "tint": "red"
        },
        "number": {
            "icon": "\u{F03A0}",
            "tint": "cyan"
        },
        "emoji": {
            "icon": "",
            "tint": ""
        }
    })
    readonly property string kind: root.kindOf(root.entryData, root.previewText)
    readonly property var kindInfo: root.kinds[root.kind] || root.kinds.text
    readonly property color kindColor: root.kindInfo.tint !== "" ? Style.Theme.named(root.kindInfo.tint) : Style.Theme.textSecondary
    // Patterns that mark a text as source code, grouped by language.
    // If any one matches, the entry is "code".
    // ADD A LANGUAGE: add a key with a list of patterns.
    readonly property var codeRules: ({
        "generic": [/^(?=[\s\S]*(=>|->|::|===|!==|&&|\|\||\+\+|\+=))(?=[\s\S]*[(){};\[\]])/, /^(?=[\s\S]*[{};][ \t]*$)(?=[\s\S]*[(=])/m, /^\s*[\w.]+\.\w+\(.*\)\s*;?\s*$/m, /^\s*\w+(\.\w+)+\s*=\s*\S/m, /\w+\s*=>\s*\S/, /^\s*return\s*[(<\[{"']/m],
        "python": [/^\s*(def|class)\s+\w+.*:\s*$/m, /^\s*from\s+[\w.]+\s+import\s+\S/m, /^\s*import\s+[\w.]+(\s+as\s+\w+)?\s*$/m, /^\s*(elif\s.+|else|try|finally|except.*|for\s+\w+(,\s*\w+)*\s+in\s.+|while\s.+|with\s.+)\s*:\s*$/m, /^\s*print\(.*\)\s*$/m],
        "java": [/^\s*(public|private|protected)\s+(static\s+|final\s+|abstract\s+)*(class|interface|enum|record|void|[\w<>\[\],]+\s+\w+\s*[(=;])/m, /^\s*(package|import)\s+[\w.]+(\.\*)?\s*;\s*$/m, /^\s*@[A-Z]\w*(\(.*\))?\s*$/m],
        "c": [/^\s*#\s*(include|define|ifdef|ifndef|endif|pragma|undef)\b/m, /^\s*(unsigned\s+|signed\s+|static\s+|const\s+)*(int|void|char|float|double|long|short|bool|size_t|uint\d+_t|int\d+_t|struct\s+\w+)\s+\**\w+\s*(\(|=|;|\[)/m],
        "lua": [/^\s*local\s+(function\s+)?\w+(\s*[=,(]|\s*$)/m, /^\s*function\s+[\w.:]+\s*\(/m, /^\s*(if|elseif|while|for)\s.+\s(then|do)\s*$/m, /\brequire\s*\(?\s*["'][\w./-]+["']/],
        "javascript": [/^\s*(const|let|var)\s+[\w{}\[\],\s]+=/m, /^\s*(export\s+(default\s+)?)?(async\s+)?function\b/m, /^\s*import\s+(.+\s+from\s+)?["']/m, /^\s*export\s+(default|const|let|function|class)\b/m, /<[A-Z]\w*(\s[^>]*)?\/?>/, /<\w+[^>]*=\{/],
        "html": [/^\s*<(!doctype|!--|\/?[a-z][\w-]*(\s[^>]*)?\/?>)/mi],
        "css": [/^\s*[.#:][\w-][^{}]*\{/m, /^\s*(html|body|div|span|a|p|h[1-6]|ul|ol|li|button|input|img|nav|header|footer|section|main|table|form)\b[^{}]*\{/m, /^\s*[a-z-]+\s*:\s*[^;:]+;\s*$/m, /^\s*@(import|media|keyframes|font-face|tailwind|layer|apply)\b/m],
        "qml": [/^\s*import\s+[A-Z][\w.]*/m, /^\s*[A-Z]\w*(\.\w+)*\s*\{\s*($|\w+\s*:)/m]
    })
    // One emoji: keycaps (1️⃣), flags (🇸🇪), or a base emoji with an optional
    // skin tone, joined with ZWJ into families etc. (👨‍👩‍👧). Built from
    // surrogate pairs so it works without the regex "u" flag.
    readonly property string emojiBase: "(?:\\uD83C[\\uDC00-\\uDFFF]|\\uD83D[\\uDC00-\\uDFFF]|\\uD83E[\\uDC00-\\uDFFF]|[\\u00A9\\u00AE\\u203C\\u2049\\u2122\\u2139\\u2194-\\u21AA\\u231A-\\u23FF\\u24C2\\u25AA-\\u27BF\\u2934\\u2935\\u2B05-\\u2B55\\u3030\\u303D\\u3297\\u3299])"
    readonly property string emojiModifier: "(?:\\uD83C[\\uDFFB-\\uDFFF])?\\uFE0F?"
    readonly property string emojiOne: "(?:[#*0-9]\\uFE0F?\\u20E3|\\uD83C[\\uDDE6-\\uDDFF]\\uD83C[\\uDDE6-\\uDDFF]|" + emojiBase + emojiModifier + "(?:\\u200D" + emojiBase + emojiModifier + ")*)"
    readonly property var emojiOnlyRegex: new RegExp("^(?:" + emojiOne + "|\\s)+$")
    readonly property var emojiFirstRegex: new RegExp(emojiOne)
    // The first emoji, shown in the type box for emoji entries.
    readonly property string firstEmoji: {
        const match = root.previewText.match(root.emojiFirstRegex);
        return match ? match[0] : "";
    }

    // Requests copying or deleting the entry.
    signal copyRequested()
    signal deleteRequested()

    // Works out the entry type from its content. First match wins.
    function kindOf(data, text) {
        if (data.image)
            return "image";

        if (root.colorOf(text) !== "")
            return "color";

        if (root.isEmoji(text))
            return "emoji";

        if (root.isNumber(text))
            return "number";

        if (/^(https?|ftp):\/\/\S+$/i.test(text) || /^www\.\S+$/i.test(text))
            return "link";

        if (/^(~|\.{0,2}\/)\S*$/.test(text))
            return "path";

        if (/^\$\s/.test(text) || /^(sudo|git|qs|cd|ls|cp|mv|rm|mkdir|yay|pacman|paru|systemctl|journalctl|hyprctl|python3?|bash|sh|zsh|nvim|vim|curl|wget|cat|grep|find|chmod|chown|sed|awk|ssh|scp|docker|npm|pip|make|cargo)(\s|$)/.test(text))
            return "command";

        if (root.looksLikeCode(text))
            return "code";

        return "text";
    }

    // True if any rule of any language in codeRules matches the text.
    function looksLikeCode(text) {
        return Object.values(root.codeRules).some((rules) => {
            return rules.some((rule) => {
                return rule.test(text);
            });
        });
    }

    // "#fab387", "rgb(250, 179, 135)" or "hsl(...)" -> a color, else "".
    function colorOf(text) {
        if (/^#([0-9a-f]{3}|[0-9a-f]{4}|[0-9a-f]{6}|[0-9a-f]{8})$/i.test(text))
            return text;

        const rgb = text.match(/^rgba?\(\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})\s*(?:,\s*([\d.]+)\s*)?\)$/i);
        if (rgb)
            return Qt.rgba(rgb[1] / 255, rgb[2] / 255, rgb[3] / 255, rgb[4] !== undefined ? Number(rgb[4]) : 1).toString();

        const hsl = text.match(/^hsla?\(\s*([\d.]+)\s*,\s*([\d.]+)%\s*,\s*([\d.]+)%\s*(?:,\s*([\d.]+)\s*)?\)$/i);
        if (hsl)
            return Qt.hsla(hsl[1] / 360, hsl[2] / 100, hsl[3] / 100, hsl[4] !== undefined ? Number(hsl[4]) : 1).toString();

        return "";
    }

    // True if the text is only emoji (and spaces).
    function isEmoji(text) {
        return /\S/.test(text) && root.emojiOnlyRegex.test(text);
    }

    // True for numbers ("1 000", "3,14", "12%", "0xFF") and simple math
    // ("12 * 4.5", "5 + 5 = 10"). Dates and phone numbers are not numbers.
    function isNumber(text) {
        // A single number, with optional thousands separators, decimals, exponent or %.
        if (/^[-+−]?(\d{1,3}([ \u00a0,.]\d{3})+|\d+)([.,]\d+)?(e[-+]?\d+)?\s?%?$/i.test(text))
            return true;

        // Hex, binary and octal.
        if (/^0x[0-9a-f]+$|^0b[01]+$|^0o[0-7]+$/i.test(text))
            return true;

        // Math: numbers joined by operators, optionally "= result".
        if (/^[-+−]?\(*\s*\d[\d.,]*(\s*([-+*/^%×÷−]|\*\*)\s*\(*\s*\d[\d.,]*\s*\)*)+(\s*=\s*[-−]?\d[\d.,]*)?$/.test(text)) {
            // 2026-11-10 is a date, 070-123-45-67 a phone number.
            if (/^\d{4}-\d{2}-\d{2}$/.test(text))
                return false;

            if (/^\d+(-\d+){2,}$/.test(text))
                return false;

            return true;
        }
        return false;
    }

    // Adapts entry height to larger typography and preview icons.
    implicitHeight: Math.max(52, previewText.implicitHeight + Style.Theme.spacingMd * 2, root.iconSize + Style.Theme.spacingMd * 2)
    onClicked: root.copyRequested()

    // Entry content.
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Style.Theme.spacingMd
        anchors.rightMargin: Style.Theme.spacingSm
        spacing: Style.Theme.spacingSm

        // Type box: the type's glyph on a tinted box, the color itself for
        // color codes, the thumbnail for images. Plain text has no box.
        Rectangle {
            Layout.preferredWidth: root.iconSize + 4
            Layout.preferredHeight: root.iconSize + 4
            radius: Style.Theme.radiusSm
            color: root.kind === "color" ? root.colorOf(root.previewText) : root.kind === "text" ? "transparent" : Style.Theme.tint(Style.Theme.surface, root.kindColor, root.selected ? 0.28 : 0.18)
            border.width: root.kind === "color" ? 1 : 0
            border.color: Style.Theme.border

            // Thumbnail for image entries.
            Image {
                anchors.fill: parent
                anchors.margins: 2
                source: root.entryData.image || ""
                sourceSize.width: root.iconSize
                sourceSize.height: root.iconSize
                fillMode: Image.PreserveAspectFit
                visible: source.toString() !== ""
                asynchronous: true
            }

            // The type's glyph, or the emoji itself for emoji entries.
            Common.CustomText {
                anchors.centerIn: parent
                text: root.kind === "emoji" ? root.firstEmoji : root.kindInfo.icon
                color: root.kindColor
                font.pixelSize: Style.Theme.fontLarge
                wrapMode: Text.NoWrap
                visible: root.kind !== "image" && root.kind !== "color"
            }

        }

        // Displays clipboard preview text with highlighted search matches.
        Common.CustomText {
            id: previewText

            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            text: TextUtils.highlightMatch(root.entryData.preview, root.searchQuery, root.tintColor)
            textFormat: Text.RichText
            wrapMode: Text.NoWrap
            elide: Text.ElideRight
            maximumLineCount: 1
            verticalAlignment: Text.AlignVCenter
        }

        // Indicates the selected entry.
        Common.CustomText {
            text: "↵"
            variant: "caption"
            color: root.tintColor
            visible: root.selected
        }

    }

}
