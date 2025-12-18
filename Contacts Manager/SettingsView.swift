//
//  SettingsView.swift
//  Contacts Manager
//
//  Created by ATEU on 12/18/25.
//

import SwiftUI


struct SettingsView: View {
    @StateObject private var contactsManager = ContactsManager.shared
    @AppStorage("enableHaptics") private var enableHaptics = true
    @AppStorage("confirmBeforeDelete") private var confirmBeforeDelete = true
    @AppStorage("showContactAvatars") private var showContactAvatars = true
    @AppStorage("autoRefreshContacts") private var autoRefreshContacts = true
    @State private var showExportOptions = false
    @State private var showAboutSheet = false
    
    var body: some View {
        NavigationStack {
            List {
                // App Settings Section
                Section("App Settings") {
                    Toggle("Enable Haptic Feedback", isOn: $enableHaptics)
                    Toggle("Confirm Before Deleting", isOn: $confirmBeforeDelete)
                    Toggle("Show Contact Avatars", isOn: $showContactAvatars)
                    Toggle("Auto-refresh Contacts", isOn: $autoRefreshContacts)
                }
                
                // Trash Bin Section
                Section("Trash Bin") {
                    HStack {
                        Label("Items in Trash", systemImage: "trash")
                        Spacer()
                        Text("\(contactsManager.trashItems.count)")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Label("Expiring Today", systemImage: "clock")
                        Spacer()
                        Text("\(contactsManager.trashStats.expiringToday)")
                            .foregroundColor(.orange)
                    }
                    
                    if contactsManager.trashStats.expired > 0 {
                        HStack {
                            Label("Expired Items", systemImage: "exclamationmark.triangle")
                            Spacer()
                            Text("\(contactsManager.trashStats.expired)")
                                .foregroundColor(.red)
                        }
                    }
                    
                    NavigationLink {
                        TrashBinView()
                    } label: {
                        Label("View Trash Bin", systemImage: "trash.circle")
                    }
                    
                    Button(role: .destructive) {
                        contactsManager.emptyTrash()
                    } label: {
                        Label("Empty Trash Now", systemImage: "trash.fill")
                    }
                    .disabled(contactsManager.trashItems.isEmpty)
                }
                
                // Statistics Section
                Section("Contact Statistics") {
                    HStack {
                        Label("Total Contacts", systemImage: "person.2")
                        Spacer()
                        Text("\(contactsManager.contacts.count)")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Label("With Phone Numbers", systemImage: "phone")
                        Spacer()
                        Text("\(contactsWithPhoneNumbers)")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Label("With Email", systemImage: "envelope")
                        Spacer()
                        Text("\(contactsWithEmail)")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Label("From Companies", systemImage: "building.2")
                        Spacer()
                        Text("\(contactsWithCompany)")
                            .foregroundColor(.secondary)
                    }
                }
                
                // Actions Section
                Section("Actions") {
                    Button {
                        contactsManager.loadContacts()
                    } label: {
                        Label("Refresh Contacts", systemImage: "arrow.clockwise")
                    }
                    
                    Button {
                        showExportOptions = true
                    } label: {
                        Label("Export Contacts", systemImage: "square.and.arrow.up")
                    }
                    
                    Button(role: .destructive) {
                        contactsManager.clearSelection()
                    } label: {
                        Label("Clear All Selections", systemImage: "xmark.circle")
                    }
                    .disabled(contactsManager.selectedContactIds.isEmpty)
                }
                
                // About Section
                Section("About") {
                    HStack {
                        Label("Version", systemImage: "info.circle")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                    
                    Button {
                        showAboutSheet = true
                    } label: {
                        Label("About Contact Cleaner", systemImage: "questionmark.circle")
                    }
                    
                    Link(destination: URL(string: "https://example.com/privacy")!) {
                        Label("Privacy Policy", systemImage: "hand.raised.fill")
                    }
                    
                    Link(destination: URL(string: "https://example.com/support")!) {
                        Label("Contact Support", systemImage: "envelope.fill")
                    }
                }
            }
            .navigationTitle("Settings")
            .confirmationDialog("Export Options", isPresented: $showExportOptions) {
                Button("Export Selected Contacts") {
                    exportSelectedContacts()
                }
                .disabled(contactsManager.selectedContactIds.isEmpty)
                
                Button("Export All Contacts") {
                    exportAllContacts()
                }
                
                Button("Cancel", role: .cancel) { }
            }
            .sheet(isPresented: $showAboutSheet) {
                AboutView()
            }
        }
    }
    
    // MARK: - Computed Properties
    
    private var contactsWithPhoneNumbers: Int {
        contactsManager.contacts.filter { !$0.phoneNumbers.isEmpty }.count
    }
    
    private var contactsWithEmail: Int {
        contactsManager.contacts.filter { !$0.emailAddresses.isEmpty }.count
    }
    
    private var contactsWithCompany: Int {
        contactsManager.contacts.filter { !$0.organizationName.isEmpty }.count
    }
    
    // MARK: - Actions
    
    private func exportSelectedContacts() {
        // Implementation for exporting selected contacts
        let selectedContacts = contactsManager.getSelectedContacts()
        print("Exporting \(selectedContacts.count) selected contacts")
        // Add your export logic here
    }
    
    private func exportAllContacts() {
        // Implementation for exporting all contacts
        print("Exporting all \(contactsManager.contacts.count) contacts")
        // Add your export logic here
    }
}

// MARK: - About View
struct AboutView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // App Icon & Title
                    VStack(spacing: 16) {
                        Image(systemName: "trash.circle.fill")
                            .font(.system(size: 80))
                            .foregroundColor(.blue)
                        
                        Text("Contact Cleaner")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Version 1.0.0")
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 30)
                    
                    // Features
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Features")
                            .font(.title3)
                            .fontWeight(.semibold)
                        
                        FeatureRow(icon: "shuffle", title: "Random Selection", description: "Quickly select random contacts for cleanup")
                        FeatureRow(icon: "trash", title: "Safe Deletion", description: "Contacts go to trash for 2 days before permanent deletion")
                        FeatureRow(icon: "arrow.uturn.backward", title: "Restore Options", description: "Easily restore deleted contacts from trash")
                        FeatureRow(icon: "lock", title: "Privacy First", description: "All data stays on your device, no internet required")
                    }
                    .padding(.horizontal)
                    
                    // App Info
                    VStack(alignment: .leading, spacing: 12) {
                        Text("About")
                            .font(.title3)
                            .fontWeight(.semibold)
                        
                        Text("Contact Cleaner helps you maintain a clean and organized contact list by easily identifying and removing unused or duplicate contacts.")
                            .foregroundColor(.secondary)
                        
                        Text("All contact operations are performed locally on your device. Your data never leaves your phone.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal)
                    
                    Spacer()
                    
                    // Footer
                    VStack(spacing: 8) {
                        Text("© 2024 Contact Cleaner")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Text("Made with ❤️ for iOS")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    .padding(.bottom, 30)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.blue)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
    }
}
