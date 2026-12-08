import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    anchors.fill: parent

    signal backRequested()
    signal gameStartRequested()

    property int maxTeams: 8
    property int memorizeTime: 10
    property int mismatchTime: 1

    // Gameplay 화면에 전달할 팀 정보를 일반 JavaScript 배열로 반환
    function getTeams() {
        var result = []
        for (var i = 0; i < teamModel.count; i++) {
            var team = teamModel.get(i)
            result.push({
                name: team.teamName,
                emoji: team.teamEmoji,
                color: team.teamColor,
                score: 0
            })
        }
        return result
    }

    property var emojiOptions: [
        "👑", "⭐", "🐟", "🐑",
        "🦁", "🕊️", "🌈", "🔥",
        "🌻", "🦋", "🐬", "🌳"
    ]

    property var colorOptions: [
        "#F05A8D",
        "#39BDF8",
        "#55C878",
        "#F28A45",
        "#A875E8",
        "#F5C84C",
        "#E66B5B",
        "#54B6A8"
    ]

    ListModel {
        id: teamModel

        ListElement {
            teamName: "A팀"
            teamEmoji: "👑"
            teamColor: "#F05A8D"
        }

        ListElement {
            teamName: "B팀"
            teamEmoji: "⭐"
            teamColor: "#39BDF8"
        }

        ListElement {
            teamName: "C팀"
            teamEmoji: "🐟"
            teamColor: "#55C878"
        }

        ListElement {
            teamName: "D팀"
            teamEmoji: "🐑"
            teamColor: "#F28A45"
        }
    }

    property int selectedTeamIndex: 0

    function firstAvailableEmoji() {
        for (var i = 0; i < emojiOptions.length; i++) {
            var candidate = emojiOptions[i]
            var used = false

            for (var j = 0; j < teamModel.count; j++) {
                if (teamModel.get(j).teamEmoji === candidate) {
                    used = true
                    break
                }
            }

            if (!used)
                return candidate
        }

        return emojiOptions[0]
    }

    function firstAvailableColor() {
        for (var i = 0; i < colorOptions.length; i++) {
            var candidate = colorOptions[i]
            var used = false
            for (var j = 0; j < teamModel.count; j++) {
                if (teamModel.get(j).teamColor === candidate) {
                    used = true
                    break
                }
            }
            if (!used)
                return candidate
        }
        return colorOptions[0]
    }

    // 팀 이모지 선택 창
    Popup {
        id: emojiPopup

        width: 340
        height: 310
        x: (root.width - width) / 2
        y: (root.height - height) / 2
        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        background: Rectangle {
            radius: 18
            color: "#102D4C"
            border.color: root.gold
            border.width: 2
        }

        contentItem: ColumnLayout {
            spacing: 14

            Label {
                Layout.fillWidth: true
                text: "팀 이모지 선택"
                color: root.ivory
                font.pixelSize: 20
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
            }

            GridLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                columns: 4
                rowSpacing: 8
                columnSpacing: 8

                Repeater {
                    model: root.emojiOptions

                    delegate: Rectangle {
                        required property var modelData

                        property bool usedByAnotherTeam: {
                            for (var i = 0; i < teamModel.count; i++) {
                                if (i !== root.selectedTeamIndex &&
                                    teamModel.get(i).teamEmoji === modelData) {
                                    return true
                                }
                            }
                            return false
                        }

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 10
                        color: usedByAnotherTeam ? "#142A40" : "#193D5D"
                        border.color: usedByAnotherTeam ? "#34465A" : "#52799F"
                        opacity: usedByAnotherTeam ? 0.4 : 1.0

                        Column {
                            anchors.centerIn: parent
                            spacing: 2

                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData
                                font.pixelSize: 30
                            }

                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                visible: usedByAnotherTeam
                                text: "사용 중"
                                color: root.muted
                                font.pixelSize: 10
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: !usedByAnotherTeam
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ForbiddenCursor

                            onClicked: {
                                if (root.selectedTeamIndex >= 0 &&
                                    root.selectedTeamIndex < teamModel.count) {
                                    teamModel.setProperty(
                                        root.selectedTeamIndex,
                                        "teamEmoji",
                                        modelData
                                    )
                                }
                                emojiPopup.close()
                            }
                        }
                    }
                }
            }

            Button {
                hoverEnabled: false
                Layout.fillWidth: true
                text: "닫기"
                onClicked: emojiPopup.close()
            }
        }
    }

    // 팀 색상 선택 창
    Popup {
        id: colorPopup
        width: 340
        height: 310
        x: (root.width - width) / 2
        y: (root.height - height) / 2
        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        background: Rectangle {
            radius: 18
            color: "#102D4C"
            border.color: root.gold
            border.width: 2
        }

        contentItem: ColumnLayout {
            spacing: 14

            Label {
                Layout.fillWidth: true
                text: "팀 색상 선택"
                color: root.ivory
                font.pixelSize: 20
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
            }

            GridLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                columns: 4
                rowSpacing: 10
                columnSpacing: 10

                Repeater {
                    model: root.colorOptions

                    delegate: Rectangle {
                        required property var modelData

                        property bool usedByAnotherTeam: {
                            for (var i = 0; i < teamModel.count; i++) {
                                if (i !== root.selectedTeamIndex &&
                                    teamModel.get(i).teamColor === modelData)
                                    return true
                            }
                            return false
                        }

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 10
                        color: modelData
                        border.width: 3
                        border.color: usedByAnotherTeam ? "#52617A" : "#FFF4D9"
                        opacity: usedByAnotherTeam ? 0.35 : 1.0

                        Label {
                            anchors.centerIn: parent
                            visible: usedByAnotherTeam
                            text: "사용 중"
                            color: "#FFFFFF"
                            font.pixelSize: 10
                            font.bold: true
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: !usedByAnotherTeam
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ForbiddenCursor
                            onClicked: {
                                if (root.selectedTeamIndex >= 0 &&
                                    root.selectedTeamIndex < teamModel.count) {
                                    teamModel.setProperty(root.selectedTeamIndex,
                                                          "teamColor", modelData)
                                }
                                colorPopup.close()
                            }
                        }
                    }
                }
            }

            Button {
                hoverEnabled: false
                Layout.fillWidth: true
                text: "닫기"
                onClicked: colorPopup.close()
            }
        }
    }

    readonly property color navy: "#061A35"
    readonly property color panelColor: "#102D4C"
    readonly property color gold: "#F5C75E"
    readonly property color ivory: "#FFF4D9"
    readonly property color muted: "#A9BED3"

    Rectangle {
        anchors.fill: parent

        gradient: Gradient {
            GradientStop { position: 0.0; color: "#061A35" }
            GradientStop { position: 0.55; color: "#092746" }
            GradientStop { position: 1.0; color: "#04152D" }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 32
        spacing: 18

        // 제목 영역
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 5

            Label {
                text: "Memory Game - Discipleship School"
                color: ivory
                font.pixelSize: 18
                font.bold: true
                Layout.alignment: Qt.AlignHCenter
            }

            Label {
                text: "TEAM SETUP"
                color: gold
                font.pixelSize: 42
                font.bold: true
                Layout.alignment: Qt.AlignHCenter
            }

            Label {
                text: "팀을 구성하고 게임 설정을 확인하세요."
                color: ivory
                font.pixelSize: 18
                Layout.alignment: Qt.AlignHCenter
            }
        }

        // 본문
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 20

            // 팀 구성 패널
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1.2
                radius: 24
                color: "#102D4C"
                border.color: "#52799F"
                border.width: 2

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 14

                    Label {
                        text: "① 팀 구성"
                        color: ivory
                        font.pixelSize: 25
                        font.bold: true
                    }

                    Label {
                        text: "게임에 참여할 팀을 구성하세요. (1팀 ~ 8팀)"
                        color: muted
                        font.pixelSize: 14
                    }

                    // 팀 목록
                    ListView {
                        id: teamList

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 9
                        model: teamModel

                        delegate: Rectangle {
                            width: teamList.width
                            height: 64
                            radius: 14

                            color: index === root.selectedTeamIndex
                                   ? "#294969"
                                   : "#183653"

                            border.width: index === root.selectedTeamIndex ? 2 : 1
                            border.color: index === root.selectedTeamIndex
                                          ? gold
                                          : "#345875"

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 10

                                Label {
                                    text: "⠿"
                                    color: muted
                                    font.pixelSize: 20
                                }

                                Rectangle {
                                    Layout.preferredWidth: 42
                                    Layout.preferredHeight: 42
                                    radius: 10
                                    color: "#FFF1D4"

                                    Label {
                                        anchors.centerIn: parent
                                        text: teamEmoji
                                        font.pixelSize: 25
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.selectedTeamIndex = index
                                            emojiPopup.open()
                                        }
                                    }
                                }

                                TextField {
                                    Layout.fillWidth: true
                                    text: teamName
                                    color: ivory
                                    font.pixelSize: 17
                                    horizontalAlignment: TextInput.AlignHCenter
                                    selectByMouse: true

                                    background: Rectangle {
                                        radius: 8
                                        color: "#071C33"
                                        border.color: "#7195B5"
                                    }

                                    onTextEdited: {
                                        teamModel.setProperty(index, "teamName", text)
                                    }

                                    onActiveFocusChanged: {
                                        if (activeFocus)
                                            root.selectedTeamIndex = index
                                    }
                                }

                                Rectangle {
                                    Layout.preferredWidth: 34
                                    Layout.preferredHeight: 34
                                    radius: 8
                                    color: teamColor

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.selectedTeamIndex = index
                                            colorPopup.open()
                                        }
                                    }
                                }

                                Button {
                                    hoverEnabled: false
                                    text: "×"
                                    Layout.preferredWidth: 34
                                    Layout.preferredHeight: 34

                                    background: Rectangle {
                                        radius: 17
                                        color: "#183653"
                                        border.color: "#9CB5CB"
                                    }

                                    contentItem: Label {
                                        text: parent.text
                                        color: ivory
                                        font.pixelSize: 22
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }

                                    onClicked: {
                                        if (teamModel.count > 1) {
                                            teamModel.remove(index)

                                            if (root.selectedTeamIndex >= teamModel.count)
                                                root.selectedTeamIndex = teamModel.count - 1
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // 팀 추가
                    Button {
                        hoverEnabled: false
                        Layout.fillWidth: true
                        Layout.preferredHeight: 48
                        enabled: teamModel.count < root.maxTeams

                        text: "+ 팀 추가"

                        background: Rectangle {
                            radius: 24
                            color: parent.enabled ? gold : "#6D7180"
                        }

                        contentItem: Label {
                            text: parent.text
                            color: "#10243C"
                            font.pixelSize: 18
                            font.bold: true
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }

                        onClicked: {
                            var number = teamModel.count + 1
                            teamModel.append({
                                "teamName": String.fromCharCode(64 + number) + "팀",
                                "teamEmoji": root.firstAvailableEmoji(),
                                "teamColor": root.firstAvailableColor()
                            })

                            root.selectedTeamIndex = teamModel.count - 1
                        }
                    }

                    Label {
                        text: "팀 이름을 수정할 수 있으며, 최대 8팀까지 구성할 수 있습니다."
                        color: muted
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                }
            }

            // 게임 설정 패널
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                radius: 24
                color: "#102D4C"
                border.color: "#52799F"
                border.width: 2

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 22
                    spacing: 22

                    Label {
                        text: "② 게임 설정"
                        color: ivory
                        font.pixelSize: 25
                        font.bold: true
                    }

                    Label {
                        text: "게임 진행 시간을 설정하세요."
                        color: muted
                        font.pixelSize: 14
                    }

                    // 암기 시간
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 100
                        radius: 16
                        color: "#193D5D"

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 15
                            spacing: 12

                            Label {
                                text: "🃏"
                                font.pixelSize: 30
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                Label {
                                    text: "카드 암기 시간"
                                    color: ivory
                                    font.pixelSize: 18
                                    font.bold: true
                                }

                                Label {
                                    text: "카드를 보고 기억하는 시간"
                                    color: muted
                                    font.pixelSize: 12
                                }
                            }

                            Slider {
                                id: memorizeSlider
                                Layout.fillWidth: true
                                Layout.minimumWidth: 150
                                Layout.preferredWidth: 190
                                Layout.preferredHeight: 42
                                enabled: true
                                z: 2
                                from: 5
                                to: 60
                                stepSize: 1
                                snapMode: Slider.SnapAlways
                                value: root.memorizeTime
                                // 드래그 중 값이 바뀌는 즉시 외부 설정값에도 반영
                                onValueChanged: {
                                    if (pressed)
                                        root.memorizeTime = Math.round(value)
                                }

                                background: Rectangle {
                                    x: memorizeSlider.leftPadding
                                    y: memorizeSlider.topPadding
                                       + memorizeSlider.availableHeight / 2 - height / 2
                                    width: memorizeSlider.availableWidth
                                    height: 6
                                    radius: 3
                                    color: "#405B78"

                                    Rectangle {
                                        width: memorizeSlider.visualPosition * parent.width
                                        height: parent.height
                                        radius: 3
                                        color: gold
                                    }
                                }

                                handle: Rectangle {
                                    x: memorizeSlider.leftPadding
                                       + memorizeSlider.visualPosition
                                         * (memorizeSlider.availableWidth - width)
                                    y: memorizeSlider.topPadding
                                       + memorizeSlider.availableHeight / 2 - height / 2
                                    width: 18
                                    height: 18
                                    radius: 9
                                    color: ivory
                                    border.color: gold
                                    border.width: 2
                                }
                            }

                            Label {
                                Layout.preferredWidth: 48
                                horizontalAlignment: Text.AlignRight
                                text: root.memorizeTime + "초"
                                color: gold
                                font.pixelSize: 20
                                font.bold: true
                            }
                        }
                    }

                    // 오답 공개 시간
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 100
                        radius: 16
                        color: "#193D5D"

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 15
                            spacing: 12

                            Label {
                                text: "👁️"
                                font.pixelSize: 30
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                Label {
                                    text: "오답 카드 공개 시간"
                                    color: ivory
                                    font.pixelSize: 18
                                    font.bold: true
                                }

                                Label {
                                    text: "틀린 카드를 보여주는 시간"
                                    color: muted
                                    font.pixelSize: 12
                                }
                            }

                            Slider {
                                id: mismatchSlider
                                Layout.fillWidth: true
                                Layout.minimumWidth: 150
                                Layout.preferredWidth: 190
                                Layout.preferredHeight: 42
                                enabled: true
                                z: 2
                                from: 1
                                to: 5
                                stepSize: 1
                                snapMode: Slider.SnapAlways
                                value: root.mismatchTime
                                // 드래그 중 값이 바뀌는 즉시 외부 설정값에도 반영
                                onValueChanged: {
                                    if (pressed)
                                        root.mismatchTime = Math.round(value)
                                }

                                background: Rectangle {
                                    x: mismatchSlider.leftPadding
                                    y: mismatchSlider.topPadding
                                       + mismatchSlider.availableHeight / 2 - height / 2
                                    width: mismatchSlider.availableWidth
                                    height: 6
                                    radius: 3
                                    color: "#405B78"

                                    Rectangle {
                                        width: mismatchSlider.visualPosition * parent.width
                                        height: parent.height
                                        radius: 3
                                        color: gold
                                    }
                                }

                                handle: Rectangle {
                                    x: mismatchSlider.leftPadding
                                       + mismatchSlider.visualPosition
                                         * (mismatchSlider.availableWidth - width)
                                    y: mismatchSlider.topPadding
                                       + mismatchSlider.availableHeight / 2 - height / 2
                                    width: 18
                                    height: 18
                                    radius: 9
                                    color: ivory
                                    border.color: gold
                                    border.width: 2
                                }
                            }

                            Label {
                                Layout.preferredWidth: 48
                                horizontalAlignment: Text.AlignRight
                                text: root.mismatchTime + "초"
                                color: gold
                                font.pixelSize: 20
                                font.bold: true
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 16
                        color: "#193D5D"
                        border.color: "#456987"

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 18
                            spacing: 10

                            Label {
                                text: "💡 기본 설정 안내"
                                color: gold
                                font.pixelSize: 17
                                font.bold: true
                            }

                            Label {
                                text: "• 팀을 설정하지 않고 진행하면 기본 팀이 자동 생성됩니다."
                                color: ivory
                                font.pixelSize: 13
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                            }

                            Label {
                                text: "• 카드 암기 시간은 5~60초, 오답 공개 시간은 1~5초까지 설정할 수 있습니다."
                                color: ivory
                                font.pixelSize: 13
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                            }
                        }
                    }
                }
            }
        }

        // 하단 버튼
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 65

            Button {
                hoverEnabled: false
                text: "← BACK"
                Layout.preferredWidth: 180
                Layout.preferredHeight: 55

                background: Rectangle {
                    radius: 28
                    color: "#102D4C"
                    border.color: gold
                    border.width: 2
                }

                contentItem: Label {
                    text: parent.text
                    color: ivory
                    font.pixelSize: 18
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                onClicked: root.backRequested()
            }

            Item {
                Layout.fillWidth: true
            }

            Button {
                hoverEnabled: false
                text: "GAME START  ▶"
                Layout.preferredWidth: 230
                Layout.preferredHeight: 58

                background: Rectangle {
                    radius: 29
                    color: gold
                }

                contentItem: Label {
                    text: parent.text
                    color: "#10243C"
                    font.pixelSize: 19
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                onClicked: root.gameStartRequested()
            }
        }
    }
}