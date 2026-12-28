import Testing
import Foundation
import CoreLocation
@testable import ComboTestHost

private final class LocationProbe: CLLocationManager {
    var status: CLAuthorizationStatus = .notDetermined
    var requests = 0
    override var authorizationStatus: CLAuthorizationStatus { status }
    override func requestWhenInUseAuthorization() { requests += 1 }
}

extension IntegrationTests {
    struct DetailFeedbackTests {
        @Test
        @MainActor
        func testWiFiFailureRecoveryAndBusyFeedback() async throws {
            let location = LocationProbe()
            location.status = .authorizedAlways
            let wifi = WiFiControl(location: location, observesLocationAuthorization: false)
            wifi.powerOn = true
            wifi.scanError = "Test scan failure"
            let rows = WiFiSection.feedback(wifi: wifi, systemMessage: "", openLocationSettings: {})
            #expect(rows.count == 1 && rows.first?.text == "Test scan failure")
            #expect(rows.first?.actionTitle == L("重试") && rows.first?.action != nil)
            wifi.busy = true
            let busyRows = WiFiSection.feedback(wifi: wifi, systemMessage: "Unrelated system error", openLocationSettings: {})
            #expect(busyRows.contains { $0.busy && $0.text == L("正在查找网络…") },
                   "An unrelated system error must not hide the active Wi-Fi operation")
            #expect(busyRows.allSatisfy { $0.action == nil }, "Do not offer recovery actions during an operation")
            wifi.powerOn = false
            #expect(WiFiSection.feedback(wifi: wifi, systemMessage: "", openLocationSettings: {}).isEmpty)
        }

        @Test
        @MainActor
        func testWiFiPermissionRecovery() async throws {
            for status in [CLAuthorizationStatus.notDetermined, .denied, .restricted, .authorizedAlways] {
                let location = LocationProbe()
                location.status = status
                let wifi = WiFiControl(location: location, observesLocationAuthorization: false)
                var settings = 0
                wifi.powerOn = true
                wifi.currentSSID = "Studio"
                #expect(wifi.hoverTitle(route: "Wi-Fi", showName: true) == (status == .authorizedAlways ? "Studio" : "Wi-Fi"))
                #expect(wifi.hoverTitle(route: "Wi-Fi", showName: false) == "Wi-Fi")
                #expect(wifi.hoverTitle(route: "有线网络", showName: true) == L("有线网络"))
                #expect(wifi.hoverTitle(route: "多条网络路径", showName: true) == L("多条网络路径"))
                #expect(wifi.hoverTitle(route: "无可用路径", showName: true) == L("未连接网络"))
                wifi.currentSSID = "  "
                #expect(wifi.hoverTitle(route: "Wi-Fi", showName: true) == "Wi-Fi")
                #expect(location.requests == 0)
                // An in-flight scan cannot hide a newly revoked permission.
                wifi.busy = status == .denied
                let feedback = WiFiSection.feedback(wifi: wifi, systemMessage: "System error", openLocationSettings: { settings += 1 })
                #expect(feedback.first?.text == "System error")
                let actions = feedback.filter { $0.action != nil }
                #expect(wifi.canScan == (status == .authorizedAlways))
                if status == .authorizedAlways {
                    #expect(actions.isEmpty && wifi.nameAccess)
                } else {
                    let action = try #require(actions.count == 1 ? actions.first : nil)
                    let ask = status == .notDetermined
                    #expect(action.actionTitle == (ask ? L("允许定位…") : L("打开定位设置…")))
                    action.action?()
                    if ask { action.action?() }
                    #expect(location.requests == (ask ? 1 : 0))
                    #expect(settings == (ask ? 0 : 1))
                    #expect(wifi.isRequestingLocation == ask)
                }
                wifi.powerOn = false
                #expect(!wifi.canScan)
                #expect(WiFiSection.feedback(wifi: wifi, systemMessage: "", openLocationSettings: {}).isEmpty)
            }
        }

        @Test
        @MainActor
        func testIndependentBatteryFeedback() async throws {
            let suite = "Combo.DetailFeedbackCheck.\(UUID().uuidString)"
            let defaults = try #require(UserDefaults(suiteName: suite))
            defer { defaults.removePersistentDomain(forName: suite) }
            for powerMessage in ["Authorization cancelled", "Mode change failed", "Mode changed successfully"] {
                let rows = BatteryDetail.operationFeedback(chargeBusy: false, chargeMessage: "Charging confirmed",
                                                            powerBusy: false, powerMessage: powerMessage)
                #expect(rows.contains { $0.text == powerMessage },
                       "An older charging result must not hide an energy mode result")
                #expect(rows.contains { $0.text == "Charging confirmed" }, "Keep the charging result independently")
            }
            let busyRows = BatteryDetail.operationFeedback(chargeBusy: true, chargeMessage: "Charge request pending",
                                                            powerBusy: true, powerMessage: "Energy mode authorization pending")
            #expect(busyRows.contains { $0.busy && $0.text == "Energy mode authorization pending" })
            #expect(busyRows.contains { $0.busy && $0.text == "Charge request pending" })
            let loadingRows = BatteryDetail.operationFeedback(chargeBusy: true, chargeMessage: "", powerBusy: true, powerMessage: "")
            #expect(loadingRows.count == 2 && loadingRows.allSatisfy { $0.busy && !$0.text.isEmpty },
                   "Both background reads need progress feedback even before they have a message")
            #expect(BatteryDetail.operationFeedback(chargeBusy: false, chargeMessage: "", powerBusy: false, powerMessage: "").isEmpty)
        }
    }
}
