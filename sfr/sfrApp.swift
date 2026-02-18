import SwiftUI
import SwiftData

@main
struct SifreKutusuApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        // iCloud ayarlarını kaldırdık, sadece telefon hafızasını kullanacak
        .modelContainer(for: SifreKaydi.self)
    }
}
