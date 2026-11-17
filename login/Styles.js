.pragma library
// Styles.js
// ------------------------------------------------------------
// Every login style, used by the greeter, the lock screen and
// Control Menu › Style › Greeter, in the order the menu shows them.
//
// HOW TO MODIFY:
// - ADD A STYLE: write styles/<Name>.qml (copy Classic.qml: it gets ctl,
//   lock, primary and background) and add one object here.
// - The first one is the default.
//
// NOTE:
// - usesBackground: false styles ignore the background setting.

var list = [{
    "id": "classic",
    "file": "Classic.qml",
    "icon": "\u{F0341}",
    "label": "Classic",
    "description": "Blurred background, clock, avatar and password in the middle",
    "usesBackground": true
}, {
    "id": "terminal",
    "file": "Terminal.qml",
    "icon": "\u{F018D}",
    "label": "Terminal",
    "description": "Looks like a text console login",
    "usesBackground": false
}, {
    "id": "window",
    "file": "Window.qml",
    "icon": "\uf120",
    "label": "Window",
    "description": "A floating terminal window with system info over the background",
    "usesBackground": true
}, {
    "id": "profile",
    "file": "Profile.qml",
    "icon": "\uf007",
    "label": "Profile",
    "description": "You on the left, the time and the weather on the right",
    "usesBackground": true
}, {
    "id": "sky",
    "file": "Sky.qml",
    "icon": "\ue30d",
    "label": "Sky",
    "description": "The weather outside, live: rain, snow, clouds, sun or stars",
    "usesBackground": false
}, {
    "id": "live",
    "file": "Live.qml",
    "icon": "\uf005",
    "label": "Live",
    "description": "Your screensaver design runs behind the login",
    "usesBackground": false
}, {
    "id": "glitch",
    "file": "Glitch.qml",
    "icon": "\uf0e7",
    "label": "Glitch",
    "description": "A big clock that glitches now and then, hard on a wrong password",
    "usesBackground": false
}];

// The style with this id, or the first one.
function find(id) {
    for (var i = 0; i < list.length; i++) {
        if (list[i].id === id)
            return list[i];
    }
    return list[0];
}
