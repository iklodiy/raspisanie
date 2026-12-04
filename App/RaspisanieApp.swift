import SwiftUI

@main
struct RaspisanieApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 16) {
            Text("Расписание").font(.largeTitle.bold())
            Text("Зажмите пустое место на экране «Домой», нажмите «+» и добавьте виджет «Расписание».")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
        }
        .padding(32)
    }
}
