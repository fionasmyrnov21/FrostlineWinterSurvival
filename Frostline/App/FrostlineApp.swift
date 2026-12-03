import SwiftUI

@main
struct FrostlineApp: App {
    @StateObject private var store = FieldStore()
    @Environment(\.scenePhase) private var phase
    var body: some Scene {
        WindowGroup {
            FieldRoot().environmentObject(store)
                .environment(\.locale, Locale(identifier: "en"))
                .preferredColorScheme(.light)
                .onChange(of: phase) { value in
                    store.foreground = value == .active
                    if value == .background { store.save() }
                    store.ambience()
                }
        }
    }
}
