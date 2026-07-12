pragma Singleton

import QtQuick
import Quickshell.Io
import "../StateService"

Item {
    id: service

    property bool ready: false
    property string status: "starting"
    property string lastError: ""
    property string scriptPath: Qt.resolvedUrl("../../scripts/bluetooth-agent.py").toString().replace("file://", "")
    property var pendingRequest: null
    property var displayRequest: null

    signal event(var payload)

    function handleLine(line) {
        let text = line.trim()
        if (text.length === 0)
            return

        let payload
        try {
            payload = JSON.parse(text)
        } catch (error) {
            lastError = `Invalid agent JSON: ${error}`
            console.log(lastError, text)
            return
        }

        event(payload)

        if (payload.type === "ready") {
            ready = true
            status = "ready"
            lastError = ""
        } else if (payload.type === "request") {
            pendingRequest = payload
            status = "waiting"
            StateService.bluetoothOpen = true
        } else if (payload.type === "display") {
            displayRequest = payload
        } else if (payload.type === "accepted" || payload.type === "rejected" || payload.type === "request-expired" || payload.type === "canceled") {
            if (pendingRequest && pendingRequest.id === payload.id)
                pendingRequest = null
            if (payload.type !== "accepted")
                lastError = payload.type
            status = ready ? "ready" : status
        } else if (payload.type === "error") {
            lastError = payload.message || "Agent error"
        } else if (payload.type === "released" || payload.type === "stopping") {
            ready = false
            status = payload.type
        }
    }

    function accept(value) {
        if (!pendingRequest)
            return

        let command = {
            id: pendingRequest.id,
            action: "accept"
        }

        if (value !== undefined)
            command.value = value

        agentProcess.write(JSON.stringify(command) + "\n")
        pendingRequest = null
        status = "replying"
    }

    function reject() {
        if (!pendingRequest)
            return

        agentProcess.write(JSON.stringify({
            id: pendingRequest.id,
            action: "reject"
        }) + "\n")
        pendingRequest = null
        status = "replying"
    }

    Process {
        id: agentProcess
        command: ["python3", service.scriptPath]
        running: true
        stdinEnabled: true

        stdout: SplitParser {
            onRead: data => service.handleLine(data)
        }

        stderr: SplitParser {
            onRead: data => {
                let text = data.trim()
                if (text.length > 0) {
                    service.lastError = text
                    console.log(`bluetooth-agent: ${text}`)
                }
            }
        }

        onStarted: {
            service.status = "starting"
        }

        onExited: (exitCode, exitStatus) => {
            service.ready = false
            service.status = `exited ${exitCode}`
        }
    }
}
