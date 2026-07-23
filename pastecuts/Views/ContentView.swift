//
//  ContentView.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import SwiftData
import SwiftUI


struct ContentView: View {
  @State private var persistenceManager = PersistenceManager.shared

  var body: some View {
    AppContentView()
      .modelContainer(persistenceManager.container)
  }
}


struct AppContentView: View {

  @State private var clipViewModel = ClipViewModel.shared
  @State private var clipTagViewModel = ClipTagViewModel.shared
  @State private var appState = AppState.shared
  @Environment(\.colorScheme) private var colorScheme

  @Environment(\.modelContext) private var modelContext
  @State private var container: ModelContainer?

  var body: some View {
    ZStack {
      VisualEffectView(material: .underWindowBackground, blendingMode: .behindWindow)
        .edgesIgnoringSafeArea(.all) // Cover entire window area

      Color(nsColor: .windowBackgroundColor)
        .opacity(colorScheme == .dark ? 0.18 : 0.08)
        .edgesIgnoringSafeArea(.all)

      VStack(spacing: 8) {
        TopMenuView()
        MainView()
      }
      .padding(.top, 10)
      .padding(.bottom, 12)
    }
    .onAppear(perform: setupInitialState)
  }


  private func setupInitialState() {
    AppBootstrap.shared.configure(container: modelContext.container)
  }
}

#Preview {
  ContentView()
}
