/**
 * AudioService.qml
 * ------------------------------------------------------------
 * Manages system audio state and operations through audio_backend.py. Handles
 * volume, mute, device selection and application audio streams.
 *
 * HOW TO MODIFY:
 * - Adjust refreshInterval to change polling frequency.
 * - Adjust volumeUpdateInterval and applicationDragDelay for sliders.
 * - Update scriptPath if the Python backend is moved.
 * - To extend it:
 *     1. Add new commands or status fields in audio_backend.py.
 *     2. Expose them through properties or methods in this service.
 *     3. Connect the new functionality to the appropriate UI component.
 */

import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    // Enables audio polling while the module is active.
    property bool active: false
    // Time between automatic status updates (ms).
    property int refreshInterval: 2000
    // Delay between batches of volume requests (ms).
    property int volumeUpdateInterval: 50
    // Prevents application controls from rebuilding during dragging (ms).
    property int applicationDragDelay: 450
    // Resolves the Python backend path relative to this file.
    readonly property string scriptPath: Qt.resolvedUrl("scripts/audio_backend.py").toString().replace(/^file:\/\//, "")
    // Current output volume percentage.
    property int outputVolume: 0
    // Whether the default output is muted.
    property bool outputMuted: false
    // Internal name of the default output device.
    property string outputDevice: ""
    // Available output devices from the backend.
    property var outputs: []
    // Current microphone volume percentage.
    property int inputVolume: 0
    // Whether the default input is muted.
    property bool inputMuted: false
    // Internal name of the default input device.
    property string inputDevice: ""
    // Available input devices from the backend.
    property var inputs: []
    // Applications with active audio streams.
    property var applications: []
    // Available MPRIS media players and their metadata.
    property var mediaPlayers: []
    // Commands waiting for sequential execution.
    property var pendingActions: []
    // Latest unsent output and input volume changes.
    property var requestedVolumes: ({
    })
    // Latest unsent volume changes by application stream ID.
    property var requestedApplicationVolumes: ({
    })
    // Requested application volumes awaiting backend confirmation.
    property var applicationVolumeTargets: ({
    })
    // Output or input volume command currently executing.
    property string activeVolumeKind: ""
    // Output and input volumes awaiting backend confirmation.
    property var volumeTargets: ({
    })
    // Most recent backend or response parsing error.
    property string lastError: ""

    // Notifies listeners when an audio operation fails.
    signal errorOccurred(string message)

    // Stores, logs and emits a backend error.
    function reportError(message) {
        lastError = String(message);
        console.warn("AudioService:", lastError);
        errorOccurred(lastError);
    }

    // Requests audio status when no actions or volume updates are pending.
    function refresh() {
        if (statusProcess.running || actionProcess.running)
            return ;

        if (pendingActions.length > 0)
            return ;

        if (Object.keys(requestedVolumes).length > 0)
            return ;

        if (Object.keys(requestedApplicationVolumes).length > 0)
            return ;

        statusProcess.command = ["python3", scriptPath, "status"];
        statusProcess.running = true;
    }

    // Queues a command, replacing older queued volume changes for the same target.
    function runAction(args) {
        var queue = pendingActions.slice();
        if (args[0] === "volume" || args[0] === "app-volume")
            queue = queue.filter(function(action) {
            return !(action[0] === args[0] && action[1] === args[1]);
        });

        queue.push(args);
        pendingActions = queue;
        sendPendingAction();
    }

    // Starts the next queued command when the action process is idle.
    function sendPendingAction() {
        if (actionProcess.running)
            return ;

        if (pendingActions.length === 0)
            return ;

        var args = pendingActions[0];
        pendingActions = pendingActions.slice(1);
        activeVolumeKind = args[0] === "volume" ? args[1] : "";
        actionProcess.command = ["python3", scriptPath].concat(args);
        actionProcess.running = true;
    }

    // Updates local volume and queues a throttled output or input change.
    function setVolume(kind, value) {
        if (kind !== "output" && kind !== "input")
            return ;

        var volume = Math.max(0, Math.min(100, Math.round(value)));
        var requested = Object.assign({
        }, requestedVolumes);
        requested[kind] = volume;
        requestedVolumes = requested;
        var targets = Object.assign({
        }, volumeTargets);
        targets[kind] = volume;
        volumeTargets = targets;
        if (kind === "output")
            outputVolume = volume;
        else
            inputVolume = volume;
        if (!volumeTimer.running)
            volumeTimer.start();

    }

    // Queues a mute toggle for the selected audio type.
    function toggleMute(kind) {
        if (kind !== "output" && kind !== "input")
            return ;

        runAction(["mute", kind]);
    }

    // Checks whether an output or input volume change is pending.
    function hasPendingVolume(kind) {
        if (requestedVolumes[kind] !== undefined)
            return true;

        for (var i = 0; i < pendingActions.length; i++) {
            if (pendingActions[i][0] === "volume" && pendingActions[i][1] === kind)
                return true;

        }
        return actionProcess.running && activeVolumeKind === kind;
    }

    // Queues a change to the default input or output device.
    function selectDevice(kind, name) {
        if (kind !== "output" && kind !== "input")
            return ;

        runAction(["device", kind, name]);
    }

    // Updates an application volume and batches its backend request.
    function setApplicationVolume(id, value) {
        var streamId = String(id);
        var volume = Math.max(0, Math.min(100, Math.round(value)));
        var requested = Object.assign({
        }, requestedApplicationVolumes);
        requested[streamId] = volume;
        requestedApplicationVolumes = requested;
        var targets = Object.assign({
        }, applicationVolumeTargets);
        targets[streamId] = volume;
        applicationVolumeTargets = targets;
        applicationDragTimer.restart();
        if (!applicationVolumeTimer.running)
            applicationVolumeTimer.start();

    }

    // Queues a mute toggle for an application stream.
    function toggleApplicationMute(id) {
        runAction(["app-mute", String(id)]);
    }

    // Applies backend status while preserving unconfirmed volume changes.
    function updateStatus(result) {
        if (!result || !result.ok)
            return ;

        // Updates output state after confirming pending volume changes.
        if (result.output) {
            var outputTargets = Object.assign({
            }, volumeTargets);
            if (outputTargets.output !== undefined) {
                if (Number(result.output.volume) === outputTargets.output) {
                    delete outputTargets.output;
                    volumeTargets = outputTargets;
                }
            }
            if (volumeTargets.output === undefined && !hasPendingVolume("output"))
                outputVolume = result.output.volume;

            outputMuted = result.output.muted;
            outputDevice = result.output.device;
        }
        // Updates input state after confirming pending volume changes.
        if (result.input) {
            var inputTargets = Object.assign({
            }, volumeTargets);
            if (inputTargets.input !== undefined) {
                if (Number(result.input.volume) === inputTargets.input) {
                    delete inputTargets.input;
                    volumeTargets = inputTargets;
                }
            }
            if (volumeTargets.input === undefined && !hasPendingVolume("input"))
                inputVolume = result.input.volume;

            inputMuted = result.input.muted;
            inputDevice = result.input.device;
        }
        // Updates available audio devices.
        outputs = result.outputs || [];
        inputs = result.inputs || [];
        // Updates media metadata independently of application volume controls.
        mediaPlayers = result.mediaPlayers || [];
        // Preserves requested application volumes until confirmed.
        var targets = Object.assign({
        }, applicationVolumeTargets);
        var updatedApplications = (result.applications || []).map(function(app) {
            var streamId = String(app.id);
            if (targets[streamId] === undefined)
                return app;

            var requestedVolume = targets[streamId];
            if (Number(app.volume) === requestedVolume) {
                delete targets[streamId];
                return app;
            }
            return Object.assign({
            }, app, {
                "volume": requestedVolume
            });
        });
        applicationVolumeTargets = targets;
        // Avoid rebuilding application delegates while the user is dragging.
        var applicationActionPending = pendingActions.some(function(action) {
            return action[0] === "app-volume";
        });
        var applicationActionRunning = actionProcess.running && actionProcess.command.length > 2 && actionProcess.command[2] === "app-volume";
        if (!applicationDragTimer.running && Object.keys(requestedApplicationVolumes).length === 0 && !applicationVolumeTimer.running && !applicationActionPending && !applicationActionRunning)
            applications = updatedApplications;

    }

    // Parses backend JSON and updates state or reports an error.
    function handleResponse(text, context) {
        try {
            var result = JSON.parse(text);
            if (result.ok) {
                lastError = "";
                updateStatus(result);
            } else {
                reportError(context + ": " + (result.error || "Unknown error"));
            }
        } catch (error) {
            reportError(context + ": Invalid JSON response: " + error);
        }
    }

    // Refreshes status when the service becomes active.
    onActiveChanged: {
        if (active)
            refresh();

    }
    // Loads initial status if the service starts active.
    Component.onCompleted: {
        if (active)
            refresh();

    }

    // Refreshes audio status periodically while active.
    Timer {
        id: refreshTimer

        interval: root.refreshInterval
        running: root.active
        repeat: true
        onTriggered: root.refresh()
    }

    // Sends the latest output and input volume changes in batches.
    Timer {
        id: volumeTimer

        interval: root.volumeUpdateInterval
        repeat: true
        onTriggered: {
            var volumes = root.requestedVolumes;
            root.requestedVolumes = ({
            });
            var kinds = Object.keys(volumes);
            if (kinds.length === 0) {
                stop();
                root.refresh();
                return ;
            }
            for (var i = 0; i < kinds.length; i++) {
                var kind = kinds[i];
                root.runAction(["volume", kind, String(volumes[kind])]);
            }
        }
    }

    // Sends the latest volume changes for each application stream.
    Timer {
        id: applicationVolumeTimer

        interval: root.volumeUpdateInterval
        repeat: true
        onTriggered: {
            var volumes = root.requestedApplicationVolumes;
            root.requestedApplicationVolumes = ({
            });
            var ids = Object.keys(volumes);
            if (ids.length === 0) {
                stop();
                root.refresh();
                return ;
            }
            for (var i = 0; i < ids.length; i++) {
                var streamId = ids[i];
                root.runAction(["app-volume", streamId, String(volumes[streamId])]);
            }
        }
    }

    // Delays application list refreshes to avoid interrupting slider interaction.
    Timer {
        id: applicationDragTimer

        interval: root.applicationDragDelay
        repeat: false
        onTriggered: root.refresh()
    }

    // Runs the Python backend to read audio status.
    Process {
        id: statusProcess

        stdout: StdioCollector {
            onStreamFinished: {
                root.handleResponse(text, "Audio status");
            }
        }

    }

    // Executes queued audio commands and refreshes status afterward.
    Process {
        id: actionProcess

        onRunningChanged: {
            if (!running) {
                root.activeVolumeKind = "";
                if (root.pendingActions.length > 0)
                    root.sendPendingAction();
                else
                    root.refresh();
            }
        }

        stdout: StdioCollector {
            onStreamFinished: {
                root.handleResponse(text, "Audio action");
            }
        }

    }

}
