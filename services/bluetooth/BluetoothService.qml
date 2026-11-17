/**
 * BluetoothService.qml
 * ------------------------------------------------------------
 * Manages Bluetooth state and backend operations. Retrieves Bluetooth devices
 * through bluetooth_backend.py.
 *
 * HOW TO MODIFY:
 * - Change refreshInterval to adjust normal status polling.
 * - Change scanRefreshInterval to adjust discovery updates.
 * - Change scanDuration to adjust the scan timeout.
 * - To extend it:
 *     1. Add new commands to bluetooth_backend.py.
 *     2. Add corresponding methods to this service.
 *     3. Connect the methods through Bluetooth.qml.
 *
 * NOTE:
 * - Status and device actions use separate processes.
 * - Scanning uses its own long-running bluetoothctl process.
 * - Device lists are refreshed while discovery is active.
 */

import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    // Controls whether the Bluetooth page is active.
    property bool active: false
    // Controls normal and discovery refresh intervals.
    property int refreshInterval: 5000
    property int scanRefreshInterval: 2000
    // Controls the maximum discovery duration.
    property int scanDuration: 15000
    // Resolves the Python backend location.
    readonly property string scriptPath: Qt.resolvedUrl("scripts/bluetooth_backend.py").toString().replace("file://", "")
    // Stores Bluetooth adapter state.
    property bool powered: false
    property bool scanning: false
    // Indicates whether a device action is running.
    property bool busy: false
    // Stores Bluetooth device lists.
    property var connectedDevices: []
    property var savedDevices: []
    property var availableDevices: []
    // Stores backend messages.
    property string errorMessage: ""
    property string infoMessage: ""
    // Tracks whether a status refresh should run afterward.
    property bool refreshPending: false
    // Tracks the current device action.
    property string currentAction: ""
    // Indicates whether the service has received valid status.
    property bool initialized: false

    // Retrieves the current Bluetooth state.
    function refresh() {
        if (!active)
            return ;

        if (statusProcess.running) {
            refreshPending = true;
            return ;
        }
        statusProcess.running = true;
    }

    // Executes a Bluetooth adapter or device action.
    function runAction(action, address) {
        if (busy || actionProcess.running)
            return ;

        const args = ["python3", scriptPath, "action", action];
        if (address)
            args.push(address);

        currentAction = action;
        busy = true;
        infoMessage = "";
        actionProcess.command = args;
        actionProcess.running = true;
    }

    // Enables or disables the Bluetooth adapter.
    function setPowered(enabled) {
        if (!enabled && scanning)
            stopScan();

        runAction(enabled ? "on" : "off");
    }

    // Starts Bluetooth device discovery.
    function startScan() {
        if (!powered || scanning || scanProcess.running)
            return ;

        errorMessage = "";
        infoMessage = "";
        scanProcess.running = true;
        scanTimer.restart();
        // Requests status immediately after starting discovery.
        refresh();
    }

    // Stops Bluetooth device discovery.
    function stopScan() {
        scanTimer.stop();
        if (scanProcess.running)
            scanProcess.running = false;

        // Explicitly requests BlueZ to stop discovery.
        runAction("scan-off");
    }

    // Connects to a paired Bluetooth device.
    function connectDevice(address) {
        runAction("connect", address);
    }

    // Disconnects a connected Bluetooth device.
    function disconnectDevice(address) {
        runAction("disconnect", address);
    }

    // Pairs with an available Bluetooth device.
    function pairDevice(address) {
        runAction("pair", address);
    }

    // Removes a paired Bluetooth device.
    function forgetDevice(address) {
        runAction("forget", address);
    }

    // Starts and stops status polling with the Bluetooth page.
    onActiveChanged: {
        if (active) {
            refresh();
        } else {
            scanTimer.stop();
            if (scanProcess.running)
                scanProcess.running = false;

            if (scanning)
                stopScan();

        }
    }

    // Refreshes Bluetooth status periodically.
    Timer {
        id: refreshTimer

        interval: root.scanning ? root.scanRefreshInterval : root.refreshInterval
        repeat: true
        running: root.active
        onTriggered: root.refresh()
    }

    // Stops discovery after the configured duration.
    Timer {
        id: scanTimer

        interval: root.scanDuration
        repeat: false
        onTriggered: root.stopScan()
    }

    // Retrieves Bluetooth status independently of device actions.
    Process {
        id: statusProcess

        command: ["python3", root.scriptPath, "status"]
        // Runs a pending refresh after the current one finishes.
        onRunningChanged: {
            if (!running && root.refreshPending) {
                root.refreshPending = false;
                root.refresh();
            }
        }

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(this.text.trim());
                    if (data.success === false) {
                        root.errorMessage = data.error || "Bluetooth status failed";
                        return ;
                    }
                    root.powered = data.powered === true;
                    root.scanning = data.scanning === true;
                    root.connectedDevices = data.connected || [];
                    root.savedDevices = data.saved || [];
                    root.availableDevices = data.available || [];
                    root.initialized = true;
                    root.errorMessage = "";
                } catch (error) {
                    root.errorMessage = "Failed to read Bluetooth status";
                    console.warn("BluetoothService status:", error, this.text);
                }
            }
        }

    }

    // Executes adapter and device management commands.
    Process {
        id: actionProcess

        // Refreshes device state when an action finishes.
        onRunningChanged: {
            if (!running && root.busy) {
                root.busy = false;
                root.currentAction = "";
                root.refresh();
            }
        }

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(this.text.trim());
                    if (data.success === false) {
                        root.errorMessage = data.error || "Bluetooth action failed";
                    } else {
                        root.errorMessage = "";
                        root.infoMessage = data.message || "";
                    }
                } catch (error) {
                    root.errorMessage = "Failed to read Bluetooth action response";
                }
            }
        }

    }

    // Runs Bluetooth discovery in a separate process.
    Process {
        id: scanProcess

        command: ["bluetoothctl", "--timeout", "15", "scan", "on"]
        // Refreshes the device list after discovery ends.
        onRunningChanged: {
            if (!running) {
                scanTimer.stop();
                if (root.active)
                    root.refresh();

            }
        }
    }

}
