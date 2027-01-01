import SwiftUI
import WatchCore
import WatchUI

@main
struct SmartFinanceWatchApp: App {
    private let session: Session
    private let store: MonthStore

    init() {
        let info = Bundle.main.infoDictionary
        guard let address = (info?["CoreAPIAddress"] as? String).flatMap(ServerAddress.init),
            let version = info?["CFBundleShortVersionString"] as? String
        else { fatalError("Build the app with CORE_API_ADDRESS=https://…") }

        let keychain = KeychainVault()
        // The keychain outlives the app. Whoever installs it again starts signed out.
        if !UserDefaults.standard.bool(forKey: "hasStarted") {
            keychain.write(nil)
            UserDefaults.standard.set(true, forKey: "hasStarted")
        }
        session = Session(address: address, transport: URLSessionTransport(), vault: keychain, appVersion: version)
        store = MonthStore(session: session, vault: FileVault())
    }

    var body: some Scene {
        WindowGroup { RootView(session: session, store: store) }
    }
}
