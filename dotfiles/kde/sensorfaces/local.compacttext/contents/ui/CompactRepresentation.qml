/*
    SPDX-FileCopyrightText: 2019 Marco Martin <mart@kde.org>
    SPDX-FileCopyrightText: 2019 David Edmundson <davidedmundson@kde.org>
    SPDX-FileCopyrightText: 2019 Arjen Hiemstra <ahiemstra@heimr.nl>

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.ksysguard.sensors as Sensors
import org.kde.ksysguard.faces as Faces

Faces.CompactSensorFace {
    id: root

    property int textSize: 13
    property int sensorSpacing: 10

    readonly property var panelMouseArea: {
        let item = root.parent

        for (let depth = 0; item && depth < 4; depth++) {
            for (let child of item.children) {
                if (typeof child.mouseX === "number"
                    && typeof child.containsMouse === "boolean"
                    && child.acceptedButtons !== undefined) {
                    return child
                }
            }
            item = item.parent
        }

        return null
    }

    Connections {
        target: root.panelMouseArea

        function onPressed(mouse) {
            for (let i = 0; i < repeater.count; i++) {
                const label = repeater.itemAt(i)

                if (!label)
                    continue

                const p = label.mapFromItem(
                    root.panelMouseArea,
                    mouse.x, mouse.y
                )

                if (p.x < 0 || p.x > label.width)
                    continue

                const id = label.modelData.toLowerCase()
                const name = label.text.toLowerCase()

                let metric = ""

                if (id.startsWith("memory/")
                    || id.startsWith("mem/")
                    || name.startsWith("ram ")) {
                    metric = "memory"
                } else if (
                    (id.startsWith("cpu/")
                    && id.includes("usage"))
                    || name.startsWith("cpu ")
                ) {
                    metric = "usage"
                }

                if (metric !== "") {
                    const popup =
                        root.controller.fullRepresentation

                    if (popup)
                        popup.metric = metric

                    console.log(
                        "CompactText: selected", metric
                    )
                }

                break
            }
        }
    }

    Layout.minimumWidth: horizontalFormFactor
        ? Math.max(layout.implicitWidth, defaultMinimumSize)
        : defaultMinimumSize

    Layout.preferredWidth: horizontalFormFactor
        ? Layout.minimumWidth : -1

    Layout.maximumWidth: horizontalFormFactor
        ? Layout.minimumWidth : -1

    contentItem: GridLayout {
        id: layout

        columns: root.verticalFormFactor
            ? 1 : Math.max(1, repeater.count)

        columnSpacing: root.sensorSpacing
        rowSpacing: 2

        Repeater {
            id: repeater

            model: root.controller.highPrioritySensorIds

            Label {
                required property string modelData

                Layout.fillWidth: false
                Layout.alignment: Qt.AlignVCenter

                font.pixelSize: root.textSize
                color: Kirigami.Theme.textColor
                textFormat: Text.PlainText

                text: (
                    root.controller.sensorLabels[modelData]
                    || sensor.shortName
                    || sensor.name
                ) + " " + sensor.formattedValue

                Sensors.Sensor {
                    id: sensor

                    sensorId: modelData

                    updateRateLimit:
                        root.controller.updateRateLimit
                }
            }
        }
    }
}
