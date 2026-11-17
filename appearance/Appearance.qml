pragma Singleton

/**
 * Appearance.qml
 * ------------------------------------------------------------
 * Holds every setting of the shell and the files they live in. The look and
 * feel (color theme, font, text and icon sizes, spacing, rounding,
 * transparency, shadows, animations, window sizes) is in state/appearance.json;
 * every other section has its own file in state/, listed in sectionFiles.
 * All files are watched, so every module updates as soon as one is saved.
 *
 * RESPONSIBILITY:
 * - data is every section merged into one object, as if it were one file,
 *   so modules read Appearance.data.bar, Appearance.data.switcher, ...
 * - setValue(group, key, value) saves to the file that owns that section.
 * - Validates the look-and-feel values and falls back to defaults.
 *
 * HOW TO MODIFY:
 * - Edit the files in state/ and save. No restart needed.
 * - GIVE A SECTION ITS OWN FILE: add it to sectionFiles, then move its block
 *   out of appearance.json (scripts/split-appearance.sh does that).
 * - Change a value in defaults to change what is used when
 *   the file is missing or a value in it is invalid.
 * - ADD A LOOK-AND-FEEL VALUE:
 *     1. Add the default to defaults and a property that starts
 *        from it, e.g. property int iconHuge: defaults.iconHuge
 *     2. Read it in applyData() with readInt/readBool/readString,
 *        using defaults.<name> as the fallback.
 *     3. Expose it in Theme.qml and use Style.Theme.<name>.
 *     4. Add the value to appearance.json.
 *
 * NOTE:
 * - A section file holds only that section, without its name around it:
 *   state/bar.json starts with "style", "position", ...
 * - A section that is still in appearance.json and has no file of its own is
 *   read from there and kept there when saving, so nothing is lost before the split.
 * - Every default is written once, in defaults; an invalid value always gives
 *   the default, never an old value, and is reported with console.warn.
 * - Components read these values through Theme.qml (and WindowSizes.qml for
 *   window sizes). ThemeManager.qml and FontManager.qml save through setValue().
 * - atomicWrites is off so the file watch keeps working after Quickshell writes.
 */

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string stateDir: Quickshell.env("HOME") + "/.config/quickshell/state"
    // The look-and-feel file; every section not in sectionFiles is saved here.
    readonly property string settingsPath: root.stateDir + "/appearance.json"
    // Top-level section -> its own file in state/.
    readonly property var sectionFiles: ({
        "bar": "bar.json",
        "barPresets": "bar-presets.json",
        "notifications": "notifications.json",
        "screensaver": "screensaver.json",
        "greeter": "greeter.json",
        "terminal": "terminal.json",
        "weather": "weather.json",
        "switcher": "switcher.json"
    })
    // Default values, used when the file is missing or a value is invalid.
    // This is the only place the defaults are written.
    readonly property var defaults: ({
        "theme": "Forest",
        "fontFamily": "JetBrainsMono Nerd Font",
        "bodySize": 13,
        "headingSize": 20,
        "captionSize": 11,
        "iconSmall": 14,
        "iconMedium": 18,
        "iconLarge": 22,
        "iconXl": 32,
        "uiSpacing": 12,
        "cornerRadius": 10,
        "pageMargin": 28,
        "widgetSpacing": 24,
        "transparency": 100,
        "shadowsEnabled": true,
        "shadowStrength": 8,
        "animationsEnabled": true,
        "animationDuration": 200,
        "transitionStyle": "fade"
    })
    // ── Theme ── theme (validated by ThemeManager.qml)
    property string themeName: defaults.theme
    // ── Font ── typography.fontFamily (used by FontManager.qml)
    property string fontFamily: defaults.fontFamily
    // ── Text sizes (px) ── typography.*
    property int bodySize: defaults.bodySize
    property int headingSize: defaults.headingSize
    property int captionSize: defaults.captionSize
    // ── Icon sizes (px) ── icons.*
    property int iconSmall: defaults.iconSmall
    property int iconMedium: defaults.iconMedium
    property int iconLarge: defaults.iconLarge
    property int iconXl: defaults.iconXl
    // ── Layout (px) ── layout.*
    property int uiSpacing: defaults.uiSpacing
    property int cornerRadius: defaults.cornerRadius
    property int pageMargin: defaults.pageMargin
    property int widgetSpacing: defaults.widgetSpacing
    // ── Effects ── effects.*
    property int transparency: defaults.transparency
    property bool shadowsEnabled: defaults.shadowsEnabled
    property int shadowStrength: defaults.shadowStrength
    property bool animationsEnabled: defaults.animationsEnabled
    property int animationDuration: defaults.animationDuration
    property string transitionStyle: defaults.transitionStyle
    // ── Window sizes ── popups.<window>.width / height
    // Read by WindowSizes.qml, which has its own defaults.
    property var popups: ({})
    // Every section merged: appearance.json plus each section file.
    property var data: ({})
    // Parsed appearance.json as it is on disk.
    property var base: ({})
    // Section -> parsed content of its own file (missing = no file yet).
    property var sections: ({})
    // Section -> its FileView, for saving.
    property var sectionViews: ({})

    // Emitted after a file has been read and applied.
    signal reloaded()

    // Changes one value, applies it at once and saves the file that owns it.
    // group is a section like "typography", or "" for a top-level key.
    function setValue(group, key, value) {
        const updated = JSON.parse(JSON.stringify(root.data || {}));
        if (group === "") {
            updated[key] = value;
        } else {
            if (typeof updated[group] !== "object" || updated[group] === null)
                updated[group] = {};

            updated[group][key] = value;
        }
        root.applyData(updated);
        const section = group === "" ? key : group;
        if (root.ownsFile(section))
            root.saveSection(section, updated[section]);
        else
            root.saveBase(updated);
    }

    function ownsFile(section) {
        return Object.prototype.hasOwnProperty.call(root.sectionFiles, section);
    }

    function saveSection(section, value) {
        const view = root.sectionViews[section];
        if (!view) {
            console.warn("Appearance: no file for", section);
            return ;
        }
        const sections = Object.assign({}, root.sections);
        sections[section] = value === undefined ? {} : value;
        root.sections = sections;
        view.setText(JSON.stringify(sections[section], null, 2) + "\n");
    }

    // Writes appearance.json without the sections that have their own file.
    function saveBase(merged) {
        const out = {};
        for (const key of Object.keys(merged)) {
            const moved = root.ownsFile(key) && root.sections[key] !== undefined;
            if (!moved)
                out[key] = merged[key];

        }
        root.base = out;
        settingsFile.setText(JSON.stringify(out, null, 2) + "\n");
    }

    function parse(text, name) {
        if (!text || text.trim() === "")
            return {};

        try {
            return JSON.parse(text);
        } catch (error) {
            console.warn("Appearance:", name, "is not valid JSON:", error);
            return null;
        }
    }

    // A section file wins; without one, the block in appearance.json is used.
    function merge() {
        const merged = Object.assign({}, root.base);
        for (const section of Object.keys(root.sections)) {
            if (root.sections[section] !== undefined)
                merged[section] = root.sections[section];

        }
        root.applyData(merged);
    }

    function baseLoaded() {
        const parsed = root.parse(settingsFile.text(), "appearance.json");
        if (parsed === null)
            return ;

        root.base = parsed;
        root.merge();
    }

    function sectionLoaded(section, text) {
        const parsed = text === undefined ? undefined : root.parse(text, root.sectionFiles[section]);
        if (parsed === null)
            return ;

        const sections = Object.assign({}, root.sections);
        sections[section] = parsed;
        root.sections = sections;
        root.merge();
    }

    // Returns a non-empty string, otherwise the fallback.
    function readText(group, key, fallback) {
        const value = group[key];
        return typeof value === "string" && value.trim() !== "" ? value.trim() : fallback;
    }

    // Returns an integer in range, otherwise the fallback.
    function readInt(group, key, minimum, maximum, fallback) {
        const value = group[key];
        if (value === undefined)
            return fallback;

        if (Number.isInteger(value) && value >= minimum && value <= maximum)
            return value;

        console.warn("Appearance:", key, "=", value, "is not between", minimum, "and", maximum, "- using", fallback);
        return fallback;
    }

    // Returns a boolean, otherwise the fallback.
    function readBool(group, key, fallback) {
        return typeof group[key] === "boolean" ? group[key] : fallback;
    }

    // Returns one of the allowed strings, otherwise the fallback.
    function readString(group, key, allowed, fallback) {
        return allowed.includes(group[key]) ? group[key] : fallback;
    }

    // Updates every property from the merged settings.
    function applyData(data) {
        const d = root.defaults;
        root.data = data;
        const typography = data.typography || {};
        const icons = data.icons || {};
        const layout = data.layout || {};
        const effects = data.effects || {};
        root.themeName = readText(data, "theme", d.theme);
        root.fontFamily = readText(typography, "fontFamily", d.fontFamily);
        root.bodySize = readInt(typography, "bodySize", 10, 20, d.bodySize);
        root.headingSize = readInt(typography, "headingSize", 16, 32, d.headingSize);
        root.captionSize = readInt(typography, "captionSize", 9, 16, d.captionSize);
        root.iconSmall = readInt(icons, "small", 8, 48, d.iconSmall);
        root.iconMedium = readInt(icons, "medium", 8, 64, d.iconMedium);
        root.iconLarge = readInt(icons, "large", 8, 96, d.iconLarge);
        root.iconXl = readInt(icons, "xl", 8, 128, d.iconXl);
        root.uiSpacing = readInt(layout, "uiSpacing", 4, 32, d.uiSpacing);
        root.cornerRadius = readInt(layout, "cornerRadius", 0, 32, d.cornerRadius);
        root.pageMargin = readInt(layout, "pageMargin", 8, 48, d.pageMargin);
        root.widgetSpacing = readInt(layout, "widgetSpacing", 4, 48, d.widgetSpacing);
        root.transparency = readInt(effects, "transparency", 30, 100, d.transparency);
        root.shadowsEnabled = readBool(effects, "shadowsEnabled", d.shadowsEnabled);
        root.shadowStrength = readInt(effects, "shadowStrength", 1, 20, d.shadowStrength);
        root.animationsEnabled = readBool(effects, "animationsEnabled", d.animationsEnabled);
        root.animationDuration = readInt(effects, "animationDuration", 100, 500, d.animationDuration);
        root.transitionStyle = readString(effects, "transitionStyle", ["fade", "slide", "scale", "zoom", "slideUp", "pop"], d.transitionStyle);
        root.popups = data.popups || {};
        root.reloaded();
    }

    // state/appearance.json, reloaded whenever it is saved.
    FileView {
        id: settingsFile

        path: root.settingsPath
        blockLoading: true
        watchChanges: true
        atomicWrites: false
        onLoaded: root.baseLoaded()
        onFileChanged: reload()
        onLoadFailed: (error) => {
            console.warn("Appearance: Could not read", root.settingsPath, "- using defaults:", error);
        }
    }

    // One watched file per entry in sectionFiles.
    Variants {
        model: Object.keys(root.sectionFiles)

        delegate: FileView {
            id: sectionFile

            required property var modelData

            path: root.stateDir + "/" + root.sectionFiles[sectionFile.modelData]
            blockLoading: true
            watchChanges: true
            atomicWrites: false
            printErrors: false
            Component.onCompleted: {
                const views = root.sectionViews;
                views[sectionFile.modelData] = sectionFile;
                root.sectionViews = views;
            }
            onLoaded: root.sectionLoaded(sectionFile.modelData, sectionFile.text())
            onFileChanged: reload()
            onLoadFailed: root.sectionLoaded(sectionFile.modelData, undefined)
        }

    }

}
