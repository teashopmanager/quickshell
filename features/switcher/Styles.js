.pragma library
// Styles.js
// ------------------------------------------------------------
// Every window switcher style, in the order Style › Switcher shows them.
//
// HOW TO MODIFY:
// - ADD A STYLE: write styles/<Name>.qml (see styles/IconRow.qml for what it
//   gets), add a Component for it in Switcher.qml under styleComponents and
//   add one object here. The first one is the default.
// - Change a name or description here; the menu follows.
//
// NOTE:
// - id is what style in state/switcher.json stores.

var list = [{
    "id": "icons",
    "icon": "\u{F003B}",
    "label": "Icon row",
    "description": "App icons in a row, the title below; the fastest"
}, {
    "id": "previews",
    "icon": "\u{F02F9}",
    "label": "Previews",
    "description": "A picture of every window; heavier, shows what is in it"
}, {
    "id": "list",
    "icon": "\u{F0279}",
    "label": "List",
    "description": "Rows like the app launcher, with workspace numbers"
}];

function find(id) {
    for (var i = 0; i < list.length; i++) {
        if (list[i].id === id)
            return list[i];

    }
    return list[0];
}
