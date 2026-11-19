.pragma library
// Designs.js
// ------------------------------------------------------------
// Every screensaver design, in the order the Control Menu shows them.
//
// HOW TO MODIFY:
// - ADD A DESIGN: write designs/<Name>.qml (an Item that fills its
//   parent) and add one object here. The first one is the default.
// - Change a name or description here; the menu follows.
//
// NOTE:
// - id is what "screensaver": { "design": ... } in appearance.json stores.

var list = [{
    "id": "blank",
    "file": "Blank.qml",
    "icon": "\uf186",
    "label": "Blank",
    "description": "Just a black screen, lightest on the computer"
},{
    "id": "starfield",
    "file": "Starfield.qml",
    "icon": "\u{F04CE}",
    "label": "Starfield",
    "description": "Stars flying toward you"
}, {
    "id": "rain",
    "file": "Rain.qml",
    "icon": "\u{F018D}",
    "label": "Terminal rain",
    "description": "Falling characters in the accent color"
}, {
    "id": "logo",
    "file": "Logo.qml",
    "icon": "\u{F08C7}",
    "label": "Bouncing logo",
    "description": "Your logo bounces off the edges and changes color"
}, {
    "id": "lanterns",
    "file": "Lanterns.qml",
    "icon": "\uf0eb",
    "label": "Lanterns",
    "description": "Glowing paper lanterns rise slowly into a night sky"
}];

// The design with this id, or the first one.
function find(id) {
    for (var i = 0; i < list.length; i++) {
        if (list[i].id === id)
            return list[i];
    }
    return list[0];
}
