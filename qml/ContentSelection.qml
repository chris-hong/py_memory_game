import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

Item {
    id: root
    anchors.fill: parent

    signal backRequested()
    signal nextRequested()

    property int gridSize: 4
    property var imageUrls: []
    property int contentCount: imageUrls.length + wordModel.count
    readonly property int requiredPairs: Math.floor(gridSize * gridSize / 2)
    readonly property int shortageCount: Math.max(0, requiredPairs - contentCount)
    readonly property int excessCount: Math.max(0, contentCount - requiredPairs)

    readonly property color navy: "#101B32"
    readonly property color panel: "#1B2942"
    readonly property color gold: "#D8B66A"
    readonly property color ivory: "#F5F0E5"
    readonly property color muted: "#AAB3C2"

    ListModel {
        id: wordModel
    }

    function addImages(files) {
        for (let i = 0; i < files.length; i++) {
            let url = files[i].toString()

            if (imageUrls.indexOf(url) === -1) {
                imageUrls.push(url)
            }
        }

        imageUrlsChanged()
    }

    function removeImage(index) {
        let updated = imageUrls.slice()
        updated.splice(index, 1)
        imageUrls = updated
    }

    // 선택한 이미지와 단어를 Gameplay에서 사용할 공통 콘텐츠 형식으로 반환합니다.
    function getContents() {
        var result = []

        for (var i = 0; i < imageUrls.length; i++) {
            result.push({
                type: "image",
                text: "",
                source: imageUrls[i].toString()
            })
        }

        for (var j = 0; j < wordModel.count; j++) {
            result.push({
                type: "word",
                text: wordModel.get(j).word,
                source: ""
            })
        }

        return result
    }

    function addWord() {
        let value = wordInput.text.trim()

        if (value.length === 0)
            return

        for (let i = 0; i < wordModel.count; i++) {
            if (wordModel.get(i).word.toLowerCase() === value.toLowerCase()) {
                wordInput.text = ""
                return
            }
        }

        wordModel.append({ "word": value })
        wordInput.text = ""
    }

    FileDialog {
        id: imageDialog
        title: "이미지 선택"
        fileMode: FileDialog.OpenFiles
        nameFilters: [
            "Image files (*.png *.jpg *.jpeg *.webp *.bmp *.gif)"
        ]

        onAccepted: {
            root.addImages(selectedFiles)
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 28
        spacing: 12

        // 상단 제목
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 5

            Text {
                text: "SELECT GAME CONTENT"
                color: root.gold
                font.pixelSize: 25
                font.bold: true
            }

            Text {
                text: "게임에 사용할 이미지와 단어를 선택하세요."
                color: root.ivory
                font.pixelSize: 14
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: ["1. CONTENT", "2. TEAM SETUP"]

                    delegate: Rectangle {
                        Layout.fillWidth: true
                        height: 4
                        radius: 2
                        color: index === 0 ? root.gold : "#45516A"
                    }
                }
            }
        }

        // 가운데 스크롤 영역
        Flickable {
            id: contentFlick
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            clip: true
            interactive: true

            contentWidth: width
            contentHeight: contentRow.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            // 콘텐츠가 화면보다 길어지면 스크롤바를 표시해
            // 아래쪽 요약 영역까지 접근할 수 있도록 한다.
            ScrollBar.vertical: ScrollBar {
                policy: contentFlick.contentHeight > contentFlick.height
                        ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
                width: 9
            }

            RowLayout {
                id: contentRow
                width: contentFlick.width
                spacing: 16

                // 왼쪽: 이미지 및 단어 콘텐츠
                ColumnLayout {
                    id: contentLeftColumn
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    spacing: 16

                // 이미지 선택 패널
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: imageColumn.implicitHeight + 28
                    radius: 12
                    color: root.panel
                    border.color: "#34435D"

                    ColumnLayout {
                        id: imageColumn
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 12

                        RowLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "IMAGE CONTENT"
                                color: root.gold
                                font.pixelSize: 16
                                font.bold: true
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                text: imageUrls.length + " images"
                                color: root.muted
                                font.pixelSize: 12
                            }
                        }

                        Button {
                            hoverEnabled: false
                            text: "+ ADD IMAGES"
                            Layout.fillWidth: true

                            background: Rectangle {
                                radius: 7
                                color: "#34435D"
                                border.color: root.gold
                            }

                            contentItem: Text {
                                text: parent.text
                                color: root.ivory
                                font.bold: true
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }

                            onClicked: imageDialog.open()
                        }

                        Text {
                            visible: imageUrls.length === 0
                            text: "선택된 이미지가 없습니다."
                            color: root.muted
                            font.pixelSize: 13
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            topPadding: 8
                            bottomPadding: 8
                        }

                        // 썸네일은 고정된 영역 안에서 자동으로 격자 배치합니다.
                        // 이미지가 많아질수록 열 수와 썸네일 크기가 자동 조정되어
                        // 별도 스크롤 없이 전체 목록을 한눈에 볼 수 있습니다.
                        GridView {
                            id: imageThumbGrid
                            visible: imageUrls.length > 0
                            Layout.fillWidth: true
                            Layout.preferredHeight: 190
                            Layout.minimumHeight: 190
                            Layout.maximumHeight: 190
                            clip: true
                            interactive: false
                            boundsBehavior: Flickable.StopAtBounds
                            model: root.imageUrls

                            property int columnCount: Math.max(1, Math.ceil(Math.sqrt(count * width / height)))
                            cellWidth: width / columnCount
                            cellHeight: Math.min(120, height / Math.max(1, Math.ceil(count / columnCount)))

                            delegate: Item {
                                required property int index
                                required property var modelData
                                width: imageThumbGrid.cellWidth
                                height: imageThumbGrid.cellHeight

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: parent.width - 8
                                    height: parent.height - 8
                                    radius: 8
                                    color: "#25344E"
                                    border.color: "#52617A"
                                    clip: true

                                    Image {
                                        anchors.fill: parent
                                        anchors.margins: 5
                                        source: modelData
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                    }

                                    Rectangle {
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.margins: 3
                                        width: Math.max(20, Math.min(25, parent.width * 0.24))
                                        height: width
                                        radius: width / 2
                                        color: "#A94442"

                                        Text {
                                            anchors.centerIn: parent
                                            text: "×"
                                            color: "white"
                                            font.pixelSize: Math.max(13, parent.width * 0.72)
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            onClicked: root.removeImage(index)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // 단어 선택 패널
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: wordColumn.implicitHeight + 28
                    radius: 12
                    color: root.panel
                    border.color: "#34435D"

                    ColumnLayout {
                        id: wordColumn
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 12

                        RowLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "WORD CONTENT"
                                color: root.gold
                                font.pixelSize: 16
                                font.bold: true
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                text: wordModel.count + " words"
                                color: root.muted
                                font.pixelSize: 12
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            TextField {
                                id: wordInput
                                Layout.fillWidth: true
                                placeholderText: "단어를 입력하세요."
                                color: root.ivory
                                placeholderTextColor: root.muted
                                onAccepted: root.addWord()

                                background: Rectangle {
                                    radius: 7
                                    color: "#25344E"
                                    border.color: "#52617A"
                                }
                            }

                            Button {
                                hoverEnabled: false
                                text: "ADD"

                                background: Rectangle {
                                    radius: 7
                                    color: root.gold
                                }

                                contentItem: Text {
                                    text: parent.text
                                    color: root.navy
                                    font.bold: true
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }

                                onClicked: root.addWord()
                            }
                        }

                        Text {
                            visible: wordModel.count === 0
                            text: "추가된 단어가 없습니다."
                            color: root.muted
                            font.pixelSize: 13
                        }

                        Flow {
                            Layout.fillWidth: true
                            spacing: 8

                            Repeater {
                                model: wordModel

                                delegate: Rectangle {
                                    required property int index
                                    required property string word

                                    width: wordLabel.implicitWidth + 42
                                    height: 34
                                    radius: 17
                                    color: "#34435D"
                                    border.color: "#68758A"

                                    Text {
                                        id: wordLabel
                                        anchors.left: parent.left
                                        anchors.leftMargin: 12
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: word
                                        color: root.ivory
                                        font.pixelSize: 13
                                    }

                                    Text {
                                        anchors.right: parent.right
                                        anchors.rightMargin: 10
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "×"
                                        color: root.gold
                                        font.pixelSize: 17
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: wordModel.remove(index)
                                    }
                                }
                            }
                        }
                    }
                }

                } // contentLeftColumn

                // 오른쪽: 그리드 크기 및 콘텐츠 요약
                ColumnLayout {
                    id: contentRightColumn
                    Layout.preferredWidth: 360
                    Layout.minimumWidth: 320
                    Layout.maximumWidth: 390
                    Layout.alignment: Qt.AlignTop
                    spacing: 16

                // 카드 그리드 선택
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: gridColumn.implicitHeight + 28
                    radius: 12
                    color: root.panel
                    border.color: "#34435D"

                    ColumnLayout {
                        id: gridColumn
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 12

                        Text {
                            text: "CARD GRID SIZE"
                            color: root.gold
                            font.pixelSize: 16
                            font.bold: true
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            Repeater {
                                model: [4, 6, 8]

                                delegate: Rectangle {
                                    required property int modelData

                                    Layout.fillWidth: true
                                    height: 75
                                    radius: 9

                                    color: root.gridSize === modelData
                                           ? "#66552F" : "#25344E"

                                    border.width: root.gridSize === modelData ? 2 : 1
                                    border.color: root.gridSize === modelData
                                                  ? root.gold : "#52617A"

                                    Column {
                                        anchors.centerIn: parent
                                        spacing: 4

                                        Text {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: modelData + " × " + modelData
                                            color: root.ivory
                                            font.pixelSize: 18
                                            font.bold: true
                                        }

                                        Text {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: (modelData * modelData) + " cards"
                                            color: root.muted
                                            font.pixelSize: 11
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: root.gridSize = modelData
                                    }
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "선택한 크기에 필요한 콘텐츠가 부족하면 기본 단어로 자동 보충됩니다."
                            color: root.muted
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }
                    }
                }

                // 현재 선택한 콘텐츠 및 게임판 구성 요약
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: summaryColumn.implicitHeight + 24
                    radius: 8
                    color: "#25344E"
                    border.color: "#34435D"

                    ColumnLayout {
                        id: summaryColumn
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 9

                        RowLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "현재 선택한 콘텐츠"
                                color: root.ivory
                                font.pixelSize: 14
                                font.bold: true
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                text: "총 " + root.contentCount + "개 선택"
                                color: root.gold
                                font.pixelSize: 14
                                font.bold: true
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Repeater {
                                model: [
                                    { "label": "이미지", "value": root.imageUrls.length },
                                    { "label": "단어", "value": wordModel.count },
                                    { "label": "필요 콘텐츠", "value": root.requiredPairs }
                                ]

                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 38
                                    radius: 6
                                    color: "#1B2942"
                                    border.color: "#455670"

                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 6

                                        Text {
                                            text: modelData.label
                                            color: root.muted
                                            font.pixelSize: 12
                                        }

                                        Text {
                                            text: modelData.value + "개"
                                            color: root.ivory
                                            font.pixelSize: 13
                                            font.bold: true
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.contentCount < root.requiredPairs
                                  ? "기본 단어 " + root.shortageCount + "개가 자동으로 추가됩니다."
                                  : root.contentCount > root.requiredPairs
                                    ? "선택 콘텐츠가 " + root.excessCount + "개 초과되어, 앞에서부터 " + root.requiredPairs + "개만 게임에 사용됩니다."
                                    : "선택한 콘텐츠가 게임에 필요한 수량과 일치합니다."
                            color: root.contentCount > root.requiredPairs ? "#F0C879" : root.muted
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }
                    }
                }

                } // contentRightColumn
            }
        }

        // 하단 버튼: 화면 크기와 관계없이 항상 표시
        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: "#52617A"
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Button {
                hoverEnabled: false
                text: "BACK"
                Layout.fillWidth: true
                Layout.preferredHeight: 52

                background: Rectangle {
                    radius: 8
                    color: "transparent"
                    border.width: 1
                    border.color: root.gold
                }

                contentItem: Text {
                    text: parent.text
                    color: root.gold
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                onClicked: root.backRequested()
            }

            Button {
                hoverEnabled: false
                text: "NEXT"
                Layout.fillWidth: true
                Layout.preferredHeight: 52

                background: Rectangle {
                    radius: 8
                    color: root.gold
                }

                contentItem: Text {
                    text: parent.text
                    color: root.navy
                    font.bold: true
                    font.pixelSize: 15
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                onClicked: root.nextRequested()
            }
        }
    }
}