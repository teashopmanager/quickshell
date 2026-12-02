import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * git/Module.qml
 * ------------------------------------------------------------
 * git: your config repo's branch, and whether something is not committed or pushed.
 *
 * ● = not committed, ↑2 / ↓1 = commits not pushed / not pulled.
 *   left click   open the repo in your Git window (features/git)
 *   right click  check again now
 *   hover        card with branch, changes, ahead / behind
 * Checks every 15 seconds.
 * Variants (edit mode): Branch (name and marks), Marks (only ● ↑ ↓),
 * Dot (only the icon; yellow when something is not committed).
 *
 * HOW TO MODIFY:
 *   Which repo: Control Menu › Style › Bar › Plugin settings › Git repo,
 *   or in state/bar.json. The default is your qsgit:
 *   history in ~/.shell-git, files in ~/.config/quickshell.
 *     "gitWorkTree": "~/.config/quickshell"      the files
 *     "gitDir": "~/.shell-git"                    the history ("" = a normal
 *                                                 repo with .git inside)
 *
 * Category: Development (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Edit mode › Settings opens these (Control Menu).
    settingsRoute: "style.bar.plugin-settings.git-repo"
    // Own color in colored looks (edit mode can change it).
    tint: "green"
    readonly property string home: Quickshell.env("HOME")
    readonly property string workTree: BarStyle.gitWorkTree.replace(/^~/, root.home)
    readonly property string gitDir: BarStyle.gitDir.replace(/^~/, root.home)
    // git with the right repo, like your qsgit.
    readonly property var git: root.gitDir !== "" ? ["git", "--git-dir=" + root.gitDir, "--work-tree=" + root.workTree] : ["git", "-C", root.workTree]
    property string branch: ""
    property int changed: 0
    property int ahead: 0
    property int behind: 0
    property bool hasRepo: false
    readonly property string marks: (root.changed > 0 ? "●" : "") + (root.ahead > 0 ? "↑" + root.ahead : "") + (root.behind > 0 ? "↓" + root.behind : "")

    // Reads "git status --porcelain=v2 --branch".
    function parse(text) {
        let changed = 0;
        for (const line of text.split("\n")) {
            if (line.startsWith("# branch.head ")) {
                root.branch = line.slice(14).trim();
            } else if (line.startsWith("# branch.ab ")) {
                const parts = line.slice(12).trim().split(" ");
                root.ahead = Math.abs(parseInt(parts[0]) || 0);
                root.behind = Math.abs(parseInt(parts[1]) || 0);
            } else if (line !== "" && !line.startsWith("#")) {
                changed++;
            }
        }
        root.changed = changed;
    }

    variants: ["branch", "marks", "dot"]
    visible: root.hasRepo
    icon: "\u{F062C}"
    iconColor: root.variant === "dot" && root.changed > 0 ? BarColors.warning : tintColor
    textIcon: "git"
    label: root.variant === "dot" ? "" : root.variant === "marks" ? root.marks : root.branch + (root.marks !== "" ? " " + root.marks : "")
    maxLabelWidth: 180
    clickable: true
    onClicked: (mouse) => {
        if (mouse.button === Qt.RightButton)
            status.running = true;
        else if (mouse.button === Qt.LeftButton)
            Quickshell.execDetached(["qs", "ipc", "call", "git", "openRepo", root.workTree]);
    }

    Process {
        id: status

        command: root.git.concat(["status", "--porcelain=v2", "--branch"])
        onExited: (code) => {
            root.hasRepo = code === 0;
        }

        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }

    }

    Timer {
        interval: 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!status.running)
                status.running = true;

        }
    }

    popout: Component {
        Column {
            spacing: 2

            PopoutRow {
                name: "Branch"
                value: root.branch
            }

            PopoutRow {
                name: "Not committed"
                value: root.changed === 0 ? "nothing" : root.changed + (root.changed === 1 ? " file" : " files")
                valueColor: root.changed > 0 ? BarColors.warning : BarColors.foreground
            }

            PopoutRow {
                name: "Not pushed / pulled"
                value: root.ahead + " / " + root.behind
            }

            PopoutRow {
                name: "Repo"
                value: root.workTree.replace(root.home, "~")
                valueColor: BarColors.muted
            }

        }

    }

}
