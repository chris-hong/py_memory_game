import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtMultimedia

Item {
    id: root
    anchors.fill: parent

    // Main.qml에서 전달받을 값
    property int gridSize: 4
    property int attemptCount: 0
    property int memorizeTime: 10
    property int mismatchTime: 1
    property bool soundOn: true

    // 우선 화면 확인용 기본 팀 데이터.
    // 실제 연결 시 TeamSetup의 팀 목록으로 교체한다.
    property var teams: []
    // Main.qml에서 팀 수를 별도로 전달합니다. 배열 타입이나 갱신 타이밍에
    // 의존하지 않고 이 값을 기준으로 팀 패널의 위치를 결정합니다.
    property int teamCount: 0
    property int currentTeamIndex: 0
    property var contents: []
    property int matchedPairs: 0
    property int memorizeRemaining: 0
    property bool gameReady: false
    property bool gameFinished: false
    property var selectedCards: []
    property bool introPlayed: false
    property bool countdownVoicePlayed: false

    // 게임 시작 안내 음성 3개를 순서대로 재생합니다.
    readonly property var voiceFiles: [
        "../assets/audio/01_intro.wav",
        "../assets/audio/02_countdown.wav",
        "../assets/audio/03_start.wav"
    ]

    signal stopRequested()
    signal soundToggleRequested()

    readonly property color navy: "#061A35"
    readonly property color panel: "#102D4C"
    readonly property color gold: "#F5C75E"
    readonly property color ivory: "#FFF4D9"
    readonly property color muted: "#A9BED3"

    // 팀 수와 관계없이 팀 점수는 항상 왼쪽 세로 패널에 표시
    readonly property bool teamsOnLeft: true

    function teamAt(index) {
        return (root.teams && root.teams[index])
                ? root.teams[index]
                : { name: "", emoji: "⭐", color: "#52799F", score: 0 }
    }

    ListModel {
        id: cardModel
    }

    function shuffleArray(values) {
        for (var i = values.length - 1; i > 0; i--) {
            var j = Math.floor(Math.random() * (i + 1))
            var temp = values[i]
            values[i] = values[j]
            values[j] = temp
        }
        return values
    }

    // 각 음성은 화면 타이머의 정해진 시점에 독립적으로 재생합니다.
    function playVoice(fileName) {
        if (!root.soundOn)
            return

        voicePlayer.stop()
        voicePlayer.source = Qt.resolvedUrl("../assets/audio/" + fileName)
        voicePlayer.play()
    }

    function startVoiceSequence() {
        root.introPlayed = true
        root.playVoice("01_intro.wav")
    }

    // 정답은 04번 음성 두 가지 중 하나를 무작위로 재생합니다.
    function playMatchSound() {
        if (!root.soundOn)
            return

        if (Math.random() < 0.5)
            matchVoice1.play()
        else
            matchVoice2.play()
    }

    // 오답이면 05번 음성을 재생합니다.
    function playMismatchSound() {
        if (!root.soundOn)
            return

        mismatchVoice.play()
    }

    function beginMemorizePhase() {
        root.memorizeRemaining = Math.max(1, root.memorizeTime)
        root.countdownVoicePlayed = false
        memorizeCountdownTimer.start()
    }

    function finishMemorizePhase() {
        memorizeCountdownTimer.stop()
        root.memorizeRemaining = 0

        // '시작!' 음성과 동시에 모든 카드가 뒤집히고 실제 게임이 시작됩니다.
        root.playVoice("03_start.wav")
        for (var i = 0; i < cardModel.count; i++)
            cardModel.setProperty(i, "faceUp", false)

        root.gameReady = true
    }

    MediaPlayer {
        id: voicePlayer
        audioOutput: AudioOutput {
            volume: root.soundOn ? 1.0 : 0.0
        }

        onErrorOccurred: function(error, errorString) {
            console.error("시작 음성 재생 오류:", errorString)
        }
    }

    // 04번: 매칭 성공 음성 2종 중 하나를 랜덤 재생
    SoundEffect {
        id: matchVoice1
        source: Qt.resolvedUrl("../assets/audio/04_match_1.wav")
        volume: root.soundOn ? 1.0 : 0.0
    }

    SoundEffect {
        id: matchVoice2
        source: Qt.resolvedUrl("../assets/audio/04_match_2.wav")
        volume: root.soundOn ? 1.0 : 0.0
    }

    // 05번: 매칭 실패 음성
    SoundEffect {
        id: mismatchVoice
        source: Qt.resolvedUrl("../assets/audio/05_mismatch.wav")
        volume: root.soundOn ? 1.0 : 0.0
    }

    function initializeGame() {
        cardModel.clear()
        root.selectedCards = []
        root.attemptCount = 0
        root.matchedPairs = 0
        root.currentTeamIndex = 0
        root.gameReady = false
        root.gameFinished = false

        var pairCount = Math.floor(root.gridSize * root.gridSize / 2)
        var pool = root.contents ? root.contents.slice(0, pairCount) : []
        var builtInWords = [
            "사랑", "믿음", "소망", "기쁨", "감사", "기도", "은혜", "평화",
            "용서", "섬김", "순종", "말씀", "축복", "인내", "겸손", "찬양",
            "진리", "생명", "구원", "제자"
        ]

        // 선택 콘텐츠가 부족하면 중복 콘텐츠 대신 기본 단어로 빈 자리를 채웁니다.
        var fallbackIndex = 0
        while (pool.length < pairCount) {
            pool.push({
                type: "word",
                text: builtInWords[fallbackIndex % builtInWords.length],
                source: ""
            })
            fallbackIndex += 1
        }

        var deck = []
        for (var i = 0; i < pairCount; i++) {
            var content = pool[i]
            var key = "pair_" + i
            for (var copy = 0; copy < 2; copy++) {
                deck.push({
                    pairKey: key,
                    contentType: content.type || "word",
                    contentText: content.text || content.label || "",
                    contentSource: content.source || "",
                    faceUp: true,
                    matched: false
                })
            }
        }

        shuffleArray(deck)
        for (var k = 0; k < deck.length; k++)
            cardModel.append(deck[k])

        // 화면 전환 즉시 암기 타이머와 인트로 음성을 동시에 시작합니다.
        root.startVoiceSequence()
        root.beginMemorizePhase()
    }

    function handleCardClick(index) {
        if (!root.gameReady || root.gameFinished || root.selectedCards.length >= 2)
            return

        var card = cardModel.get(index)
        if (!card || card.faceUp || card.matched)
            return

        cardModel.setProperty(index, "faceUp", true)
        var chosen = root.selectedCards.slice(0)
        chosen.push(index)
        root.selectedCards = chosen

        if (chosen.length === 2) {
            root.attemptCount += 1
            var first = cardModel.get(chosen[0])
            var second = cardModel.get(chosen[1])

            if (first.pairKey === second.pairKey) {
                root.playMatchSound()
                cardModel.setProperty(chosen[0], "matched", true)
                cardModel.setProperty(chosen[1], "matched", true)
                root.matchedPairs += 1
                awardPoint(root.currentTeamIndex)
                root.selectedCards = []
                // 정답이면 같은 팀이 계속 플레이합니다. 턴을 넘기지 않습니다.

                if (root.matchedPairs >= Math.floor(root.gridSize * root.gridSize / 2)) {
                    root.gameFinished = true
                    root.gameReady = false
                    if (root.soundOn)
                        victoryFanfare.play()
                }
            } else {
                root.playMismatchSound()
                mismatchTimer.start()
            }
        }
    }

    function awardPoint(teamIndex) {
        if (teamIndex < 0 || teamIndex >= root.teams.length)
            return

        var updatedTeams = root.teams.slice(0)
        var updatedTeam = Object.assign({}, updatedTeams[teamIndex])
        updatedTeam.score = (updatedTeam.score || 0) + 1
        updatedTeams[teamIndex] = updatedTeam
        root.teams = updatedTeams
    }

    function advanceTurn() {
        if (root.teams.length > 0) {
            root.currentTeamIndex = (root.currentTeamIndex + 1) % root.teams.length
            if (root.soundOn)
                teamChangeBell.play()
        }
    }

    // 팀 차례가 바뀔 때 재생하는 짧은 2음 벨소리: "띵똥"
    SoundEffect {
        id: teamChangeBell
        source: Qt.resolvedUrl("../assets/audio/07_team_change.wav")
        volume: root.soundOn ? 0.85 : 0.0
    }

    // 모든 카드 완성 순간 재생하는 축하 팡파레
    SoundEffect {
        id: victoryFanfare
        source: Qt.resolvedUrl("../assets/audio/08_victory_fanfare.wav")
        volume: root.soundOn ? 1.0 : 0.0
    }

    Timer {
        id: memorizeCountdownTimer
        interval: 1000
        repeat: true
        onTriggered: {
            root.memorizeRemaining -= 1

            // 화면에 5가 표시되는 순간 5, 4, 3, 2, 1 음성을 시작합니다.
            if (root.memorizeRemaining === 5 && !root.countdownVoicePlayed) {
                root.countdownVoicePlayed = true
                root.playVoice("02_countdown.wav")
            }

            if (root.memorizeRemaining <= 0)
                root.finishMemorizePhase()
        }
    }

    Timer {
        id: mismatchTimer
        interval: Math.max(1, root.mismatchTime) * 1000
        repeat: false
        onTriggered: {
            for (var i = 0; i < root.selectedCards.length; i++)
                cardModel.setProperty(root.selectedCards[i], "faceUp", false)
            root.selectedCards = []
            // 오답일 때만 다음 팀으로 차례를 넘깁니다.
            advanceTurn()
        }
    }


    onTeamsChanged: {
        // Main.qml에서 teamCount도 함께 전달하지만, 직접 실행하거나
        // 테스트할 때도 배열에 맞춰 화면이 동작하도록 보정합니다.
        if (root.teamCount !== root.teams.length)
            root.teamCount = root.teams.length
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#071B36" }
            GradientStop { position: 0.55; color: "#041329" }
            GradientStop { position: 1.0; color: "#0A2342" }
        }
    }

    // 은은한 장식 광원
    Rectangle {
        width: parent.width * 0.55
        height: 3
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        color: root.gold
        opacity: 0.65
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 28
        anchors.rightMargin: 28
        anchors.topMargin: root.gridSize >= 8 ? 8 : 10
        anchors.bottomMargin: root.gridSize >= 8 ? 0 : 12
        spacing: root.gridSize >= 8 ? 12 : 7

        // 상단 제목과 시도 횟수
        Item {
            Layout.fillWidth: true
            // 암기·진행 상태 전환 시에도 상단 레이아웃의 높이를 유지합니다.
            Layout.preferredHeight: 82

            Label {
                anchors.left: parent.left
                anchors.right: parent.horizontalCenter
                anchors.rightMargin: 205
                anchors.verticalCenter: parent.verticalCenter
                text: "✦  Memory Game - Discipleship School"
                color: root.ivory
                font.pixelSize: root.gridSize >= 8 ? 19 : 23
                font.bold: true
                elide: Text.ElideRight
            }

            Rectangle {
                width: 370
                height: 64
                anchors.centerIn: parent
                radius: 22
                color: "#0B2545"
                border.color: root.gold
                border.width: 2

                Row {
                    anchors.centerIn: parent
                    spacing: 10

                    Label {
                        visible: !root.gameReady && !root.gameFinished
                        text: "카드를 기억하세요!"
                        color: root.ivory
                        font.pixelSize: 19
                        font.bold: true
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Label {
                        visible: root.gameReady && !root.gameFinished
                        text: "시도 횟수"
                        color: root.ivory
                        font.pixelSize: 19
                        font.bold: true
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Label {
                        text: (!root.gameReady && !root.gameFinished)
                              ? root.memorizeRemaining
                              : (root.gameFinished
                                 ? "종료"
                                 : root.attemptCount.toString().padStart(3, "0"))
                        color: root.gold
                        font.pixelSize: 32
                        font.bold: true
                        font.letterSpacing: root.gameReady ? 3 : 0
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Label {
                        visible: !root.gameReady && !root.gameFinished
                        text: "초"
                        color: root.ivory
                        font.pixelSize: 19
                        font.bold: true
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Label {
                        visible: root.gameFinished
                        text: "GAME COMPLETE"
                        color: root.ivory
                        font.pixelSize: 16
                        font.bold: true
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            Label {
                anchors.left: parent.horizontalCenter
                anchors.leftMargin: 205
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: "✝  DISCIPLESHIP SCHOOL"
                color: root.gold
                font.pixelSize: root.gridSize >= 8 ? 11 : 13
                font.bold: true
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideLeft
            }
        }

        // 모든 팀: 왼쪽 세로 배치 (상단 팀 표시 영역은 사용하지 않음)
        GridLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: root.teamsOnLeft ? 0 : 58
            Layout.minimumHeight: root.teamsOnLeft ? 0 : 58
            visible: !root.teamsOnLeft
            columns: Math.max(1, root.teams.length)
            rowSpacing: 8
            columnSpacing: 10

            Repeater {
                model: root.teams

                delegate: Rectangle {
                    required property var modelData
                    required property int index

                    Layout.fillWidth: true
                    Layout.preferredHeight: 56
                    radius: 15
                    color: Qt.darker(modelData.color, 2.7)
                    border.color: index === root.currentTeamIndex ? root.gold : modelData.color
                    border.width: index === root.currentTeamIndex ? 3 : 1.5

                    Label {
                        anchors.centerIn: parent
                        text: modelData.emoji + "  " + modelData.name
                              + "     점수 " + (modelData.score || 0)
                        color: root.ivory
                        font.pixelSize: 17
                        font.bold: true
                    }

                }
            }
        }

        // 게임 영역: 5~8팀이면 좌측 팀 패널 / 중앙 카드 / 우측 정보
        RowLayout {
            id: playArea
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 14

            // 모든 팀: 좌측 세로 배치
            ColumnLayout {
                visible: root.teamsOnLeft
                Layout.preferredWidth: root.teamsOnLeft ? 182 : 0
                Layout.minimumWidth: root.teamsOnLeft ? 182 : 0
                Layout.maximumWidth: root.teamsOnLeft ? 182 : 0
                Layout.fillHeight: true
                spacing: 7

                Label {
                    Layout.fillWidth: true
                    text: "TEAM SCORE  (" + root.teamCount + ")"
                    color: root.gold
                    font.pixelSize: 13
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                }

                Repeater {
                    model: root.teams

                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool isCurrent: index === root.currentTeamIndex

                        Layout.fillWidth: true
                        Layout.preferredHeight: isCurrent ? 78 : 56
                        radius: 14
                        color: isCurrent ? "#FFE08A" : Qt.darker(modelData.color, 2.7)
                        border.color: isCurrent ? root.gold : modelData.color
                        border.width: isCurrent ? 5 : 1.5

                        // 현재 팀 패널만 확실히 커지고 밝아지도록 강조합니다.
                        scale: isCurrent && root.gameReady && !root.gameFinished
                               ? highlightScale : 1.0
                        transformOrigin: Item.Center

                        property real highlightScale: 1.0

                        Behavior on Layout.preferredHeight {
                            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                        }

                        SequentialAnimation on highlightScale {
                            running: isCurrent && root.gameReady && !root.gameFinished
                            loops: Animation.Infinite
                            NumberAnimation { to: 1.045; duration: 420; easing.type: Easing.OutCubic }
                            NumberAnimation { to: 1.0; duration: 420; easing.type: Easing.InOutCubic }
                        }

                        // 금색 테두리는 고정하고, 위에 밝은 테두리 빛과 별빛을 겹쳐
                        // 멀리서도 반짝임이 분명하게 보이도록 합니다.
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: -2
                            radius: parent.radius + 2
                            color: "transparent"
                            border.color: "#FFF8D8"
                            border.width: 3
                            visible: isCurrent && root.gameReady && !root.gameFinished
                            opacity: 0.25
                            z: 5

                            SequentialAnimation on opacity {
                                running: parent.visible
                                loops: Animation.Infinite
                                NumberAnimation { to: 1.0; duration: 260; easing.type: Easing.OutCubic }
                                NumberAnimation { to: 0.28; duration: 300; easing.type: Easing.InOutSine }
                                PauseAnimation { duration: 100 }
                                NumberAnimation { to: 0.95; duration: 220; easing.type: Easing.OutCubic }
                                NumberAnimation { to: 0.25; duration: 360; easing.type: Easing.InOutSine }
                            }
                        }

                        // 네 모서리에 별빛이 번갈아 튀도록 배치합니다.
                        Repeater {
                            model: 4
                            delegate: Label {
                                required property int index
                                z: 6
                                visible: isCurrent && root.gameReady && !root.gameFinished
                                text: index % 2 === 0 ? "✦" : "✧"
                                color: "#FFFBE8"
                                font.pixelSize: index % 2 === 0 ? 25 : 21
                                font.bold: true
                                x: index === 0 || index === 3 ? -8 : parent.width - width + 8
                                y: index < 2 ? -13 : parent.height - height + 9
                                opacity: 0.2
                                scale: 0.65
                                transformOrigin: Item.Center

                                SequentialAnimation on opacity {
                                    running: parent.visible
                                    loops: Animation.Infinite
                                    PauseAnimation { duration: index * 170 }
                                    NumberAnimation { to: 1.0; duration: 180 }
                                    NumberAnimation { to: 0.25; duration: 420 }
                                    PauseAnimation { duration: 180 }
                                }

                                SequentialAnimation on scale {
                                    running: parent.visible
                                    loops: Animation.Infinite
                                    PauseAnimation { duration: index * 170 }
                                    NumberAnimation { to: 1.35; duration: 220; easing.type: Easing.OutBack }
                                    NumberAnimation { to: 0.65; duration: 420; easing.type: Easing.InOutSine }
                                    PauseAnimation { duration: 140 }
                                }

                                RotationAnimator on rotation {
                                    running: parent.visible
                                    loops: Animation.Infinite
                                    from: 0
                                    to: 90
                                    duration: 820
                                }
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 6

                            Label {
                                text: modelData.emoji
                                font.pixelSize: isCurrent ? 31 : 23
                            }

                            Label {
                                Layout.fillWidth: true
                                text: modelData.name
                                color: isCurrent ? "#34220A" : root.ivory
                                font.pixelSize: isCurrent ? 18 : 14
                                font.bold: true
                                elide: Text.ElideRight
                            }

                            Label {
                                text: modelData.score || 0
                                color: isCurrent ? "#34220A" : root.gold
                                font.pixelSize: isCurrent ? 24 : 19
                                font.bold: true
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }
            }

            // 카드 그리드: 남은 공간에 맞춰 4:5 비율로 자동 조절
            Item {
                id: cardArea
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                // 4x4 / 6x6 / 8x8 모두 카드의 4:5 비율을 유지하면서
                // 실제 게임 영역의 가로·세로 한계 중 더 작은 쪽에 맞춥니다.
                // 8x8은 간격을 최소화해 카드 크기를 조금 더 확보하고,
                // 4x4와 6x6은 기존 간격과 카드 크기를 유지합니다.
                // 8x8에서는 가로 폭을 넓혀 카드가 더 잘 보이도록 합니다.
                // 0.84는 기존 세로형 비율(약 0.707)보다 약 19% 넓습니다.
                // 4x4와 6x6은 기존 원본 비율을 그대로 유지합니다.
                readonly property real cardAspect:
                    root.gridSize >= 8 ? 0.84 : (960 / 1358)
                // 8x8은 시도 횟수 영역과 카드 사이에 별도 상단 여백을 확보합니다.
                readonly property real topBreathingSpace: root.gridSize >= 8 ? 26 : 0
                readonly property real bottomBreathingSpace: root.gridSize >= 8 ? 8 : 0
                // 8x8은 12px 간격, 작은 격자는 기존 화면 밀도를 유지합니다.
                readonly property real gap:
                    root.gridSize >= 8
                        ? 12
                        : Math.max(4, Math.min(12, (height / root.gridSize) * 0.055))
                readonly property real usableHeight:
                    Math.max(0, height - topBreathingSpace - bottomBreathingSpace)
                readonly property real cardHeight:
                    Math.max(20, Math.min(
                        (usableHeight - gap * (root.gridSize - 1)) / root.gridSize,
                        (width - gap * (root.gridSize - 1)) / (root.gridSize * cardAspect)
                    ))
                readonly property real cardWidth: cardHeight * cardAspect

                Grid {
                    // 좌우 패널이 RowLayout에서 차지하는 폭을 보정해
                    // 카드 묶음의 중심을 게임 화면 전체의 정중앙에 맞춥니다.
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.horizontalCenterOffset:
                        (176 - (root.teamsOnLeft ? 182 : 0)) / 2
                    anchors.top: parent.top
                    anchors.topMargin: cardArea.topBreathingSpace
                    columns: root.gridSize
                    spacing: cardArea.gap
                    // 각 카드 크기와 간격으로 전체 그리드 크기가 결정되며,
                    // 남는 공간은 좌우·상하에 균등하게 배분합니다.

                    Repeater {
                        model: cardModel

                        delegate: Item {
                            id: cardDelegate
                            required property int index
                            required property string pairKey
                            required property string contentType
                            required property string contentText
                            required property string contentSource
                            required property bool faceUp
                            required property bool matched
                            width: cardArea.cardWidth
                            height: cardArea.cardHeight
                            clip: true
                            Accessible.name: "카드 " + (index + 1)

                            property bool showingFront: cardDelegate.faceUp
                            property real flipScale: 1.0

                            Behavior on flipScale {
                                NumberAnimation { duration: 110; easing.type: Easing.InOutQuad }
                            }

                            transform: Scale {
                                origin.x: cardDelegate.width / 2
                                origin.y: cardDelegate.height / 2
                                xScale: cardDelegate.flipScale
                                yScale: 1.0
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: Math.max(6, width * 0.055)
                                color: "#F8F0DE"
                                border.color: "#E7D4AE"
                                border.width: Math.max(1, width * 0.018)
                                visible: cardDelegate.showingFront

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: parent.width * 0.045
                                    radius: Math.max(4, parent.radius * 0.7)
                                    color: "transparent"
                                    border.color: "#B88A50"
                                    border.width: Math.max(1, parent.width * 0.012)
                                }

                                Image {
                                    anchors.fill: parent
                                    anchors.margins: parent.width * 0.09
                                    source: cardDelegate.contentSource
                                    visible: cardDelegate.contentType === "image"
                                    fillMode: Image.PreserveAspectFit
                                    smooth: true
                                    mipmap: true
                                }

                                Label {
                                    anchors.centerIn: parent
                                    width: parent.width * 0.78
                                    text: cardDelegate.contentText
                                    visible: cardDelegate.contentType !== "image"
                                    color: "#4B2418"
                                    font.pixelSize: Math.max(11, Math.min(parent.width * 0.22,
                                                                          parent.height * 0.13))
                                    font.bold: true
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    wrapMode: Text.WordWrap
                                }
                            }

                            Item {
                                anchors.fill: parent
                                visible: !cardDelegate.showingFront

                                Image {
                                    anchors.fill: parent
                                    source: "../assets/images/card_back.png"
                                    fillMode: root.gridSize >= 8
                                              ? Image.Stretch
                                              : Image.PreserveAspectFit
                                    smooth: true
                                    mipmap: true
                                }

                                Rectangle {
                                    width: Math.max(
                                        15,
                                        parent.width * (root.gridSize >= 8 ? 0.28 : 0.22)
                                    )
                                    height: width
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    anchors.leftMargin: parent.width * 0.105
                                    anchors.topMargin: parent.height * 0.075
                                    radius: width / 2
                                    color: "#641329"
                                    border.color: "#F7E7C5"
                                    border.width: Math.max(1, parent.width * 0.012)

                                    Label {
                                        anchors.fill: parent
                                        text: index + 1
                                        color: "#FFF4D9"
                                        font.pixelSize: Math.max(
                                            8,
                                            parent.width * (root.gridSize >= 8 ? 0.46 : 0.50)
                                        )
                                        font.bold: true
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: root.gameReady &&
                                         !root.gameFinished &&
                                         !cardDelegate.showingFront &&
                                         !cardDelegate.matched &&
                                         root.selectedCards.length < 2
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    cardDelegate.flipScale = 0.05
                                    root.handleCardClick(index)
                                    flipResetTimer.start()
                                }
                            }

                            Timer {
                                id: flipResetTimer
                                interval: 110
                                repeat: false
                                onTriggered: cardDelegate.flipScale = 1.0
                            }
                        }
                    }
                }
            }

            // 우측 게임 설정 정보
            Rectangle {
                // 팀 수와 관계없이 게임 설정 정보를 항상 표시
                visible: true
                Layout.preferredWidth: 176
                Layout.preferredHeight: 194
                Layout.alignment: Qt.AlignVCenter
                radius: 17
                color: "#0A1F39"
                border.color: root.gold
                border.width: 1.5

                Column {
                    anchors.fill: parent
                    anchors.margins: 13
                    spacing: 12

                    Column {
                        width: parent.width
                        spacing: 3

                        Label {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "⌛  암기 시간"
                            color: root.gold
                            font.pixelSize: 15
                            font.bold: true
                        }

                        Label {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.memorizeTime + "초"
                            color: root.ivory
                            font.pixelSize: 27
                            font.bold: true
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: "#8D713F"
                    }

                    Column {
                        width: parent.width
                        spacing: 3

                        Label {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "◉  오답 공개 시간"
                            color: root.gold
                            font.pixelSize: 14
                            font.bold: true
                        }

                        Label {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.mismatchTime + "초"
                            color: root.ivory
                            font.pixelSize: 27
                            font.bold: true
                        }
                    }
                }
            }
        }

        // 하단 컨트롤
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: root.gridSize >= 8 ? 34 : 48

            Button {
                hoverEnabled: false
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                height: root.gridSize >= 8 ? 32 : implicitHeight
                text: "← 게임 중단"
                onClicked: root.stopRequested()

                background: Rectangle {
                    radius: 22
                    color: "#102D4C"
                    border.color: root.gold
                    border.width: 1.5
                }

                contentItem: Label {
                    text: parent.text
                    color: root.ivory
                    font.pixelSize: 16
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    padding: 8
                }
            }

            Button {
                hoverEnabled: false
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: root.gridSize >= 8 ? 34 : 48
                height: root.gridSize >= 8 ? 34 : 48
                text: root.soundOn ? "🔊" : "🔇"
                onClicked: root.soundToggleRequested()

                background: Rectangle {
                    radius: 24
                    color: "#102D4C"
                    border.color: root.gold
                    border.width: 1.5
                }

                contentItem: Label {
                    text: parent.text
                    font.pixelSize: 22
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }

    // 최종 승리 연출: 황금빛 무대, 축하 폭죽, 우승팀을 크게 보여줍니다.
    Item {
        id: victoryOverlay
        anchors.fill: parent
        z: 100
        visible: root.gameFinished
        opacity: visible ? 1 : 0

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#E91A3156" }
                GradientStop { position: 0.48; color: "#F20A1A35" }
                GradientStop { position: 1.0; color: "#E9041024" }
            }
        }

        // 화면 전체에 쏟아지는 축하 색종이
        Repeater {
            model: 54
            delegate: Rectangle {
                required property int index
                property real drift: ((index * 47) % 190) - 95
                x: (index * 83) % Math.max(1, victoryOverlay.width)
                y: -30 - ((index * 37) % 520)
                width: 7 + (index % 4) * 2
                height: 13 + (index % 5) * 2
                radius: 2
                color: ["#FFE08A", "#FFF8DC", "#F5C75E", "#FF7B70",
                        "#7DE0D1", "#B9A0FF"][index % 6]
                rotation: index * 29
                visible: victoryOverlay.visible

                SequentialAnimation on y {
                    running: victoryOverlay.visible
                    loops: Animation.Infinite
                    PauseAnimation { duration: (index * 73) % 1600 }
                    NumberAnimation {
                        to: victoryOverlay.height + 40
                        duration: 2600 + (index % 8) * 260
                        easing.type: Easing.Linear
                    }
                    PropertyAction { target: parent; property: "y"; value: -35 - ((index * 37) % 520) }
                }
                NumberAnimation on rotation {
                    running: victoryOverlay.visible
                    loops: Animation.Infinite
                    from: index * 29
                    to: index * 29 + 540
                    duration: 2800 + (index % 5) * 350
                }
                NumberAnimation on x {
                    running: victoryOverlay.visible
                    loops: Animation.Infinite
                    from: (index * 83) % Math.max(1, victoryOverlay.width)
                    to: ((index * 83) % Math.max(1, victoryOverlay.width)) + drift
                    duration: 2600 + (index % 6) * 300
                    easing.type: Easing.InOutSine
                }
            }
        }

        // 뒤쪽의 황금빛 링과 별 장식
        Rectangle {
            width: Math.min(parent.width * 0.78, 820)
            height: width * 0.62
            radius: width / 2
            anchors.centerIn: parent
            color: "transparent"
            border.color: "#66FFE08A"
            border.width: 3
            opacity: 0.7

            SequentialAnimation on scale {
                running: victoryOverlay.visible
                loops: Animation.Infinite
                NumberAnimation { to: 1.08; duration: 1500; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0.96; duration: 1500; easing.type: Easing.InOutSine }
            }
        }

        Repeater {
            model: 12
            delegate: Label {
                required property int index
                x: victoryOverlay.width * (0.08 + ((index * 29) % 84) / 100)
                y: victoryOverlay.height * (0.08 + ((index * 43) % 78) / 100)
                text: index % 3 === 0 ? "✦" : (index % 3 === 1 ? "✧" : "★")
                color: index % 2 === 0 ? "#FFF4C4" : "#F5C75E"
                font.pixelSize: 24 + (index % 4) * 9
                opacity: 0.25
                visible: victoryOverlay.visible
                SequentialAnimation on opacity {
                    running: victoryOverlay.visible
                    loops: Animation.Infinite
                    PauseAnimation { duration: index * 110 }
                    NumberAnimation { to: 1.0; duration: 300 }
                    NumberAnimation { to: 0.25; duration: 650 }
                }
                RotationAnimator on rotation {
                    running: victoryOverlay.visible
                    loops: Animation.Infinite
                    from: 0; to: 90; duration: 1800 + index * 90
                }
            }
        }

        Button {
            hoverEnabled: false
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.leftMargin: 24
            anchors.bottomMargin: 22
            z: 20
            text: "← BACK TO SETUP"
            onClicked: root.stopRequested()

            background: Rectangle {
                radius: 26
                color: "#102B49"
                border.color: "#F5C75E"
                border.width: 2
            }
            contentItem: Label {
                text: parent.text
                color: "#FFF4D2"
                font.pixelSize: 16
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                padding: 10
            }
        }

        Rectangle {
            id: victoryCard
            width: Math.min(parent.width * 0.72, 690)
            height: Math.min(parent.height * 0.76, 520)
            anchors.centerIn: parent
            radius: 34
            color: "#F70B2545"
            border.color: "#FFF0B0"
            border.width: 5
            scale: 0.82
            opacity: 0

            SequentialAnimation {
                running: victoryOverlay.visible
                PauseAnimation { duration: 80 }
                ParallelAnimation {
                    NumberAnimation { target: victoryCard; property: "scale"; to: 1.0; duration: 650; easing.type: Easing.OutBack }
                    NumberAnimation { target: victoryCard; property: "opacity"; to: 1.0; duration: 420 }
                }
            }

            Rectangle {
                anchors.fill: parent
                anchors.margins: 10
                radius: 27
                color: "transparent"
                border.color: "#88FFE08A"
                border.width: 2
            }

            Column {
                anchors.centerIn: parent
                width: parent.width * 0.88
                spacing: 9

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "🏆"
                    font.pixelSize: 58
                }

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "축하합니다!"
                    color: "#FFF1B8"
                    font.pixelSize: 36
                    font.bold: true
                }

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "🎉  GAME COMPLETE!  🎉"
                    color: "#FFFFFF"
                    font.pixelSize: 25
                    font.bold: true
                }

                Rectangle {
                    width: parent.width * 0.72
                    height: 2
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: "#D8B45B"
                }

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "모든 카드 쌍을 찾아냈습니다!"
                    color: root.ivory
                    font.pixelSize: 19
                    font.bold: true
                }

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: {
                        if (root.teams.length === 0)
                            return "멋진 도전이었습니다!"
                        var maxScore = -1
                        var winners = []
                        for (var i = 0; i < root.teams.length; i++) {
                            var score = root.teams[i].score || 0
                            if (score > maxScore) {
                                maxScore = score
                                winners = [root.teams[i].name]
                            } else if (score === maxScore) {
                                winners.push(root.teams[i].name)
                            }
                        }
                        return "🏆 우승: " + winners.join(" / ") + " 🏆"
                    }
                    color: "#FFE08A"
                    font.pixelSize: 28
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                }

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: {
                        var maxScore = 0
                        for (var i = 0; i < root.teams.length; i++)
                            maxScore = Math.max(maxScore, root.teams[i].score || 0)
                        return maxScore + "점"
                    }
                    color: "#FFFFFF"
                    font.pixelSize: 23
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                }

                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 3

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "여러분은 진정한"
                        color: "#FFF8E2"
                        font.pixelSize: 19
                        font.bold: true
                    }

                    Label {
                        id: discipleHighlight
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "✦  예수님의 제자입니다!!  ✦"
                        color: "#65F4E8"
                        font.pixelSize: 30
                        font.bold: true
                        style: Text.Outline
                        styleColor: "#075B69"

                        SequentialAnimation on scale {
                            running: root.gameFinished
                            loops: Animation.Infinite
                            NumberAnimation {
                                to: 1.045
                                duration: 650
                                easing.type: Easing.InOutSine
                            }
                            NumberAnimation {
                                to: 1.0
                                duration: 650
                                easing.type: Easing.InOutSine
                            }
                        }

                        SequentialAnimation on opacity {
                            running: root.gameFinished
                            loops: Animation.Infinite
                            NumberAnimation { to: 1.0; duration: 550 }
                            NumberAnimation { to: 0.86; duration: 550 }
                        }
                    }
                }
            }
        }
    }
}