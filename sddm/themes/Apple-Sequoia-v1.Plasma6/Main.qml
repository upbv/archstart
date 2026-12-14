import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
//import QtQuick.Shapes 1.17
import org.kde.breeze.components
import "components"


Rectangle {
    width: 640
    height: 480
    LayoutMirroring.enabled: Qt.locale().textDirection === Qt.RightToLeft
    LayoutMirroring.childrenInherit: true
    property int sizeAvatar: 80
    property int longitudMasLarga: 0

    property int implicitCustomWidth: 0
    property ListModel jUser: users.usersList
    property bool firtInteraction: true
    property bool startAnimationNames: false
    property bool authPending: false
    TextConstants {
        id: textConstants
    }
    // hack for disable autostart QtQuick.VirtualKeyboard

    UserModel {
        id: users
    }
    FontLoader {
        id: fontbold
        source: "fonts/SFUIText-Semibold.otf"
    }

    Loader {
        id: inputPanel
        property bool keyboardActive: false
        source: "components/VirtualKeyboard.qml"
    }
    Connections {
        target: sddm
        onLoginSucceeded: {
            authPending = false
        }
        onLoginFailed: {
            authPending = false
            password.placeholderText = textConstants.loginFailed
            password.placeholderTextColor = "white"
            password.text = ""
            loginShake.restart()
            password.forceActiveFocus()
        }
    }

    Image {
        id: wallpaper
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        visible: true
        Binding on source {
            when: config.background !== undefined
            value: config.background
        }

    }



    // Top-right user switcher.  The bottom avatar still opens the theme's
    // built-in user list; this is a second, compact entry point.
    Row {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.rightMargin: 100
        anchors.topMargin: 15

        Item {
            width: 22
            height: 22
            Image {
                id: userSwitch
                height: 22
                width: 22
                source: "images/user.svg"
                fillMode: Image.PreserveAspectFit

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: userSwitch.source = "images/user-hover.svg"
                    onExited: userSwitch.source = "images/user.svg"
                    onClicked: {
                        userSwitch.source = "images/user-pressed.svg"
                        userPopup.open()
                    }
                }
            }

            Popup {
                id: userPopup
                parent: userSwitch
                x: -width + parent.width
                y: parent.height + 8
                width: 260
                height: Math.min(Math.max(jUser.count, 1) * 52 + 16, 396)
                padding: 8
                modal: false
                focus: true
                closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

                background: Rectangle {
                    color: Qt.rgba(0.15, 0.16, 0.19, 0.95)
                    radius: 12
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.15)
                }

                contentItem: ListView {
                    id: userPopupList
                    anchors.fill: parent
                    clip: true
                    model: jUser
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Item {
                        width: ListView.view.width
                        height: 50

                        Rectangle {
                            anchors.fill: parent
                            radius: 8
                            color: userMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
                        }

                        Rectangle {
                            id: userIconMask
                            anchors.left: parent.left
                            anchors.leftMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            width: 38
                            height: 38
                            radius: 19
                            color: "white"
                            visible: false
                        }

                        AnimatedImage {
                            id: userIcon
                            anchors.fill: userIconMask
                            source: model.icon
                            playing: visible
                            sourceSize: Qt.size(38, 38)
                            fillMode: Image.PreserveAspectCrop
                            smooth: true
                            visible: status === Image.Ready
                            layer.enabled: visible
                            layer.effect: OpacityMask {
                                maskSource: userIconMask
                            }
                        }

                        Rectangle {
                            anchors.fill: userIconMask
                            radius: 19
                            color: "#4f9e63"
                            visible: userIcon.status !== Image.Ready

                            Text {
                                anchors.centerIn: parent
                                text: model.name ? model.name.charAt(0).toUpperCase() : "?"
                                color: "white"
                                font.pixelSize: 16
                                font.bold: true
                            }
                        }

                        Column {
                            anchors.left: userIconMask.right
                            anchors.leftMargin: 10
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Text {
                                width: parent.width
                                text: model.name
                                color: "white"
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                width: parent.width
                                text: (model.name === users.finalLoginUserName) ? qsTr("Current user") : qsTr("Switch to")
                                color: Qt.rgba(1, 1, 1, 0.6)
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: userMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                users.lastNameUser = model.name
                                userPopup.close()
                                listuser.visible = false
                                ava.visible = true
                                password.forceActiveFocus()
                            }
                        }
                    }
                }
            }
        }
    }

    Row {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.rightMargin: 40
        anchors.topMargin: 15

        Item {
            width: 22
            height: 22
            Image {
                id: shutdown
                height: 22
                width: 22
                source: "images/system-shutdown.svg"
                fillMode: Image.PreserveAspectFit

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: {
                        shutdown.source = "images/system-shutdown-hover.svg"
                    }
                    onExited: {
                        shutdown.source = "images/system-shutdown.svg"
                    }
                    onClicked: {
                        shutdown.source = "images/system-shutdown-pressed.svg"
                        sddm.powerOff()
                    }
                }
            }
        }
    }

    Row {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.rightMargin: 70
        anchors.topMargin: 15

        Item {
            width: 22
            height: 22
            Image {
                id: reboot
                height: 22
                width: 22
                source: "images/system-reboot.svg"
                fillMode: Image.PreserveAspectFit

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: {
                        reboot.source = "images/system-reboot-hover.svg"
                    }
                    onExited: {
                        reboot.source = "images/system-reboot.svg"
                    }
                    onClicked: {
                        reboot.source = "images/system-reboot-pressed.svg"
                        sddm.reboot()
                    }
                }
            }
        }
    }
    Row {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.rightMargin: 88
        anchors.topMargin: 15

    }
    Row {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.leftMargin: 40
        anchors.topMargin: 15

        ComboBox {
            id: session
            height: 22
            width: 150
            model: sessionModel
            textRole: "name"
            displayText: ""
            currentIndex: sessionModel.lastIndex
            background: Rectangle {
                implicitWidth: parent.width
                implicitHeight: parent.height
                color: "transparent"
            }


            delegate: MenuItem {
                id: menuitems
                width: slistview.width * 4
                text: session.textRole ? (Array.isArray(session.model) ? modelData[session.textRole] : model[session.textRole]) : modelData
                highlighted: session.highlightedIndex === index
                hoverEnabled: session.hoverEnabled
                onClicked: {
                    session.currentIndex = index
                    slistview.currentIndex = index
                    session.popup.close()
                }
            }
            indicator: Rectangle{
                anchors.left: parent.left
                anchors.leftMargin: 9
                height: parent.height
                width: 22
                color: "transparent"
                Image{
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: width
                    fillMode: Image.PreserveAspectFit
                    source: "images/conf.svg"
                }
            }
            popup: Popup {
                width: parent.width
                implicitHeight: slistview.contentHeight
                margins: 0
                contentItem: ListView {
                    id: slistview
                    clip: true
                    anchors.fill: parent
                    model: session.model
                    spacing: 0
                    highlightFollowsCurrentItem: true
                    currentIndex: session.highlightedIndex
                    delegate: session.delegate
                }
            }

        }
    }

    BrightnessContrast {
        anchors.fill: parent
        source: wallpaper
        brightness: 0
        contrast: 0.3
        layer.enabled: true
        layer.effect: OpacityMask {
            maskSource: identclock
        }
    }
    FastBlur {
        anchors.fill: parent
        source: wallpaper
        radius: 32
        visible: listuser.visible ? false : true
        layer.enabled: true
        layer.effect: OpacityMask {
            maskSource: maskOfBlur
        }
    }
    Rectangle {
        id: maskOfBlur
        anchors.fill: parent
        color: "transparent"
        visible: false
        Rectangle {
            implicitWidth: 250
            implicitHeight: 32
            color: "#000"
            radius: 15
            anchors.bottom:  parent.bottom
            anchors.bottomMargin: baseOfUserDialog.anchors.bottomMargin + password.anchors.bottomMargin
            anchors.horizontalCenter: parent.horizontalCenter
        }
    }
    Item {
        id: identclock
        width: parent.width
        height: parent.height
        opacity: 0.8
        Rectangle {
            height: 300
            width: 400
            anchors.horizontalCenter: parent.horizontalCenter
            color: "transparent"
            Clock {
                id: clock
                visible: true
                anchors.topMargin: 100
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
            }
        }
    }


    Rectangle {
        id: baseOfUserDialog
        width: listuser.visible ? listuser.width > password.width ? listuser.width + (listuser.spacing*userModel.count) : password.width : password.width
        height: listuser.visible ? listuser.height + password.height + greetingLabel.height + password.height + password.anchors.bottomMargin + 10 : sizeAvatar + password.height + greetingLabel.height + password.height + password.anchors.bottomMargin +10
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 40
        color: "transparent"

        // mksddm-shake-begin
        transform: Translate {
            id: loginTranslate
        }

        SequentialAnimation {
            id: loginShake
            NumberAnimation { target: loginTranslate; property: "x"; from: 0; to: -12; duration: 45; easing.type: Easing.InOutQuad }
            NumberAnimation { target: loginTranslate; property: "x"; from: -12; to: 12; duration: 90; easing.type: Easing.InOutQuad }
            NumberAnimation { target: loginTranslate; property: "x"; from: 12; to: -8; duration: 70; easing.type: Easing.InOutQuad }
            NumberAnimation { target: loginTranslate; property: "x"; from: -8; to: 0; duration: 55; easing.type: Easing.InOutQuad }
        }
        // mksddm-shake-end

        Column {
            id: sectionLogin
            height: parent.height
            width: parent.width

            ListView {
                id: listuser
                width: implicitCustomWidth + sizeAvatar*.9
                height: ((sizeAvatar*.9) + 10)*userModel.count
                model: jUser
                verticalLayoutDirection: ListView.BottomToTop
                anchors.left: parent.left
                anchors.leftMargin: ((parent.width/2) - (sizeAvatar*.9)/2)+5
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: usernametext.top
                anchors.bottomMargin: -10
                visible: false
                currentIndex: userModel.lastIndex

                delegate: Item {
                    height: sizeAvatar*.9
                    width: nameList.implicitWidth + height + contentFullUser.spacing
                    Row {
                        id: contentFullUser
                        height: parent.height - 10
                        width: parent.width + spacing
                        spacing: 10
                        anchors.top: parent.top
                        Rectangle {
                            id: maskByList
                            width: sizeAvatar*.9
                            height: width
                            color: "black"
                            visible: false
                            radius: height/2
                        }
                        AnimatedImage {
                            id: avaList
                            source: model.icon
                            playing: listuser.visible
                            height: parent.height
                            width: height
                            fillMode: Image.PreserveAspectFit
                            layer.enabled: true
                            layer.effect: OpacityMask {
                                maskSource: maskByList
                            }

                        }

                        Text {
                            id: nameList
                            text: model.name
                            color: "white"  // Asegúrate de que el texto sea visible sobre el fondo
                            font.bold: true
                            visible: !startAnimationNames
                            font.pixelSize: 14
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                    Rectangle {
                        id: resalt
                        color: "#ff991c"
                        width: parent.width/3.5
                        height: width
                        radius: width/2
                        border.color: "white"
                        border.width: width/14
                        visible: model.name === users.finalLoginUserName
                        anchors.bottom: parent.bottom
                        anchors.right: parent.right
                        Image {
                            id: palomita
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: parent.width*.6
                            height: width
                            source: "images/palomita.svg"
                            sourceSize: Qt.size(width, width)
                            fillMode: Image.PreserveAspectFit
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                    MouseArea {
                        anchors.fill: contentFullUser
                        onClicked: {
                            listuser.visible = !listuser.visible
                            ava.visible = !ava.visible
                            users.lastNameUser = nameList.text
                        }
                    }
                    Component.onCompleted: {
                        implicitCustomWidth = nameList.implicitWidth > implicitCustomWidth ? nameList.implicitWidth : implicitCustomWidth
                    }
                }
                Behavior on opacity {  // Comportamiento animado para la opacidad
                    NumberAnimation {
                        duration: 300
                        easing.type: Easing.InOutQuad
                    }
                }

                states: [
                    State {
                        name: "visible"
                        when: listuser.visible
                        PropertyChanges {
                            target: listuser
                            opacity: 1
                        }
                    },
                    State {
                        name: "hidden"
                        when: !listuser.visible
                        PropertyChanges {
                            target: listuser
                            opacity: 0
                        }
                    }
                ]

                transitions: [
                    Transition {
                        from: "hidden"
                        to: "visible"
                        NumberAnimation {
                            target: listuser
                            property: "y"
                            duration: 300
                            easing.type: Easing.OutBounce
                            from: listuser.y + 20
                            to: listuser.y
                        }
                    },
                    Transition {
                        from: "visible"
                        to: "hidden"
                        NumberAnimation {
                            target: listuser
                            property: "y"
                            duration: 300
                            easing.type: Easing.InQuad
                            from: listuser.y
                            to: listuser.y + 20
                        }
                    }
                ]


            }



            Rectangle {
                id: mask
                width: sizeAvatar
                height: sizeAvatar
                radius: sizeAvatar/2
                visible: false
            }

            // No mask-based drop shadow: Qt5Compat's DropShadow renders the
            // white avatar mask itself, which would put a white disc behind
            // transparent PNG/GIF avatars. OpacityMask below still clips the
            // avatar to a circle.
            AnimatedImage {
                id: ava
                // QQuickAnimatedImage turns itself off when the source is a
                // still image. Referencing source in the binding forces a
                // re-evaluation when another user is selected, so switching
                // back to a GIF (e.g. from the top-right user popup) restarts
                // playback even though `visible` never changed.
                playing: visible && String(source) !== ""
                width: sizeAvatar
                height: sizeAvatar
                visible: true
                fillMode: Image.PreserveAspectCrop
                anchors.horizontalCenter: parent.horizontalCenter

                layer.enabled: true
                layer.effect: OpacityMask {
                    maskSource: mask
                }
                source: users.lastUrlAvatar || ("/var/lib/AccountsService/icons/" + users.finalLoginUserName)
                onStatusChanged: if (status === Image.Error) source = "images/.face.icon"
                MouseArea {
                    anchors.fill: ava
                    onClicked: {
                        listuser.visible = true
                        ava.visible = false
                    }
                }

            }

            Text {
                id: usernametext
                text: users.finalLoginUserName
                anchors.top: parent.top
                anchors.topMargin: listuser.visible ? listuser.height + 20 : sizeAvatar + 20
                anchors.horizontalCenter: parent.horizontalCenter
                font.pixelSize: 20
                font.family: fontbold.name
                font.capitalization: Font.Capitalize
                font.weight: Font.DemiBold
                visible: listuser.visible ? false : true
                color: "white"
                layer.enabled: true
                layer.effect: DropShadow {
                    horizontalOffset: 1
                    verticalOffset: 1
                    radius: 10
                    samples: 25
                    color: "#26000000"
                }
            }
            Text  {
                id: demo
                //font.pixelSize:
                text: textConstants.password
                font.weight: Font.DemiBold
                visible: false
            }
            TextField {
                id: password
                horizontalAlignment: TextInput.AlignHCenter
                opacity: authPending ? 0.45 : 1
                Behavior on opacity { NumberAnimation { duration: 120 } }
                onTextChanged: authPending = false

                property var vtext: TextInput.Password

                anchors.bottom: parent.bottom
                anchors.bottomMargin: greetingLabel.height*2
                height: 32
                width: 250
                color: "#fff"
                placeholderTextColor: "#66FFFFFF"
                echoMode: TextInput.Password
                focus: true
                font.weight: Font.DemiBold
                placeholderText: textConstants.password
                visible: listuser.visible ? false : true


                onAccepted: {
                    authPending = true
                    sddm.login(users.finalLoginUserName, password.text,
                                       session.currentIndex)
                }

                background: Rectangle {

                    implicitWidth: parent.width
                    implicitHeight: parent.height
                    color: "#fff"
                    opacity: 0.2
                    radius: 15
                }

                Image {
                    id: caps
                    width: 24
                    height: 24
                    opacity: 0
                    state: keyboard.capsLock ? "activated" : ""
                    anchors.right: password.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.rightMargin: 10
                    fillMode: Image.PreserveAspectFit
                    source: "images/capslock.svg"
                    sourceSize.width: 24
                    sourceSize.height: 24

                    states: [
                        State {
                            name: "activated"
                            PropertyChanges {
                                target: caps
                                opacity: 1
                            }
                        },
                        State {
                            name: ""
                            PropertyChanges {
                                target: caps
                                opacity: 0
                            }
                        }
                    ]

                    transitions: [
                        Transition {
                            to: "activated"
                            NumberAnimation {
                                target: caps
                                property: "opacity"
                                from: 0
                                to: 1
                                duration: imageFadeIn
                            }
                        },

                        Transition {
                            to: ""
                            NumberAnimation {
                                target: caps
                                property: "opacity"
                                from: 1
                                to: 0
                                duration: imageFadeOut
                            }
                        }
                    ]
                }
            }
            Label {
                id: greetingLabel
                text: textConstants.promptPassword
                color: "#fff"
                style: Text.Normal
                visible: listuser.visible ? false : true

                styleColor: "transparent"
                font.pointSize:8
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                font.bold: true
            }
        }



        Keys.onPressed: {
            if (event.key === Qt.Key_Return
                || event.key === Qt.Key_Enter) {
                sddm.login(users.finalLoginUserName, password.text,
                           session.currentIndex)
                event.accepted = true
                }
        }

    }
}

