import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: root
    color: config.colorBg

    readonly property string uiFont: "JetBrainsMono Nerd Font"

    Connections {
        target: sddm
        function onLoginFailed() {
            passwordInput.text = ""
            passwordInput.forceActiveFocus()
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: 360
        height: 380
        radius: 16
        color: config.colorSurface
        border.color: config.colorOutline
        border.width: 1

        ColumnLayout {
            anchors.centerIn: parent
            width: parent.width - 60
            spacing: 20

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 72
                height: 72
                radius: 36
                color: config.colorAccent

                Text {
                    anchors.centerIn: parent
                    text: usernameInput.text.length > 0 ? usernameInput.text.substring(0, 1).toUpperCase() : "?"
                    color: config.colorOnAccent
                    font.pixelSize: 32
                    font.bold: true
                    font.family: root.uiFont
                }
            }

            TextField {
                id: usernameInput
                Layout.fillWidth: true
                placeholderText: "Username"
                text: userModel.lastUser
                color: config.colorFg
                font.family: root.uiFont
                font.pixelSize: 14
                background: Rectangle {
                    color: config.colorBg
                    radius: 8
                    border.width: 1
                    border.color: usernameInput.activeFocus ? config.colorAccent : config.colorOutline
                }
            }

            TextField {
                id: passwordInput
                Layout.fillWidth: true
                placeholderText: "Password"
                echoMode: TextInput.Password
                focus: true
                color: config.colorFg
                font.family: root.uiFont
                font.pixelSize: 14
                background: Rectangle {
                    color: config.colorBg
                    radius: 8
                    border.width: 1
                    border.color: passwordInput.activeFocus ? config.colorAccent : config.colorOutline
                }
                onAccepted: sddm.login(usernameInput.text, passwordInput.text, sessionSelect.currentIndex)
            }

            ComboBox {
                id: sessionSelect
                Layout.fillWidth: true
                model: sessionModel
                textRole: "name"
                currentIndex: sessionModel.lastIndex
                font.family: root.uiFont
                font.pixelSize: 12
                contentItem: Text {
                    leftPadding: 10
                    text: sessionSelect.displayText
                    color: config.colorFg
                    font: sessionSelect.font
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle {
                    color: config.colorBg
                    radius: 8
                    border.width: 1
                    border.color: config.colorOutline
                }
            }

            Button {
                Layout.fillWidth: true
                height: 40
                onClicked: sddm.login(usernameInput.text, passwordInput.text, sessionSelect.currentIndex)
                contentItem: Text {
                    text: "LOGIN"
                    color: config.colorOnAccent
                    font.bold: true
                    font.family: root.uiFont
                    font.pixelSize: 14
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle {
                    color: parent.down ? Qt.darker(config.colorAccent, 1.2) : config.colorAccent
                    radius: 8
                }
            }
        }
    }
}
