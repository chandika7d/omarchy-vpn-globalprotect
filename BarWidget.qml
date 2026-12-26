import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// GlobalProtect (gpclient di container) di bar. Semua pekerjaan dilakukan ~/.local/bin/globalprotect;
// widget hanya membaca `status --json` dan menjalankan perintah. Login otomatis dari .env (tanpa UI).
BarWidget {
  id: root
  moduleName: "chandika.globalprotect"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  readonly property string cli: Quickshell.env("HOME") + "/.local/bin/globalprotect"
  readonly property string iconIdle: "\u{F099D}"      // md-shield_lock
  readonly property string iconOn: "\u{F0565}"        // md-shield_check
  readonly property string iconAlert: "\u{F0ECC}"     // md-shield_alert

  // stopped | waiting (menyambung) | connected | error
  property string vpnState: "stopped"
  property string vpnDetail: ""
  property int routeCount: 0
  property bool synced: false
  property bool popupOpen: false
  property string errorNote: ""   // alasan login ditolak saat fail-safe menghentikan container

  // Bar vertikal (posisi kiri/kanan): teks di samping ikon tidak punya ruang, jadi
  // label dimatikan dan hanya ikon yang tampil — sama seperti widget clock. Ukuran
  // sumbu tipis sudah diambil WidgetButton dari root.barSize, dan PopupCard sudah
  // menambatkan popup ke sisi bar (fixedEdge), jadi tidak ada yang perlu diatur lagi.
  readonly property bool showLabel: !root.vertical && root.setting("showLabel", false)

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function close() { popupOpen = false }

  function stateLabel() {
    switch (vpnState) {
      case "waiting": return strings.t("state.waiting")
      case "connected": return strings.t("state.connected")
      case "error": return strings.t("state.error")
      default: return strings.t("state.stopped")
    }
  }

  function runCli(args) {
    var cmd = cli + " " + args
    if (root.bar) root.bar.run(cmd)
    else Quickshell.execDetached(["bash", "-lc", cmd])
    quickTimer.restart()
  }

  function refresh() {
    if (!statusProc.running) statusProc.running = true
  }

  function applyStatus(text) {
    var s
    try {
      s = JSON.parse(text)
    } catch (e) {
      vpnState = "error"
      vpnDetail = strings.t("detail.error")
      pollTimer.stop()
      return
    }
    var prev = vpnState
    vpnState = s.state || "stopped"
    routeCount = Number(s.routes) || 0
    synced = !!s.synced

    if (vpnState === "connected") {
      vpnDetail = strings.tn("detail.connected", routeCount).arg(Commons.I18n.formatNumber(routeCount))
        + (synced ? " · " + strings.t("detail.synced") : "")
    } else if (vpnState === "waiting") {
      vpnDetail = strings.t("detail.waiting")
    } else if (vpnState === "error") {
      vpnDetail = strings.t("detail.error")
    } else if (s.error) {
      // dihentikan fail-safe (login ditolak) — teks diagnostik dari CLI, biarkan apa adanya
      vpnDetail = String(s.error)
    } else {
      vpnDetail = strings.t("detail.stopped")
    }
    errorNote = (vpnState === "stopped" && s.error) ? String(s.error) : ""

    // Sync route & DNS otomatis begitu tunnel hidup
    if (vpnState === "connected" && prev !== "connected" && !synced && root.setting("autoSync", true)) {
      runCli("sync")
    }

    // Polling hanya saat ada yang bergerak; widget mati = tanpa timer, tanpa proses
    if (vpnState === "waiting" || vpnState === "connected") {
      pollTimer.restart()
    } else {
      pollTimer.stop()
    }
  }

  Component.onCompleted: refresh()

  Process {
    id: statusProc
    command: [root.cli, "status", "--json"]
    stdout: StdioCollector {
      onStreamFinished: root.applyStatus(this.text)
    }
    onExited: quickTimer.stop()
  }

  Timer {
    id: pollTimer
    interval: root.setting("pollIntervalSec", 5) * 1000
    repeat: true
    onTriggered: root.refresh()
  }

  // Satu kali baca ulang status setelah sebuah aksi (container butuh beberapa detik untuk naik/turun)
  Timer {
    id: quickTimer
    interval: 2500
    onTriggered: root.refresh()
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: (vpnState === "connected" ? root.iconOn : (vpnState === "error" || root.errorNote !== "") ? root.iconAlert : root.iconIdle)
      + (root.showLabel ? " " + root.stateLabel() : "")
    active: vpnState === "waiting"            // warna urgent = sedang menyambung
    dimmed: vpnState === "stopped" && root.errorNote === ""
    tooltipText: "GlobalProtect: " + root.stateLabel()
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) {
        root.runCli(vpnState === "stopped" || vpnState === "error" ? "start" : "stop")
        return
      }
      root.popupOpen = !root.popupOpen
      if (root.popupOpen) root.refresh()
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(300))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(8)

      Text {
        textFormat: Text.PlainText
        text: strings.t("title") + " · " + root.stateLabel()
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.subtitle
        font.bold: true
        width: parent.width
      }

      Text {
        textFormat: Text.PlainText
        text: root.vpnDetail
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        wrapMode: Text.WordWrap
        width: parent.width
      }

      Grid {
        columns: 2
        spacing: Style.space(6)

        Button {
          text: strings.t("action.start")
          onClicked: root.runCli("start")
          visible: root.vpnState !== "waiting" && root.vpnState !== "connected"
        }
        Button {
          text: strings.t("action.stop")
          onClicked: root.runCli("stop")
          visible: root.vpnState === "waiting" || root.vpnState === "connected"
        }
        Button {
          text: strings.t("action.sync")
          onClicked: root.runCli("sync")
          visible: root.vpnState === "connected" && !root.synced
        }
        Button {
          text: strings.t("action.logs")
          onClicked: root.runCli("logs")
        }
        Button {
          text: strings.t("action.refresh")
          onClicked: root.refresh()
        }
      }
    }
  }
}
