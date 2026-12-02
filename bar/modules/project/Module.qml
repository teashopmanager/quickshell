import QtQuick
import Quickshell
import "../.."
import "../../components"
/**
 * project/Module.qml
 * ------------------------------------------------------------
 * project: the git repo you are working in right now, its branch and changes.
 *
 * Follows the focused window: kitty -> zsh -> nvim in ~/Projects/iv1351
 * shows "iv1351 · main ●↑1". ● = not committed, ↑ / ↓ = not pushed / pulled.
 *   left click   open the repo in your Git window
 *   right click  open a terminal in the repo
 *   hover        card with folder, branch and changes
 * Hidden until you have focused a window inside a repo.
 * Variants (edit mode): Name and branch, Name, Branch.
 *
 * HOW TO MODIFY:
 *   How the repo is found: bar/BarProject.qml (shared with github, todos
 *   and worktime).
 *
 * Category: Development (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "green"
    readonly property string marks: (BarProject.changed > 0 ? "●" : "") + (BarProject.ahead > 0 ? "↑" + BarProject.ahead : "") + (BarProject.behind > 0 ? "↓" + BarProject.behind : "")

    variants: ["full", "name", "branch"]
    variantLabels: ({
        "full": "Name and branch"
    })
    visible: BarProject.isRepo
    icon: "\u{F0CCF}"
    textIcon: "prj"
    label: (root.variant === "branch" ? BarProject.branch : root.variant === "name" ? BarProject.name : BarProject.name + " · " + BarProject.branch) + (root.marks !== "" && root.variant !== "name" ? " " + root.marks : "")
    maxLabelWidth: 220
    clickable: true
    onClicked: (mouse) => {
        if (mouse.button === Qt.LeftButton)
            BarProject.openInGitWindow();
        else if (mouse.button === Qt.RightButton)
            Quickshell.execDetached(["kitty", "--directory", BarProject.root]);
    }
    Component.onCompleted: BarProject.use()
    Component.onDestruction: BarProject.release()

    popout: Component {
        Column {
            spacing: 2

            PopoutRow {
                name: "Repo"
                value: BarProject.root.replace(Quickshell.env("HOME"), "~")
            }

            PopoutRow {
                name: "Branch"
                value: BarProject.branch
            }

            PopoutRow {
                name: "Changes"
                value: BarProject.changed > 0 ? BarProject.changed + " not committed" : "all committed"
                valueColor: BarProject.changed > 0 ? BarColors.warning : BarColors.foreground
            }

            PopoutRow {
                visible: BarProject.ahead + BarProject.behind > 0
                name: "Remote"
                value: (BarProject.ahead > 0 ? BarProject.ahead + " to push" : "") + (BarProject.ahead > 0 && BarProject.behind > 0 ? ", " : "") + (BarProject.behind > 0 ? BarProject.behind + " to pull" : "")
            }

        }

    }

}
