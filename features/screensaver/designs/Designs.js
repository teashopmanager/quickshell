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
    "id": "elements",
    "file": "Elements.qml",
    "icon": "\u{F0238}",
    "label": "Elements",
    "description": "Water, earth, fire and air take turns, fading into each other"
}, {
    "id": "lanterns",
    "file": "Lanterns.qml",
    "icon": "\uf0eb",
    "label": "Lanterns",
    "description": "Glowing paper lanterns rise slowly into a night sky"
}, {
    "id": "spores",
    "file": "Spores.qml",
    "icon": "\uf185",
    "label": "Spores",
    "description": "Dust and spores drift through shafts of light in a dark room"
}, {
    "id": "curtain",
    "file": "Curtain.qml",
    "icon": "\uf2d0",
    "label": "Window",
    "description": "An overgrown window with lace curtains; the sky follows the time of day"
}];

// The design with this id, or the first one.
function find(id) {
    for (var i = 0; i < list.length; i++) {
        if (list[i].id === id)
            return list[i];
    }
    return list[0];
}
