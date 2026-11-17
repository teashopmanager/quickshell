/**
 * NetworkService.qml
 * ------------------------------------------------------------
 * Manages network state and operations for the Dashboard Network module.
 * Communicates with NetworkManager through network_backend.py.
 *
 * HOW TO MODIFY:
 * - Change refreshInterval to adjust automatic status updates.
 * - Modify scriptPath if the backend is moved.
 * - Adjust connection and restoration status messages.
 * - To extend it:
 *     1. Add new operations to network_backend.py.
 *     2. Expose the required properties or functions in this service.
 *     3. Parse additional backend fields in the appropriate function.
 *     4. Connect new actions to the Network UI components.
 *
 * NOTE:
 * - The backend returns JSON for every command.
 * - Only one network action is executed at a time.
 * - Automatic polling is enabled only while active is true.
 * - The previous connection is captured before starting a new one.
 * - Restoration may fail if the previous network is unavailable.
 */

import QtQuick
import Quickshell.Io

Item {
    id: root

    // Enables automatic updates while the Network module is active.
    property bool active: false
    // Controls the interval between network status updates.
    property int refreshInterval: 10000
    // Resolves the Python backend relative to this component.
    readonly property string scriptPath: Qt.resolvedUrl("scripts/network_backend.py").toString().replace(/^file:\/\//, "")
    // Indicates whether Wi-Fi is currently enabled.
    property bool wifiEnabled: false
    // Indicates whether a network operation is running.
    property bool busy: false
    // Tracks the current Wi-Fi connection attempt.
    property bool connecting: false
    property string connectingSsid: ""
    // Indicates whether the previous connection is being restored.
    property bool reconnecting: false
    // Tracks cancellation of the current connection attempt.
    property bool cancelRequested: false
    // Stores the previous Wi-Fi connection before switching networks.
    property string previousUuid: ""
    property string previousDevice: ""
    // Stores a connection request while its snapshot is being captured.
    property var pendingConnection: []
    // Stores currently visible Wi-Fi networks.
    property var networks: []
    // Stores the names of saved Wi-Fi connections.
    property var savedNetworks: []
    // Stores saved connection profiles with UUID and autoconnect settings.
    property var savedProfiles: []
    // Stores the active connection name and type.
    property string connection: ""
    property string connectionType: ""
    // Stores the primary Wi-Fi device name.
    property string wifiDevice: ""
    // Stores detailed information about the active connection.
    property var connectionDetails: ({
    })
    // Stores backend messages.
    property string errorMessage: ""
    property string infoMessage: ""
    // Stores the currently executing action.
    property var currentAction: []

    // Notifies components when a network operation fails.
    signal errorOccurred(string message)
    // Notifies components when a network action succeeds.
    signal actionCompleted(string message)
    // Notifies components when a connection is cancelled.
    signal connectionCancelled()

    // Reports a backend error to the UI and console.
    function reportError(message) {
        errorMessage = String(message);
        console.warn("NetworkService:", errorMessage);
        errorOccurred(errorMessage);
    }

    // Parses a JSON response returned by the Python backend.
    function parseResponse(text) {
        try {
            const result = JSON.parse(text);
            if (!result.ok)
                throw new Error(result.error || "Network operation failed");

            return result;
        } catch (error) {
            reportError(error);
            return null;
        }
    }

    // Requests the current network status when no operation is running.
    function refresh() {
        if (busy || statusProcess.running)
            return ;

        statusProcess.command = ["python3", root.scriptPath, "status"];
        statusProcess.running = true;
    }

    // Updates the public properties using the latest network status.
    function updateStatus(data) {
        wifiEnabled = !!data.wifiEnabled;
        networks = data.networks || [];
        savedNetworks = data.savedNetworks || [];
        connection = data.connection || "";
        connectionType = data.connectionType || "";
        wifiDevice = data.wifiDevice || "";
    }

    // Executes a network action through the Python backend.
    function action(args) {
        if (busy || !args || args.length === 0)
            return ;

        busy = true;
        errorMessage = "";
        infoMessage = "";
        currentAction = args;
        actionProcess.command = ["python3", root.scriptPath].concat(args);
        actionProcess.running = true;
    }

    // Captures the previous connection before starting a new one.
    function prepareConnection(args, ssid) {
        if (busy || connecting || reconnecting)
            return ;

        busy = true;
        connecting = true;
        connectingSsid = ssid || "";
        cancelRequested = false;
        previousUuid = "";
        previousDevice = "";
        pendingConnection = args;
        errorMessage = "";
        infoMessage = "Preparing connection...";
        snapshotProcess.command = ["python3", root.scriptPath, "snapshot"];
        snapshotProcess.running = true;
    }

    // Starts the connection after its snapshot has been captured.
    function startPendingConnection() {
        if (cancelRequested || pendingConnection.length === 0)
            return ;

        const args = pendingConnection;
        pendingConnection = [];
        busy = false;
        infoMessage = "";
        action(args);
    }

    // Connects to a Wi-Fi network using its SSID.
    function connect(ssid, password) {
        if (!ssid || busy)
            return ;

        prepareConnection(["connect", ssid, password || ""], ssid);
    }

    // Activates a saved Wi-Fi connection using its UUID.
    function connectSaved(uuid) {
        if (!uuid || busy)
            return ;

        const profile = savedProfiles.find(function(item) {
            return item.uuid === uuid;
        });
        prepareConnection(["connect-saved", uuid], profile ? profile.name : "");
    }

    // Requests cancellation of the current Wi-Fi connection attempt.
    function cancelConnection() {
        if (!connecting || cancelRequested)
            return ;

        cancelRequested = true;
        reconnecting = true;
        connecting = false;
        connectingSsid = "";
        pendingConnection = [];
        errorMessage = "";
        infoMessage = previousUuid ? "Reconnecting to previous network..." : "Cancelling connection...";
        // Stops the current connection command before restoring Wi-Fi.
        if (actionProcess.running) {
            actionProcess.running = false;
        } else if (snapshotProcess.running) {
            // No connection command has started yet.
            snapshotProcess.running = false;
            finishCancellation();
        } else {
            startRestoration();
        }
    }

    // Starts restoration after the connection process has stopped.
    function startRestoration() {
        if (!cancelRequested || restoreProcess.running)
            return ;

        if (!previousDevice) {
            // No connection command was started without a snapshot.
            finishCancellation();
            return ;
        }
        restoreProcess.command = ["python3", root.scriptPath, "restore", previousUuid, previousDevice];
        restoreProcess.running = true;
    }

    // Clears cancellation state after restoration has finished.
    function finishCancellation() {
        busy = false;
        connecting = false;
        connectingSsid = "";
        reconnecting = false;
        cancelRequested = false;
        previousUuid = "";
        previousDevice = "";
        pendingConnection = [];
        currentAction = [];
        if (!errorMessage)
            infoMessage = "Connection cancelled";

        connectionCancelled();
        Qt.callLater(function() {
            root.refresh();
            root.refreshSaved();
            root.refreshDetails();
        });
    }

    // Clears connection state after an ordinary action completes.
    function finishAction() {
        busy = false;
        connecting = false;
        connectingSsid = "";
        currentAction = [];
        pendingConnection = [];
        previousUuid = "";
        previousDevice = "";
        Qt.callLater(function() {
            root.refresh();
            root.refreshSaved();
            root.refreshDetails();
        });
    }

    // Disconnects the selected Wi-Fi device.
    function disconnect(device) {
        if (!device)
            return ;

        action(["disconnect", device]);
    }

    // Enables or disables the Wi-Fi radio.
    function setWifiEnabled(enabled) {
        action(["wifi", enabled ? "on" : "off"]);
    }

    // Requests a new scan for nearby Wi-Fi networks.
    function scan() {
        action(["scan"]);
    }

    // Deletes a saved Wi-Fi profile using its UUID.
    function forgetNetwork(uuid) {
        if (!uuid)
            return ;

        action(["forget", uuid]);
    }

    // Changes the autoconnect setting of a saved Wi-Fi profile.
    function setAutoconnect(uuid, enabled) {
        if (!uuid)
            return ;

        action(["autoconnect", uuid, enabled ? "yes" : "no"]);
    }

    // Requests saved Wi-Fi profiles from the backend.
    function refreshSaved() {
        if (busy || savedProcess.running)
            return ;

        savedProcess.command = ["python3", root.scriptPath, "saved"];
        savedProcess.running = true;
    }

    // Requests detailed information about the active Wi-Fi connection.
    function refreshDetails(device) {
        if (busy || detailsProcess.running)
            return ;

        detailsProcess.command = ["python3", root.scriptPath, "details"];
        if (device)
            detailsProcess.command = ["python3", root.scriptPath, "details", device];

        detailsProcess.running = true;
    }

    // Loads network information when the module becomes active.
    onActiveChanged: {
        if (active) {
            refresh();
            refreshSaved();
            refreshDetails();
        }
    }
    // Loads initial data when the component is created.
    Component.onCompleted: {
        if (active) {
            refresh();
            refreshSaved();
            refreshDetails();
        }
    }

    // Reads the current network state from the backend.
    Process {
        id: statusProcess

        stdout: StdioCollector {
            onStreamFinished: {
                const data = root.parseResponse(this.text);
                if (data)
                    root.updateStatus(data);

            }
        }

    }

    // Captures the active Wi-Fi profile before switching networks.
    Process {
        id: snapshotProcess

        stdout: StdioCollector {
            onStreamFinished: {
                if (root.cancelRequested)
                    return ;

                const data = root.parseResponse(this.text);
                if (!data) {
                    root.pendingConnection = [];
                    root.finishAction();
                    return ;
                }
                root.previousUuid = data.uuid || "";
                root.previousDevice = data.device || "";
                root.startPendingConnection();
            }
        }

    }

    // Executes network commands, including Wi-Fi connection attempts.
    Process {
        id: actionProcess

        // Starts restoration after a cancelled connection process exits.
        onRunningChanged: {
            if (!running) {
                if (root.cancelRequested)
                    Qt.callLater(function() {
                        root.startRestoration();
                    });
                else
                    root.finishAction();
            }
        }

        stdout: StdioCollector {
            onStreamFinished: {
                // Ignores output from cancelled connection attempts.
                if (root.cancelRequested)
                    return ;

                const result = root.parseResponse(this.text);
                if (result) {
                    root.infoMessage = result.message || "Done";
                    root.actionCompleted(root.infoMessage);
                }
            }
        }

    }

    // Restores the previous Wi-Fi connection after cancellation.
    Process {
        id: restoreProcess

        onRunningChanged: {
            if (!running && root.cancelRequested)
                Qt.callLater(function() {
                    root.finishCancellation();
                });

        }

        stdout: StdioCollector {
            onStreamFinished: {
                const result = root.parseResponse(this.text);
                if (result)
                    root.infoMessage = result.message || "Previous connection restored";

            }
        }

    }

    // Reads saved Wi-Fi profiles and their autoconnect settings.
    Process {
        id: savedProcess

        stdout: StdioCollector {
            onStreamFinished: {
                const data = root.parseResponse(this.text);
                if (data)
                    root.savedProfiles = data.items || [];

            }
        }

    }

    // Reads detailed information about the active connection.
    Process {
        id: detailsProcess

        stdout: StdioCollector {
            onStreamFinished: {
                const data = root.parseResponse(this.text);
                if (data)
                    root.connectionDetails = data.details || {
                };

            }
        }

    }

    // Periodically refreshes network information while the module is active.
    Timer {
        interval: root.refreshInterval
        repeat: true
        running: root.active
        onTriggered: {
            root.refresh();
        }
    }

}
