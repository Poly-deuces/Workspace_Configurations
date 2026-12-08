import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window

import org.kde.kirigami as Kirigami
import org.kde.ksysguard.faces as Faces
import org.kde.plasma.plasma5support as Plasma5Support

Faces.SensorFace {
    id: root

    property string metric: "usage"

    property var cpuCache: null
    property var ramCache: null

    property string pendingSource: ""
    property string pendingMetric: ""
    property string errorText: ""

    property int serial: 0
    property bool ready: false
    property bool fresh: false

    readonly property var entries:
        metric === "memory" ? ramCache : cpuCache

    readonly property bool popupVisible:
        root.visible &&
        !!root.Window.window &&
        root.Window.window.visible

    Layout.minimumWidth: Kirigami.Units.gridUnit * 12
    Layout.minimumHeight: Kirigami.Units.gridUnit * 8

    Component.onCompleted: ready = true

    onPopupVisibleChanged: {
        fresh = false
        console.log(
            "CompactText: popup visible", popupVisible
        )
    }

    onMetricChanged: {
        fresh = false
        errorText = ""

        if (ready && popupVisible)
            requestSnapshot()
    }

    // Snapshot Reader

    function requestSnapshot() {
        if (!ready || !popupVisible || pendingSource !== "")
            return

        const body = metric === "memory"
            ? "ps -ww -e -o pid=,rss=,comm= --sort=-rss"
            : "env HOME=/dev/null XDG_CONFIG_HOME=/dev/null "
              + "top -b -d 0.5 -n 2 -w 512 -o +%CPU"

        pendingMetric = metric

        pendingSource =
            "env LC_ALL=C COMPACTTEXT_REQUEST="
            + Date.now() + "_" + (++serial)
            + " /bin/sh -c 'printf \"SELF %s\\n\" \"$$\"; exec "
            + body + "'"

        console.log(
            "CompactText: snapshot", pendingMetric
        )

        executable.connectSource(pendingSource)
    }

    Plasma5Support.DataSource {
        id: executable

        engine: "executable"
        connectedSources: []

        onNewData: function(source, data) {
            if (source !== root.pendingSource
                || data["exit code"] === undefined)
                return

            const sampledMetric = root.pendingMetric

            disconnectSource(source)

            root.pendingSource = ""

            try {
                if (Number(data["exit code"]) !== 0)
                    throw new Error(String(data.stderr))

                const output = String(data.stdout || "")

                const rows = sampledMetric === "memory"
                    ? root.parseRAM(output)
                    : root.parseCPU(output)

                if (sampledMetric === "memory")
                    root.ramCache = rows
                else
                    root.cpuCache = rows

                if (sampledMetric === root.metric) {
                    root.errorText = ""
                    root.fresh = root.popupVisible
                }

            } catch (error) {
                root.errorText = String(error)
                console.warn("CompactText:", error)
            }

            if (root.popupVisible
                && sampledMetric !== root.metric) {
                root.requestSnapshot()
            }
        }
    }

    // CPU snapshot parser

    function parseCPU(output) {
        let rows = []
        let headerCount = 0
        let cpuColumn = -1
        let commandColumn = -1
        let pidColumn = -1

        const self = output.match(/^SELF (\d+)/)
        const selfPid = self ? self[1] : ""

        for (let line of output.split("\n")) {
            const fields = line.trim().split(/\s+/)

            if (fields.includes("PID")
                && fields.includes("%CPU")
                && fields.includes("COMMAND")) {

                headerCount++
                rows = []

                pidColumn = fields.indexOf("PID")
                cpuColumn = fields.indexOf("%CPU")
                commandColumn = fields.indexOf("COMMAND")

                continue
            }

            if (headerCount < 2
                || fields.length <= commandColumn
                || !/^\d+$/.test(fields[pidColumn]))
                continue

            if (fields[pidColumn] === selfPid)
                continue

            const value = Number(fields[cpuColumn])

            if (!Number.isFinite(value) || value <= 0)
                continue

            rows.push({
                name: fields.slice(commandColumn).join(" "),
                value: value,
                formatted: value.toFixed(1) + "%"
            })
        }

        if (headerCount < 2)
            throw new Error("Incomplete CPU snapshot")

        return rows
            .sort((a, b) => b.value - a.value)
            .slice(0, 5)
    }

    // RAM snapshot parser

    function parseRAM(output) {
        const rows = []

        const self = output.match(/^SELF (\d+)/)
        const selfPid = self ? self[1] : ""

        for (let line of output.split("\n")) {
            const match = line.trim().match(
                /^(\d+)\s+(\d+)\s+(.+)$/
            )

            if (!match || match[1] === selfPid)
                continue

            const kib = Number(match[2])

            if (kib <= 0)
                continue

            rows.push({
                name: match[3],
                value: kib,
                formatted: formatMemory(kib)
            })
        }

        return rows
            .sort((a, b) => b.value - a.value)
            .slice(0, 5)
    }

    function formatMemory(kib) {
        if (kib >= 1048576)
            return (kib / 1048576).toFixed(2) + " GiB"

        return (kib / 1024).toFixed(1) + " MiB"
    }

    // On-demand scheduling

    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true

        running: root.ready && root.popupVisible

        onTriggered: root.requestSnapshot()
    }

    // Popup UI

    contentItem: ColumnLayout {
        spacing: 6

        Label {
            Layout.fillWidth: true
            font.bold: true

            text: (
                root.metric === "memory"
                ? "RAM Usage" : "CPU Usage"
            ) + (
                root.entries !== null && !root.fresh
                ? " · cached" : ""
            )
        }

        Kirigami.Separator {
            Layout.fillWidth: true
        }

        Repeater {
            model: root.entries || []

            RowLayout {
                required property var modelData

                Layout.fillWidth: true

                Label {
                    text: modelData.name
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Label {
                    text: modelData.formatted
                }
            }
        }

        Label {
            visible: root.entries === null
                && root.errorText === ""

            text: "Collecting data..."
            opacity: 0.6
        }

        Label {
            visible: root.entries !== null
                && root.entries.length === 0

            text: "No active processes"
            opacity: 0.6
        }

        Label {
            visible: root.errorText !== ""
            text: root.errorText
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Item {
            Layout.fillHeight: true
        }
    }
}
