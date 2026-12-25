//
//  ElevatorCardApp.swift
//  电梯卡助手
//
//  App 入口。
//

import SwiftUI

@main
struct ElevatorCardApp: App {
    @StateObject private var store = CardStore()

    var body: some Scene {
        WindowGroup {
            CardListView()
                .environmentObject(store)
        }
    }
}
