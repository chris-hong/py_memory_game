import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtMultimedia

Window {
    id: window
    visible: true
    width: 1280
    height: 850
    minimumWidth: 900
    minimumHeight: 650
    title: "Memory Game - Discipleship School"
    color: "#071a30"

    property bool soundOn: true
    property string currentScreen: "main"
    property var currentTeams: []
    property var currentContents: []
    property int currentTeamCount: 0
    property int currentGridSize: 4
    property int currentMemorizeTime: 10
    property int currentMismatchTime: 1

    // 화면 전환과 관계없이 이어지는 배경음악. 게임 중에는 음량을 낮춥니다.
    MediaPlayer {
        id: backgroundMusic
        source: Qt.resolvedUrl("../assets/sounds/game_bgm.wav")
        loops: MediaPlayer.Infinite
        audioOutput: AudioOutput {
            volume: window.soundOn
                    ? (window.currentScreen === "game" ? 0.20 : 0.42)
                    : 0.0
        }
        Component.onCompleted: play()
        onErrorOccurred: function(error, errorString) {
            console.warn("BGM 재생 오류:", errorString)
        }
    }

    // 기존 배경 디자인 유지
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#06172b" }
            GradientStop { position: 0.5; color: "#0b2745" }
            GradientStop { position: 1.0; color: "#06172b" }
        }
    }
    Rectangle {
        width: parent.width * 0.7
        height: parent.height * 0.8
        anchors.centerIn: parent
        radius: width / 2
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#183b5e" }
            GradientStop { position: 1.0; color: "#00152a" }
        }
        opacity: 0.25
    }
    Rectangle {
        width: parent.width * 0.65
        height: 1
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.37
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: "#d9ad58" }
            GradientStop { position: 1.0; color: "transparent" }
        }
        opacity: 0.7
    }
    Rectangle {
        width: parent.width
        height: 2
        anchors.bottom: parent.bottom
        gradient: Gradient {
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: "#d6a94e" }
            GradientStop { position: 1.0; color: "transparent" }
        }
        opacity: 0.5
    }

    // 메인 화면
    Item {
        anchors.fill: parent
        visible: window.currentScreen === "main"

        Rectangle {
            width: 68; height: 68; radius: 34
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.rightMargin: 45
            anchors.topMargin: 35
            color: "#102b47"
            border.color: "#d8b15e"
            border.width: 2
            // BGM 상태 아이콘: 음표는 유지하고 OFF일 때만 사선을 겹칩니다.
            Text {
                anchors.centerIn: parent
                text: "♫"
                color: window.soundOn ? "#f5d58a" : "#8996a5"
                font.pixelSize: 32
                z: 1
            }
            Rectangle {
                // OFF 상태는 얇고 짧은 사선으로 표시해 음표를 가리지 않습니다.
                width: 2.5
                height: 27
                radius: 1.25
                anchors.centerIn: parent
                rotation: 45
                color: "#aeb8c4"
                visible: !window.soundOn
                z: 2
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: window.soundOn = !window.soundOn
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: 0
            width: parent.width

            Image {
                source: "../assets/images/jesus_card_illustration.png"
                width: Math.min(280, parent.width * 0.25)
                height: width * 1.21
                anchors.horizontalCenter: parent.horizontalCenter
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
            Text {
                text: "MEMORY GAME"
                anchors.horizontalCenter: parent.horizontalCenter
                color: "#f8e7b9"
                font.pixelSize: Math.min(66, window.width * 0.055)
                font.bold: true
                font.letterSpacing: 2
                style: Text.Outline
                styleColor: "#8e6428"
            }
            Item { width: 1; height: 12 }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 22
                Rectangle {
                    width: 70; height: 2
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#d6ad60"
                }
                Text {
                    text: "DISCIPLESHIP SCHOOL"
                    color: "#f3dfb0"
                    font.pixelSize: 25
                    font.letterSpacing: 7
                    anchors.verticalCenter: parent.verticalCenter
                }
                Rectangle {
                    width: 70; height: 2
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#d6ad60"
                }
            }
            Item { width: 1; height: 65 }

            Rectangle {
                width: Math.min(560, parent.width * 0.48)
                height: 100; radius: 50
                anchors.horizontalCenter: parent.horizontalCenter
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#ffe7a4" }
                    GradientStop { position: 0.5; color: "#e9bd65" }
                    GradientStop { position: 1.0; color: "#c58b35" }
                }
                border.color: "#fff0c5"; border.width: 2
                Row {
                    anchors.centerIn: parent
                    spacing: 35
                    Text {
                        text: "▶"; color: "#09213a"; font.pixelSize: 36
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: "NEW GAME"; color: "#09213a"
                        font.pixelSize: 37; font.bold: true
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: window.currentScreen = "content"
                }
            }
        }
    }

    // 콘텐츠 선택 화면은 다음 화면에서도 유지하여 선택값 보존
    Loader {
        id: contentLoader
        anchors.fill: parent
        active: ["content", "team", "game"].indexOf(window.currentScreen) !== -1
        visible: window.currentScreen === "content"
        source: "ContentSelection.qml"
        z: 10
        onLoaded: {
            item.backRequested.connect(function() {
                window.currentScreen = "main"
            })
            item.nextRequested.connect(function() {
                window.currentScreen = "team"
            })
        }
    }

    // 팀 구성 화면
    Loader {
        id: teamLoader
        anchors.fill: parent
        active: window.currentScreen === "team" || window.currentScreen === "game"
        visible: window.currentScreen === "team"
        source: "TeamSetup.qml"
        z: 20
        onLoaded: {
            item.backRequested.connect(function() {
                window.currentScreen = "content"
            })
            item.gameStartRequested.connect(function() {
                // ListModel 데이터를 QML 화면에서 안전하게 사용할 수 있도록
                // 일반 JavaScript 객체 배열로 복사합니다.
                var selectedTeams = item.getTeams()
                window.currentTeams = selectedTeams.slice(0)
                window.currentTeamCount = window.currentTeams.length
                window.currentMemorizeTime = item.memorizeTime
                window.currentMismatchTime = item.mismatchTime
                window.currentGridSize = contentLoader.item
                        ? contentLoader.item.gridSize : 4
                window.currentContents = contentLoader.item
                        ? contentLoader.item.getContents() : []

                console.log("게임 시작")
                console.log("그리드:", window.currentGridSize + "x" + window.currentGridSize)
                console.log("팀 수:", window.currentTeamCount)
                console.log("팀 데이터:", JSON.stringify(window.currentTeams))
                console.log("암기 시간:", window.currentMemorizeTime)
                console.log("오답 공개 시간:", window.currentMismatchTime)

                if (window.currentTeamCount < 1) {
                    console.error("팀 데이터가 없습니다. 팀 구성을 확인하세요.")
                    return
                }
                window.currentScreen = "game"
            })
        }
    }

    // Gameplay 화면
    Loader {
        id: gameplayLoader
        anchors.fill: parent
        active: window.currentScreen === "game"
        visible: window.currentScreen === "game"
        source: "Gameplay.qml"
        z: 30
        onLoaded: {
            // 화면 생성 직후 필요한 값을 모두 전달합니다.
            item.gridSize = window.currentGridSize
            item.teams = window.currentTeams.slice(0)
            item.teamCount = window.currentTeamCount
            item.memorizeTime = window.currentMemorizeTime
            item.mismatchTime = window.currentMismatchTime
            item.contents = window.currentContents.slice(0)
            item.soundOn = window.soundOn

            console.log("Gameplay 로드 - 전달 팀 수:", item.teamCount)
            console.log("Gameplay 로드 - 전달 콘텐츠 수:", item.contents.length)
            console.log("Gameplay 배치:", item.teamsOnLeft ? "왼쪽 세로 배치" : "상단 가로 배치")

            // 전달된 설정과 콘텐츠가 모두 반영된 뒤 카드 덱을 생성하고 암기를 시작합니다.
            item.initializeGame()

            item.stopRequested.connect(function() {
                window.currentScreen = "team"
            })
            item.soundToggleRequested.connect(function() {
                window.soundOn = !window.soundOn
                item.soundOn = window.soundOn
            })
        }
    }
}