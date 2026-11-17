import "../../../appearance" as ThemeModule
import "../../../bar" as TopBar
import "../../../services" as Services
import "../../../terminal" as TerminalModule
import "../../livewallpaper" as LiveModule
import "./greeter" as GreeterParts
/**
 * Style.qml
 * ------------------------------------------------------------
 * Control Menu module for the look of the desktop, like Omarchy's Style.
 *
 * RESPONSIBILITY:
 * - Shows a Style submenu in the Control Menu.
 * - Theme: lists every palette from themes/<id>/theme.json, marks the active
 *   one and switches through ThemeManager.setTheme().
 * - Font: lists the installed monospace fonts and switches through
 *   FontManager.setFont().
 * - Bar › Style: the styles grouped by "category" in their file (Theme, Independent).
 * - ADD A BAR CATEGORY: give styles a new "category"; for an icon and a
 *   description, add it to barCategories.
 * - Background rows use "preview": true, which MenuItem shows as a wide
 *   thumbnail so the backgrounds can be seen.
 * - Background: two groups. Live: videos in
 *   ~/.config/quickshell/wallpapers/live as a moving background
 *   (LiveWallpaperService). Images: the files in
 *   ~/.config/quickshell/wallpapers with thumbnails (WallpaperService);
 *   picking an image turns the live background off. Transition (awww
 *   type and duration) and Slideshow (on/off, random, interval, next) are saved
 *   in state/wallpaper.json through WallpaperService.setSetting().
 * - Routes: style.theme, style.bar.style, style.bar.position,
 *   style.bar.compact, style.bar.plugins, style.bar.edit-layout,
 *   style.bar.saved-bars, style.terminal, style.screensaver, style.switcher, style.greeter
 *   Plugins (on/off per module), Edit layout, Reset layout and Saved bars.
 * - Terminal: kitty prompt styles.
 * - Screensaver: picks the screensaver design (screensaver/ScreensaverMenu.qml).
 * - Switcher: picks the Alt+Tab switcher style (switcher/SwitcherMenu.qml).
 * - Greeter: the login and lock screen style and background
 *   (greeter/GreeterMenu.qml).
 *
 * HOW TO MODIFY:
 * - Add themes in themes/<id>/theme.json; they appear here automatically.
 * - Add wallpapers to ~/.config/quickshell/wallpapers; they appear too.
 * - Change which fonts are listed in appearance/FontManager.qml.
 * - Add rows to rows for more Style entries (Font, Background, ...).
 * - Routes: style.theme, style.bar.style, style.bar.position,
 *   style.bar.plugins, style.bar.edit-layout, style.bar.saved-bars,
 *   style.terminal, style.screensaver, style.switcher, style.greeter
 *
 * NOTE:
 * - current: true shows a ✓ on the active choice.
 * - swatch colors the icon glyph; without a glyph it shows a color dot.
 * - refresh() reloads fonts and wallpapers every time the menu opens.
 * - Every list is built through safe(): if one part breaks (a missing
 *   service, a typo), that part is empty and the log says
 *   "Style: <part> failed: ...", but the rest of the menu still opens.
 * - keepOpen keeps the menu open, so the new theme is visible at once;
 *   the whole shell, including this menu, recolors immediately.
 * - searchable: false on every list row (themes, fonts, backgrounds,
 *   bar styles, positions, terminal styles): searching from the root
 *   finds Theme, Font, ... but not each theme; inside Theme they show.
 */
import "./plugins" as PluginParts
import "./screensaver" as ScreensaverParts
import "./switcher" as SwitcherParts
import QtQuick
import Quickshell

