//
//  Contacts_ManagerApp.swift
//  Contacts Manager
//
//  Created by ATEU on 12/18/25.
//

import SwiftUI

@main
struct ContactsCleanerApp: App {
    var body: some Scene {
        WindowGroup {
            MainTabView()
                .onAppear {
                    // Request contacts permission on app launch
                    ContactsManager.shared.requestAccess { granted in
                        print("Contacts access granted: \(granted)")
                    }
                }
        }
    }
}
