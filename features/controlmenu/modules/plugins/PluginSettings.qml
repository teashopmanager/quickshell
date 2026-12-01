/**
 * PluginSettings.qml
 * ------------------------------------------------------------
 * Submenu Style › Bar › Plugin settings: the settings of single bar
 * plugins, so you never edit state/appearance.json by hand.
 *   World clocks   add a city (searchable time zones), rename, move, remove
 *   Timer          the minutes it starts from
 *   Ping           which host it measures against
 *   Git repo       which repo the git plugin shows
 *   Power          the watts that fill its bar or ring
 *   Sun location   the weather location, or your own coordinates
 *
 * HOW TO MODIFY:
 * - ADD A SETTING: add its default in bar/BarStyle.qml (PLUGIN SETTINGS),
 *   read it there in the plugin, and add a row here that calls
 *   root.set("<key>", value). Choices are rows with "current" and keepOpen;
 *   free text uses input.ask(...).
 * - The choices: timerChoices, pingChoices, powerChoices below.
 *
 * NOTE:
 * - Everything is saved in the "bar" group, so Saved bars keep it too.
 * - Routes: style.bar.plugin-settings.<world-clocks | timer | ping |
 *   git-repo | power | sun-location>. The worldclock plugin opens World
 *   clocks on right click; edit mode's inspector has a Settings button.
 * - Add city uses the same window as Setup › Date & Time, in pick mode
 *   (it only picks a zone, it never changes the system's time zone).
 */

