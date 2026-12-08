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