Scope {
    id: root

    // Glyph shown in the entry's icon box.
    property string icon: "󰏘"
    // Main text of the entry and the submenu title.
    property string label: "Style"
    // Icon color, a theme color name (see Theme.named()).
    property string tint: "brightRed"
    // Secondary text below the label.
    property string description: "Theme, font, background, bar, screensaver, switcher and greeter"
    // Extra words that make the entry show up in search.
    property var keywords: ["appearance", "look", "colors", "utseende", "färger"]
    // Shared theme state.
    readonly property var themeManager: ThemeModule.ThemeManager
    // Shared font state.
    readonly property var fontManager: ThemeModule.FontManager
    // Shared wallpaper state.
    readonly property var wallpaperService: Services.WallpaperService
    // One row per folder in themes/, with its glyph in its accent color.
    // New theme folders show up here automatically.
    readonly property var themeRows: root.safe("themes", () => {
        return root.themeManager.themes.map((theme) => {
            return {
                "icon": theme.icon,
                "label": theme.name,
                "description": theme.colors.accent + "  ·  " + theme.colors.background,
                "keywords": ["theme", "palette", "tema", theme.id],
                "swatch": theme.colors.accent,
                "current": theme.id === root.themeManager.currentTheme,
                "keepOpen": true,
                "searchable": false,
                "action": () => {
                    root.themeManager.setTheme(theme.id);
                    // A theme may bring its own wallpaper ("wallpaper" in theme.json)
                    if (theme.wallpaper !== "")
                        root.wallpaperService.setWallpaper(theme.wallpaper);

                }
            };
        });
    })
    // One row per installed monospace font.
    readonly property var fontRows: root.safe("fonts", () => {
        return root.fontManager.fonts.map((name) => {
            return {
                "icon": "󰛖",
                "label": name,
                "keywords": ["font", "typeface", "typsnitt"],
                "current": name === root.fontManager.currentFont,
                "keepOpen": true,
                "searchable": false,
                "action": () => {
                    return root.fontManager.setFont(name);
                }
            };
        });
    })
    // One row per wallpaper, with the image itself as icon.
    readonly property var backgroundRows: root.safe("backgrounds", () => {
        return root.wallpaperService.wallpapers.map((path) => {
            return {
                "image": "file://" + path,
                "preview": true,
                "label": root.wallpaperService.fileName(path).replace(/\.[^.]+$/, ""),
                "description": root.wallpaperService.fileName(path),
                "keywords": ["wallpaper", "background", "bakgrund"],
                "current": path === root.wallpaperService.current,
                "keepOpen": true,
                "searchable": false,
                "action": () => {
                    root.liveService.off();
                    root.wallpaperService.setWallpaper(path);
                }
            };
        });
    })
    // Shared live wallpaper state.
    readonly property var liveService: LiveModule.LiveWallpaperService
    // One row per video in ~/.config/quickshell/wallpapers/live, with a
    // thumbnail, plus a row that opens the folder.
    readonly property var liveRows: root.safe("live backgrounds", () => {
        return root.liveService.videos.map((video) => {
            const row = {
                "label": video.name,
                "description": root.wallpaperService.fileName(video.path),
                "keywords": ["wallpaper", "background", "live", "video"],
                "current": video.path === root.liveService.file,
                "keepOpen": true,
                "searchable": false,
                "action": () => {
                    return root.liveService.set(video.path);
                }
            };
            if (video.thumb !== "") {
                row.image = "file://" + video.thumb;
                row.preview = true;
            }
            else
                row.icon = "\u{F0567}";
            return row;
        });
    })
    // awww transition types, with a short description each.
    readonly property var transitionTypes: [["fade", "Fade from one to the other"], ["simple", "Plain crossfade, no easing"], ["wipe", "A straight edge sweeps across"], ["wave", "A wavy edge sweeps across"], ["grow", "A circle grows from the middle"], ["outer", "A circle shrinks from the edges"], ["center", "Grows from the center"], ["left", "Slides in from the left"], ["right", "Slides in from the right"], ["top", "Slides in from the top"], ["bottom", "Slides in from the bottom"], ["any", "Grows from a random spot"], ["random", "A different one every time"], ["none", "Switch at once"]]
    // Style › Background › Transition: the type and how long it takes.
    readonly property var transitionRows: root.safe("transitions", () => {
        const wall = root.wallpaperService;
        return [{
            "icon": "\u{F04E1}",
            "label": "Type",
            "description": "Current: " + wall.transitionType,
            "keywords": ["transition", "animation", "övergång"],
            "group": true,
            "searchable": false,
            "rows": root.transitionTypes.map((entry) => {
                return {
                    "icon": "\u{F04E1}",
                    "label": entry[0].charAt(0).toUpperCase() + entry[0].slice(1),
                    "description": entry[1],
                    "keywords": ["transition", entry[0]],
                    "current": entry[0] === wall.transitionType,
                    "keepOpen": true,
                    "searchable": false,
                    "action": () => {
                        return wall.setSetting("transition", "type", entry[0]);
                    }
                };
            })
        }, {
            "icon": "\u{F04C5}",
            "label": "Duration",
            "description": "Current: " + wall.transitionDuration + " s",
            "keywords": ["transition", "duration", "speed", "tid"],
            "group": true,
            "searchable": false,
            "rows": [0.5, 0.8, 1.5, 2, 3].map((seconds) => {
                return {
                    "icon": "\u{F04C5}",
                    "label": seconds + " s",
                    "keywords": ["transition", "duration"],
                    "current": seconds === wall.transitionDuration,
                    "keepOpen": true,
                    "searchable": false,
                    "action": () => {
                        return wall.setSetting("transition", "duration", seconds);
                    }
                };
            })
        }];
    })
    // How often the slideshow can change: [minutes, label].
    readonly property var slideshowIntervals: [[0.5, "30 seconds"], [1, "1 minute"], [3, "3 minutes"], [5, "5 minutes"], [15, "15 minutes"], [30, "30 minutes"], [60, "1 hour"], [180, "3 hours"]]
    // Style › Background › Slideshow: on/off, random on/off, how often, next now.
    readonly property var slideshowRows: root.safe("slideshow", () => {
        const wall = root.wallpaperService;
        return [{
            "icon": "\u{F051B}",
            "label": "Slideshow",
            "description": wall.slideshowEnabled ? "On: changes background on a timer" : "Off",
            "keywords": ["slideshow", "timer", "bildspel"],
            "checked": wall.slideshowEnabled,
            "keepOpen": true,
            "searchable": false,
            "action": () => {
                return wall.setSetting("slideshow", "enabled", !wall.slideshowEnabled);
            }
        }, {
            "icon": "\u{F049D}",
            "label": "Random",
            "description": wall.slideshowRandom ? "On: a random image each time" : "Off: in the order they are in the folder",
            "keywords": ["slideshow", "random", "shuffle", "order", "slumpa"],
            "checked": wall.slideshowRandom,
            "keepOpen": true,
            "searchable": false,
            "action": () => {
                return wall.setSetting("slideshow", "random", !wall.slideshowRandom);
            }
        }, {
            "icon": "\u{F051B}",
            "label": "Interval",
            "description": "Current: " + root.intervalName(wall.slideshowMinutes),
            "keywords": ["slideshow", "interval", "timer", "tid"],
            "group": true,
            "searchable": false,
            "rows": root.slideshowIntervals.map((entry) => {
                return {
                    "icon": "\u{F051B}",
                    "label": entry[1],
                    "keywords": ["slideshow", "interval"],
                    "current": entry[0] === wall.slideshowMinutes,
                    "keepOpen": true,
                    "searchable": false,
                    "action": () => {
                        return wall.setSetting("slideshow", "minutes", entry[0]);
                    }
                };
            })
        }, {
            "icon": "\u{F04AD}",
            "label": "Next background",
            "description": "Skip to the next one now",
            "keywords": ["slideshow", "next", "nästa"],
            "keepOpen": true,
            "searchable": false,
            "action": () => {
                return wall.next();
            }
        }];
    })
    // Style › Background: Live, Images, Transition, Slideshow, the folder.
    readonly property var backgroundGroups: [{
        "icon": "\u{F0E09}",
        "label": "Live",
        "description": "Videos from ~/.config/quickshell/wallpapers/live",
        "keywords": ["wallpaper", "background", "live", "animated"],
        "group": true,
        "current": root.liveService.active,
        "searchable": false,
        "rows": root.liveRows
    }, {
        "icon": "\u{F02E9}",
        "label": "Images",
        "description": "Still pictures from ~/.config/quickshell/wallpapers/images",
        "keywords": ["wallpaper", "background", "image", "bild"],
        "group": true,
        "current": !root.liveService.active,
        "searchable": false,
        "rows": root.backgroundRows
    }, {
        "icon": "\u{F04E1}",
        "label": "Transition",
        "description": root.wallpaperService.transitionType + "  ·  " + root.wallpaperService.transitionDuration + " s",
        "keywords": ["wallpaper", "transition", "animation", "övergång"],
        "searchable": false,
        "rows": root.transitionRows
    }, {
        "icon": "\u{F051B}",
        "label": "Slideshow",
        "description": !root.wallpaperService.slideshowEnabled ? "Off" : "Every " + root.intervalName(root.wallpaperService.slideshowMinutes) + "  ·  " + (root.wallpaperService.slideshowRandom ? "random" : "in order"),
        "keywords": ["wallpaper", "slideshow", "timer", "bildspel"],
        "searchable": false,
        "rows": root.slideshowRows
    }, {
        "icon": "\u{F0256}",
        "label": "Open folder",
        "description": "~/.config/quickshell/wallpapers (images and live)",
        "keywords": ["wallpaper", "background", "folder", "mapp"],
        "searchable": false,
        "action": () => {
            return Quickshell.execDetached(["xdg-open", Quickshell.env("HOME") + "/.config/quickshell/wallpapers"]);
        }
    }]
    // The bar style saved in state/appearance.json ("classic" if unset).
    readonly property string barStyle: root.safe("bar style", () => {
        return TopBar.BarStyle.style;
    }, "")
    // One row per preset in bar/BarStyle.qml, in the order of BarStyle.order.
    // New presets show up here automatically.
    // Bar styles grouped by "category" in their style file: "theme" (follows
    // Style › Theme, the default) and "independent" (its own look, e.g. Pride
    // and Elements). Another category name gets a group of its own.
    readonly property var barCategories: ({
        "theme": {
            "icon": "\u{F03D8}",
            "label": "Theme",
            "description": "Follow Style › Theme"
        },
        "independent": {
            "icon": "\u{F0E09}",
            "label": "Independent",
            "description": "Their own colors, the same in every theme"
        }
    })
    readonly property var barRows: root.safe("bar styles", () => {
        const presets = TopBar.BarStyle.presets;
        const row = (id) => {
            const preset = presets[id];
            return {
                "icon": preset.icon,
                "label": preset.label,
                "description": preset.description,
                "keywords": ["bar", "topbar", "waybar", "style", id],
                "current": id === root.barStyle,
                "keepOpen": true,
                "searchable": false,
                "action": () => {
                    return ThemeModule.Appearance.setValue("bar", "style", id);
                }
            };
        };
        const byCategory = {};
        for (const id of TopBar.BarStyle.order) {
            const category = String(presets[id].category || "theme");
            (byCategory[category] = byCategory[category] || []).push(id);
        }
        // Known categories first, in the order of barCategories.
        const names = Object.keys(root.barCategories).concat(Object.keys(byCategory).filter((name) => {
            return !(name in root.barCategories);
        })).filter((name) => {
            return byCategory[name];
        });
        return names.map((name) => {
            const info = root.barCategories[name] || {
                "icon": "\u{F0E09}",
                "label": name.charAt(0).toUpperCase() + name.slice(1),
                "description": ""
            };
            return {
                "icon": info.icon,
                "label": info.label,
                "description": info.description,
                "keywords": ["bar", "style", name],
                "group": true,
                "current": byCategory[name].includes(root.barStyle),
                "searchable": false,
                "rows": byCategory[name].map(row)
            };
        });
    })
    // One row per bar position, plus the compact switch bars.
    readonly property var positionRows: root.safe("bar position", () => {
        return [["top", "\uf062", "Top"], ["bottom", "\uf063", "Bottom"], ["left", "\uf060", "Left"], ["right", "\uf061", "Right"]].map((entry) => {
            return {
                "icon": entry[1],
                "label": entry[2],
                "keywords": ["bar", "position", "placering", entry[0]],
                "current": entry[0] === (TopBar.BarStyle.position ?? "top"),
                "keepOpen": true,
                "searchable": false,
                "action": () => {
                    return ThemeModule.Appearance.setValue("bar", "position", entry[0]);
                }
            };
        }).concat([{
            "icon": "\uf066",
            "label": "Compact",
            "description": TopBar.BarStyle.compact ? "On: icons only" : "Off: icon with a value under it",
            "keywords": ["bar", "compact", "icons", "kompakt"],
            "current": TopBar.BarStyle.compact === true,
            "keepOpen": true,
            "searchable": false,
            "action": () => {
                return ThemeModule.Appearance.setValue("bar", "compact", !TopBar.BarStyle.compact);
            }
        }]);
    })
    // Compact switch shown in Style › Bar (icons only, in any position).
    readonly property var compactRow: ({
        "icon": "\uf066",
        "label": "Compact",
        "description": TopBar.BarStyle.compact ? "On: icons only" : "Off: icon with a value under it",
        "keywords": ["bar", "compact", "icons", "kompakt"],
        "current": TopBar.BarStyle.compact === true,
        "keepOpen": true,
        "action": () => {
            return ThemeModule.Appearance.setValue("bar", "compact", !TopBar.BarStyle.compact);
        }
    })
    // One row per terminal design in terminal/styles/.
    readonly property var terminalRows: root.safe("terminal styles", () => {
        return TerminalModule.TerminalStyle.order.map((id) => {
            const design = TerminalModule.TerminalStyle.presets[id];
            return {
                "icon": design.icon,
                "label": design.label,
                "description": design.description,
                "keywords": ["terminal", "kitty", "prompt", "zsh", id],
                "current": id === TerminalModule.TerminalStyle.style,
                "keepOpen": true,
                "searchable": false,
                "action": () => {
                    return TerminalModule.TerminalStyle.setStyle(id);
                }
            };
        });
    })
    // Rows shown in the Style submenu.
    property var rows: [{
        "icon": "󰢵",
        "label": "Theme",
        "description": "Current: " + root.safe("theme name", () => {
            return root.themeManager.currentName;
        }, "?"),
        "keywords": ["theme", "palette", "colors", "tema", "färger"],
        "rows": root.themeRows
    }, {
        "icon": "󰛖",
        "label": "Font",
        "description": "Current: " + root.safe("font name", () => {
            return root.fontManager.currentFont;
        }, "?"),
        "keywords": ["font", "typeface", "typsnitt"],
        "rows": root.fontRows
    }, {
        "icon": "󰸉",
        "label": "Background",
        "description": "Current: " + root.safe("wallpaper name", () => {
            if (root.liveService.active)
                return root.liveService.name(root.liveService.file) + " (live)";

            return root.wallpaperService.current !== "" ? root.wallpaperService.fileName(root.wallpaperService.current) : "unknown";
        }, "?"),
        "keywords": ["wallpaper", "background", "bakgrund", "bakgrundsbild"],
        "rows": root.backgroundGroups
    }, {
        "icon": "󰍜",
        "label": "Bar",
        "description": root.safe("bar summary", () => {
            return TopBar.BarStyle.preset.label + "  ·  " + (TopBar.BarStyle.position ?? "top");
        }, "Style, position, plugins and saved bars"),
        "keywords": ["bar", "topbar", "waybar", "panel"],
        "rows": [{
            "icon": "󰍜",
            "label": "Bar style",
            "description": "Current: " + root.safe("bar style name", () => {
                return TopBar.BarStyle.preset.label;
            }, "?"),
            "keywords": ["bar", "style", "look", "stil"],
            "rows": root.barRows
        }, {
            "icon": "\uf0b2",
            "label": "Position",
            "description": "Current: " + root.safe("bar position name", () => {
                return TopBar.BarStyle.position ?? "top";
            }, "?"),
            "keywords": ["bar", "position", "top", "bottom", "left", "right", "placering"],
            "rows": root.positionRows
        }, root.compactRow].concat(pluginsModule.rows)
    }, {
        "icon": "",
        "label": "Terminal",
        "description": "Current: " + root.safe("terminal style name", () => {
            return TerminalModule.TerminalStyle.preset.label;
        }, "?"),
        "keywords": ["terminal", "kitty", "prompt", "zsh", "shell"],
        "rows": root.terminalRows
    }, screensaverModule, switcherModule, greeterModule]

    // "30 seconds", "5 minutes", ... for a slideshow interval in minutes.
    function intervalName(minutes) {
        const known = root.slideshowIntervals.find((entry) => {
            return entry[0] === minutes;
        });
        return known ? known[1] : minutes + " minutes";
    }

    // Runs fn and returns its result, or fallback if it throws.
    // Keeps one broken part from taking the whole submenu down.
    function safe(part, fn, fallback) {
        try {
            return fn();
        } catch (error) {
            console.warn("Style:", part, "failed:", error);
            return fallback === undefined ? [] : fallback;
        }
    }

    // Reloads fonts and wallpapers; called when the Control Menu opens.
    function refresh() {
        // Each on its own, so one failing reload doesn't stop the others.
        root.safe("reload bar styles", () => {
            return TopBar.BarStyle.refresh();
        });
        root.safe("reload themes", () => {
            return root.themeManager.refresh();
        });
        root.safe("reload fonts", () => {
            return root.fontManager.refresh();
        });
        root.safe("reload wallpapers", () => {
            return root.wallpaperService.refresh();
        });
        root.safe("reload live wallpapers", () => {
            return root.liveService.refresh();
        });
        root.safe("reload bar plugins", () => {
            return pluginsModule.refresh();
        });
    }

    // Bar tools shown in Style › Bar: Plugins, Edit layout, Reset layout, Saved bars.
    PluginParts.Plugins {
        id: pluginsModule
    }

    // Screensaver: pick the design (Style › Screensaver).
    ScreensaverParts.ScreensaverMenu {
        id: screensaverModule
    }

    // Switcher: the Alt+Tab window switcher style (Style › Switcher).
    SwitcherParts.SwitcherMenu {
        id: switcherModule
    }

    // Greeter: the login and lock screen style (Style › Greeter).
    GreeterParts.GreeterMenu {
        id: greeterModule
    }

}