import "../../../../appearance" as Style
import "../../../../bar" as TopBar
import "../setup" as SetupParts
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property string icon: "\u{F0493}"
    property string label: "Plugin settings"
    property string description: "World clocks, timer, ping, git repo, power, sun"
    property var keywords: ["plugin", "settings", "world clock", "timezone", "timer", "ping", "git", "power", "sun", "inställningar"]
    readonly property string routeBase: "style.bar.plugin-settings"
    readonly property var cities: TopBar.BarStyle.worldClocks
    readonly property var timerChoices: [5, 10, 15, 20, 25, 30, 45, 50, 60, 90]
    readonly property var pingChoices: [["1.1.1.1", "Cloudflare"], ["8.8.8.8", "Google"], ["9.9.9.9", "Quad9"]]
    readonly property var powerChoices: [15, 20, 30, 45, 65, 100]
    // Repos with their history in their own folder, from your Git window's
    // state/git.json ("separate"), else your qsgit and nvimgit.
    property var separateRepos: [{
        "name": "quickshell",
        "gitDir": "~/.shell-git",
        "workTree": "~/.config/quickshell"
    }, {
        "name": "nvim",
        "gitDir": "~/.nvim-git",
        "workTree": "~/.config/nvim"
    }]
    readonly property var weatherPlace: Style.Appearance.data?.weather?.place ?? null
    property var rows: [{
        "icon": "\u{F01E7}",
        "label": "World clocks",
        "description": root.cities.map((c) => {
            return c[0];
        }).join("  ·  "),
        "keywords": ["world clock", "worldclock", "timezone", "city", "tidszon", "stad"],
        "rows": root.cityRows
    }, {
        "icon": "\u{F051B}",
        "label": "Timer",
        "description": "Starts from " + TopBar.BarStyle.timerMinutes + " min",
        "keywords": ["timer", "pomodoro", "minutes"],
        "rows": root.timerChoices.map((minutes) => {
            return {
                "icon": "\u{F051B}",
                "label": minutes + " min",
                "current": minutes === TopBar.BarStyle.timerMinutes,
                "keepOpen": true,
                "searchable": false,
                "action": () => {
                    return root.set("timerMinutes", minutes);
                }
            };
        })
    }, {
        "icon": "\u{F0002}",
        "label": "Ping",
        "description": "To " + TopBar.BarStyle.pingHost,
        "keywords": ["ping", "latency", "host"],
        "rows": root.pingChoices.map((entry) => {
            return {
                "icon": "\u{F0002}",
                "label": entry[0],
                "description": entry[1],
                "current": entry[0] === TopBar.BarStyle.pingHost,
                "keepOpen": true,
                "searchable": false,
                "action": () => {
                    return root.set("pingHost", entry[0]);
                }
            };
        }).concat([{
            "icon": "\u{F03EB}",
            "label": "Other host",
            "description": root.pingChoices.some((e) => {
                return e[0] === TopBar.BarStyle.pingHost;
            }) ? "Type a host or IP" : "Now: " + TopBar.BarStyle.pingHost,
            "searchable": false,
            "action": () => {
                return root.askThen("ping", "Ping host", "A host name or IP address, e.g. archlinux.org", TopBar.BarStyle.pingHost, (text) => {
                    return root.set("pingHost", text);
                });
            }
        }])
    }, {
        "icon": "\u{F062C}",
        "label": "Git repo",
        "description": TopBar.BarStyle.gitWorkTree + (TopBar.BarStyle.gitDir !== "" ? "  ·  " + TopBar.BarStyle.gitDir : ""),
        "keywords": ["git", "repo", "qsgit", "branch"],
        "rows": root.separateRepos.map((repo) => {
            return {
                "icon": "\u{F062C}",
                "label": repo.name,
                "description": repo.workTree + "  ·  history in " + repo.gitDir,
                "current": repo.workTree === TopBar.BarStyle.gitWorkTree && repo.gitDir === TopBar.BarStyle.gitDir,
                "keepOpen": true,
                "searchable": false,
                "action": () => {
                    root.set("gitWorkTree", repo.workTree);
                    root.set("gitDir", repo.gitDir);
                }
            };
        }).concat([{
            "icon": "\u{F0256}",
            "label": "Normal repo",
            "description": TopBar.BarStyle.gitDir === "" ? "Now: " + TopBar.BarStyle.gitWorkTree : "A folder with .git inside, e.g. ~/Projects/demo",
            "current": TopBar.BarStyle.gitDir === "",
            "searchable": false,
            "action": () => {
                return root.askThen("git-repo", "Git repo", "A folder with .git inside, e.g. ~/Projects/demo", TopBar.BarStyle.gitDir === "" ? TopBar.BarStyle.gitWorkTree : "", (text) => {
                    root.set("gitWorkTree", text);
                    root.set("gitDir", "");
                });
            }
        }])
    }, {
        "icon": "\u{F140C}",
        "label": "Power",
        "description": TopBar.BarStyle.powerMax + " W fills the bar",
        "keywords": ["power", "watts", "battery"],
        "rows": root.powerChoices.map((watts) => {
            return {
                "icon": "\u{F140C}",
                "label": watts + " W",
                "description": "A bar or ring is full at " + watts + " W",
                "current": watts === TopBar.BarStyle.powerMax,
                "keepOpen": true,
                "searchable": false,
                "action": () => {
                    return root.set("powerMax", watts);
                }
            };
        })
    }, {
        "icon": "\u{F059C}",
        "label": "Sun location",
        "description": TopBar.BarStyle.sunPlace ? TopBar.BarStyle.sunPlace.lat + ", " + TopBar.BarStyle.sunPlace.lon : "The weather location",
        "keywords": ["sun", "sunrise", "sunset", "location", "sol"],
        "rows": [{
            "icon": "\u{F059C}",
            "label": "Weather location",
            "description": root.weatherPlace ? (root.weatherPlace.name || (root.weatherPlace.lat + ", " + root.weatherPlace.lon)) : "Not set: Stockholm",
            "current": TopBar.BarStyle.sunPlace === null,
            "keepOpen": true,
            "searchable": false,
            "action": () => {
                root.set("sunLat", undefined);
                root.set("sunLon", undefined);
            }
        }, {
            "icon": "\u{F03EB}",
            "label": "Own coordinates",
            "description": TopBar.BarStyle.sunPlace ? TopBar.BarStyle.sunPlace.lat + ", " + TopBar.BarStyle.sunPlace.lon : "Latitude, longitude, e.g. 59.33, 18.07",
            "current": TopBar.BarStyle.sunPlace !== null,
            "searchable": false,
            "action": () => {
                return root.askThen("sun-location", "Sun location", "Latitude, longitude, e.g. 59.33, 18.07", TopBar.BarStyle.sunPlace ? TopBar.BarStyle.sunPlace.lat + ", " + TopBar.BarStyle.sunPlace.lon : "", (text) => {
                    const numbers = text.split(/[,\s]+/).map(Number).filter((n) => {
                        return !isNaN(n);
                    });
                    if (numbers.length === 2 && Math.abs(numbers[0]) <= 90 && Math.abs(numbers[1]) <= 180) {
                        root.set("sunLat", numbers[0]);
                        root.set("sunLon", numbers[1]);
                    } else {
                        Quickshell.execDetached(["notify-send", "-a", "Quickshell", "Sun location", "Write it as: latitude, longitude (e.g. 59.33, 18.07)"]);
                    }
                });
            }
        }]
    }]
    // Add city, then one submenu per city.
    readonly property var cityRows: [{
        "icon": "\u{F0415}",
        "label": "Add city",
        "description": "Search every time zone",
        "keywords": ["add", "new", "lägg till"],
        "action": () => {
            return timezones.open("", true);
        }
    }].concat(root.cities.map((city, index) => {
        const last = root.cities.length - 1;
        const actions = [];
        if (index > 0)
            actions.push({
            "icon": "\u{F0737}",
            "label": "Show first",
            "description": "The bar shows it first",
            "action": () => {
                root.moveCity(index, 0);
                root.reopen("world-clocks");
            }
        }, {
            "icon": "\u{F0143}",
            "label": "Move up",
            "keepOpen": true,
            "action": () => {
                return root.moveCity(index, index - 1);
            }
        });

        if (index < last)
            actions.push({
            "icon": "\u{F0140}",
            "label": "Move down",
            "keepOpen": true,
            "action": () => {
                return root.moveCity(index, index + 1);
            }
        });

        actions.push({
            "icon": "\u{F03EB}",
            "label": "Rename",
            "description": "The short name in the bar (now " + city[0] + ")",
            "action": () => {
                return root.askThen("world-clocks", "Rename " + city[0], "Short name shown in the bar, e.g. SYD", city[0], (text) => {
                    return root.renameCity(index, text);
                });
            }
        });
        if (root.cities.length > 1)
            actions.push({
            "icon": "\u{F0A7A}",
            "label": "Remove",
            "description": "Take " + city[0] + " off the world clock",
            "action": () => {
                return root.removeCity(index);
            }
        });

        return {
            "icon": "\u{F01E7}",
            "label": city[0],
            "description": city[1] + (index === 0 ? "  ·  shown first" : ""),
            "keywords": [city[0], city[1]],
            "current": index === 0,
            "searchable": false,
            "rows": actions.map((row) => {
                return Object.assign({
                    "searchable": false
                }, row);
            })
        };
    }))

    // Saves one "bar" setting (undefined removes it).
    function set(key, value) {
        Style.Appearance.setValue("bar", key, value);
    }

    // Opens the Control Menu at a route under Plugin settings.
    function reopen(sub) {
        Quickshell.execDetached(["qs", "ipc", "call", "controlmenu", "openAt", root.routeBase + (sub ? "." + sub : "")]);
    }

    // Asks for text, runs done(text), then shows the menu at sub again.
    function askThen(sub, title, hint, initial, done) {
        input.backRoute = sub;
        input.ask(title, hint, initial, done);
    }

    // "Australia/Sydney" -> "SYD", "America/Los_Angeles" -> "LA".
    function shortName(zone) {
        const city = zone.split("/").pop().replace(/_/g, " ");
        const words = city.split(" ").filter((w) => {
            return w !== "";
        });
        return words.length > 1 ? words.map((w) => {
            return w.charAt(0);
        }).join("").toUpperCase() : city.slice(0, 3).toUpperCase();
    }

    function saveCities(list) {
        root.set("worldClocks", list);
    }

    function addCity(zone) {
        if (root.cities.some((c) => {
            return c[1] === zone;
        }))
            return ;

        root.saveCities(root.cities.concat([[root.shortName(zone), zone]]));
    }

    function moveCity(from, to) {
        const list = root.cities.slice();
        const city = list.splice(from, 1)[0];
        list.splice(to, 0, city);
        root.saveCities(list);
    }

    function renameCity(index, name) {
        const list = root.cities.map((c) => {
            return c.slice();
        });
        list[index][0] = name.slice(0, 12);
        root.saveCities(list);
    }

    function removeCity(index) {
        const list = root.cities.slice();
        list.splice(index, 1);
        root.saveCities(list);
        // The city's own submenu is gone: show the list again.
        root.reopen("world-clocks");
    }

    // The same window as Setup › Date & Time, in pick mode.
    SetupParts.TimezoneWindow {
        id: timezones

        script: Qt.resolvedUrl("../setup/datetime/datetime.sh").toString().replace("file://", "")
        pickTitle: "Add city"
        onPicked: (zone) => {
            root.addCity(zone);
            root.reopen("world-clocks");
        }
        onBackRequested: root.reopen("world-clocks")
    }

    // One line of text (rename, other host, repo path, coordinates).
    TextInputWindow {
        id: input

        // Where the menu opens again afterwards.
        property string backRoute: ""

        onBackRequested: root.reopen(input.backRoute)
    }

    // Your Git window's repos with their own history folder.
    FileView {
        id: gitJson

        path: Quickshell.env("HOME") + "/.config/quickshell/state/git.json"
        printErrors: false
        onLoaded: {
            try {
                const data = JSON.parse(gitJson.text());
                if (Array.isArray(data.separate) && data.separate.length > 0)
                    root.separateRepos = data.separate.map((s) => {
                    return {
                        "name": s.name || s.workTree,
                        "gitDir": s.gitDir,
                        "workTree": s.workTree
                    };
                });

            } catch (error) {
                console.warn("PluginSettings: state/git.json is not valid JSON:", error);
            }
        }
    }

}
