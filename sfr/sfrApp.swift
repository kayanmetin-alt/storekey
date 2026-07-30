import SwiftUI
import SwiftData

@main
struct SifreKutusuApp: App {
    let modelContainer: ModelContainer
    
    init() {
        let iCloudAktif = UserDefaults.standard.object(forKey: UserDefaultsKeys.iCloudSyncEnabled) as? Bool ?? false
        
        do {
            let config = ModelConfiguration(
                isStoredInMemoryOnly: false,
                cloudKitDatabase: iCloudAktif ? .automatic : .none
            )
            modelContainer = try ModelContainer(for: SifreKaydi.self, SifreAyraci.self, SifreDosyasi.self, configurations: config)
        } catch {
            if iCloudAktif {
                do {
                    let localConfig = ModelConfiguration(
                        isStoredInMemoryOnly: false,
                        cloudKitDatabase: .none
                    )
                    modelContainer = try ModelContainer(for: SifreKaydi.self, SifreAyraci.self, SifreDosyasi.self, configurations: localConfig)
                    print("⚠️ iCloud yüklenemedi, yerel depolama kullanılıyor: \(error.localizedDescription)")
                } catch {
                    fatalError("ModelContainer oluşturulamadı: \(error)")
                }
            } else {
                fatalError("ModelContainer oluşturulamadı: \(error)")
            }
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(modelContainer)
    }
}
