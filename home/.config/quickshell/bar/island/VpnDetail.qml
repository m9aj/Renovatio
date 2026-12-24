// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   V P N   D E T A I L                                                    │
// │   vpn connections · NetworkManager OpenVPN and WireGuard profiles        │
// │                                                                          │
// │   renovatio                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../../theme"
import "../../services"

ColumnLayout {
    id: root

    signal back()

    spacing: Theme.detailGap

    Component.onCompleted: NetworkService.refreshVpn()

    DetailHeading {
        title: Tr.t("VPN")
        detail: NetworkService.vpnDetail
        onBack: root.back()
    }

    DetailSection {
        title: Tr.t("Connections")

        Repeater {
            model: NetworkService.vpns

            DetailChoice {
                required property var modelData

                text: `${modelData.active ? "󰦝" : "󰦞"}   ${modelData.name}${NetworkService.busyVpn === modelData.name ? " · " + Tr.t("Working…") : ""}`
                chosen: modelData.active
                onPicked: {
                    if (modelData.active)
                        NetworkService.disconnectVpn(modelData.name)
                    else
                        NetworkService.connectVpn(modelData.name)
                }
            }
        }
    }

    Item { Layout.fillHeight: true }
}
