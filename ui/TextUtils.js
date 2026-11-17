/**
 * TextUtils.js
 * ============================================================
 *
 * Purpose:
 *     Shared text helpers for Quickshell components.
 *
 * Usage:
 *     import "../../../components/TextUtils.js" as TextUtils
 *     text: TextUtils.highlightMatch(name, query, Style.Theme.accent)
 *     textFormat: Text.RichText
 *
 * Note:
 *     highlightMatch returns rich text; set textFormat to RichText.
 *     Pass the color from Theme so highlights follow the active theme.
 *
 * ============================================================
 */

.pragma library

// Escapes text so it can be shown safely as rich text.
function escapeHtml(text) {
    return String(text || "").replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}

// Highlights every case-insensitive occurrence of query in text.
function highlightMatch(text, query, color) {
    const escaped = escapeHtml(text);
    const search = String(query || "").trim();
    if (search === "")
        return escaped;

    const pattern = escapeHtml(search).replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    const regex = new RegExp("(" + pattern + ")", "gi");
    return escaped.replace(regex, '<font color="' + color + '"><b>$1</b></font>');
}
