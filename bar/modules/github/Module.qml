import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * github/Module.qml
 * ------------------------------------------------------------
 * github: the latest CI run and open pull requests for the repo you are working in.
 *
 * ✓ = the latest GitHub Actions run passed, ✗ = failed, ⟳ = running;
 * then the number of open PRs.
 *   left click   open the pull requests in the browser
 *   right click  open the latest run in the browser
 *   hover        card with the run and each open PR
 * Pulses when the latest run failed. Uses the repo from BarProject (the
 * focused window), checks every 3 minutes and when you switch repo.
 * Hidden when the repo isn't on GitHub or gh isn't signed in.
 * Variants (edit mode): CI and PRs, CI only.
 *
 * HOW TO MODIFY:
 *   Needs github-cli: sudo pacman -S github-cli && gh auth login
 *   How often: interval below.
 *
 * Category: Development (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "blue"
    readonly property int interval: 180000
    // Latest run: {status, conclusion, name, url, branch} or null.
    property var run: null
    // Open PRs: [{number, title, url, draft}].
    property var prs: []
    property bool found: false
    readonly property bool failed: root.run !== null && root.run.status === "completed" && ["failure", "timed_out", "startup_failure"].includes(root.run.conclusion)
    readonly property bool busy: root.run !== null && root.run.status !== "completed"
    readonly property string mark: root.run === null ? "" : root.busy ? "⟳" : root.failed ? "✗" : root.run.conclusion === "success" ? "✓" : "–"

    function check() {
        if (!BarProject.isRepo) {
            root.found = false;
            return ;
        }
        if (!runs.running)
            runs.running = true;

        if (!pulls.running)
            pulls.running = true;

    }

    // "cd into the repo, then gh ..." with BarProject's GIT_DIR when needed.
    function gh(args) {
        return BarProject.env.concat(["sh", "-c", "cd \"$1\" && shift && exec gh \"$@\"", "sh", BarProject.root]).concat(args);
    }

    // Opens something from gh in the browser (gh ... --web).
    function browse(args) {
        Quickshell.execDetached(root.gh(args));
    }

    variants: ["full", "ci"]
    variantLabels: ({
        "full": "CI and PRs",
        "ci": "CI only"
    })
    visible: root.found
    icon: "\u{F02A4}"
    iconColor: root.failed ? BarColors.error : tintColor
    textIcon: "gh"
    label: root.mark + (root.variant === "full" && root.prs.length > 0 ? " " + root.prs.length + " PR" : "")
    pulse: root.failed
    pulseLabel: "Pulse when CI fails"
    clickable: true
    onClicked: (mouse) => {
        if (mouse.button === Qt.LeftButton)
            root.browse(["pr", "list", "--web"]);
        else if (mouse.button === Qt.RightButton && root.run)
            Quickshell.execDetached(["xdg-open", root.run.url]);
    }
    Component.onCompleted: BarProject.use()
    Component.onDestruction: BarProject.release()

    Connections {
        function onRootChanged() {
            root.run = null;
            root.prs = [];
            root.check();
        }

        target: BarProject
    }

    Process {
        id: runs

        command: root.gh(["run", "list", "-L", "1", "--json", "status,conclusion,name,url,headBranch"])
        onExited: (code) => {
            if (code !== 0)
                root.found = false;

        }

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const list = JSON.parse(text);
                    root.found = true;
                    root.run = list.length > 0 ? {
                        "status": list[0].status,
                        "conclusion": list[0].conclusion,
                        "name": list[0].name,
                        "url": list[0].url,
                        "branch": list[0].headBranch
                    } : null;
                } catch (error) {
                    root.found = false;
                }
            }
        }

    }

    Process {
        id: pulls

        command: root.gh(["pr", "list", "--json", "number,title,url,isDraft"])

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.prs = JSON.parse(text).map((p) => {
                        return {
                            "number": p.number,
                            "title": p.title,
                            "url": p.url,
                            "draft": p.isDraft === true
                        };
                    });
                } catch (error) {
                    root.prs = [];
                }
            }
        }

    }

    Timer {
        interval: root.interval
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.check()
    }

    popout: Component {
        Column {
            spacing: 2

            PopoutRow {
                name: "Repo"
                value: BarProject.name
            }

            PopoutRow {
                name: "CI"
                value: root.run === null ? "no runs" : root.mark + " " + root.run.name + " (" + root.run.branch + ")"
                valueColor: root.failed ? BarColors.error : BarColors.foreground
            }

            Repeater {
                model: root.prs.slice(0, 6)

                delegate: PopoutRow {
                    required property var modelData

                    name: "#" + modelData.number + (modelData.draft ? " draft" : "")
                    value: modelData.title
                }

            }

            PopoutRow {
                visible: root.prs.length === 0
                name: "PRs"
                value: "none open"
            }

        }

    }

}
