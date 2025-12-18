//
//  RandomCleanView.swift
//  Contacts Manager
//
//  Created by ATEU on 12/18/25.
//

import SwiftUI
import UIKit
import Contacts

struct RandomCleanView: View {
    @StateObject private var contactsManager = ContactsManager.shared
    @State private var showDeleteConfirmation = false
    @State private var showSuccessAlert = false
    @State private var resultMessage = ""
    @State private var showWelcomeCard = false
    @State private var shouldRequestPermission = false
    @State private var hasInitialized = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                Group {
                    if !contactsManager.permissionGranted && !shouldRequestPermission {
                        // Show welcome or loading state
                        if contactsManager.isLoading {
                            ProgressView("Loading...")
                                .scaleEffect(1.5)
                        } else {
                            // Show initial welcome or permission view
                            InitialView(shouldRequestPermission: $shouldRequestPermission)
                        }
                    } else if !contactsManager.permissionGranted {
                        // Show permission request view
                        PermissionView()
                    } else if contactsManager.isLoading {
                        ProgressView("Loading contacts...")
                            .scaleEffect(1.5)
                    } else if contactsManager.contacts.isEmpty {
                        EmptyContactsView()
                    } else {
                        ContentView(showDeleteConfirmation: $showDeleteConfirmation,
                                   showSuccessAlert: $showSuccessAlert,
                                   resultMessage: $resultMessage)
                    }
                }
                
                // Welcome Card Overlay - only show if permission not requested yet
                if showWelcomeCard && !shouldRequestPermission {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                        .transition(.opacity)
                        .zIndex(1)
                    
                    VStack {
                        WelcomeCard(isShowing: $showWelcomeCard) {
                            // Mark welcome as seen
                            UserDefaults.standard.set(true, forKey: AppConstants.hasSeenWelcomeKey)
                            
                            // Dismiss welcome card
                            withAnimation {
                                showWelcomeCard = false
                            }
                            
                            // Now trigger permission request
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                shouldRequestPermission = true
                                Task {
                                    await contactsManager.requestAccess()
                                }
                            }
                        }
                        .padding(.top, 60)
                        Spacer()
                    }
                    .transition(.opacity)
                    .zIndex(2)
                }
            }
            .navigationTitle("Contact Purger")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                if !contactsManager.selectedContactIds.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Clear All") {
                            contactsManager.clearSelection()
                        }
                        .tint(.red)
                    }
                }
            }
        }
        .onAppear {
            guard !hasInitialized else { return }
            hasInitialized = true
            
            // Check if this is first launch
            let hasSeenWelcome = UserDefaults.standard.bool(forKey: AppConstants.hasSeenWelcomeKey)
            
            if !hasSeenWelcome {
                // Show welcome card after a short delay - DO NOT check permissions
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    withAnimation(.spring()) {
                        showWelcomeCard = true
                    }
                }
            } else {
                // Only check permission if already seen welcome
                shouldRequestPermission = true
                Task {
                    await contactsManager.requestAccess()
                }
            }
        }
    }
}

struct InitialView: View {
    @Binding var shouldRequestPermission: Bool
    
    var body: some View {
        VStack(spacing: 30) {
            Image(systemName: "person.3.fill")
                .font(.system(size: 70))
                .foregroundColor(.blue)
                .padding(.bottom, 10)
            
            Text("Contact Purger")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Text("Clean up your contact list with ease")
                .font(.title3)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            Button {
                shouldRequestPermission = true
            } label: {
                Text("Start Cleaning")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        LinearGradient(
                            colors: [.blue, .purple],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .cornerRadius(15)
                    )
            }
            .padding(.horizontal, 40)
            .padding(.top, 20)
            
            Text("Tap above to begin")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
    }
}

struct EmptyContactsView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "person.slash")
                .font(.system(size: 70))
                .foregroundColor(.gray)
            
            Text("No Contacts Found")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Make sure you've granted contacts permission")
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .padding(.top, 100)
    }
}

struct AppSettingsHelper {
    static func openAppSettings() {
        guard let settingsUrl = URL(string: UIApplication.openSettingsURLString) else {
            return
        }
        
        if UIApplication.shared.canOpenURL(settingsUrl) {
            UIApplication.shared.open(settingsUrl)
        }
    }
}

struct PermissionView: View {
    @StateObject private var contactsManager = ContactsManager.shared
    @State private var showSettingsAlert = false
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 80))
                .foregroundColor(.blue)
                .padding(.bottom, 10)
            
            Text("Contacts Access Required")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("Contact Purger needs access to your contacts to help you clean and organize them.")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal)
            
            // Grant Permission Button
            Button {
                requestContactsPermission()
            } label: {
                Label("Allow Access", systemImage: "lock.open.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(15)
            }
            .padding(.horizontal, 40)
            .padding(.top, 20)
            
            // Privacy assurance
            VStack(spacing: 8) {
                HStack {
                    Image(systemName: "checkmark.shield")
                        .foregroundColor(.green)
                    Text("Your data never leaves your device")
                        .font(.caption)
                }
                
                HStack {
                    Image(systemName: "lock")
                        .foregroundColor(.blue)
                    Text("No internet connection required")
                        .font(.caption)
                }
            }
            .foregroundColor(.secondary)
            .padding(.top, 10)
            
            // Open Settings Button (if previously denied)
            if CNContactStore.authorizationStatus(for: .contacts) == .denied {
                Divider()
                    .padding(.vertical, 10)
                
                Text("Contacts access was previously denied")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Button {
                    AppSettingsHelper.openAppSettings()
                } label: {
                    Label("Open Settings", systemImage: "gear")
                        .font(.subheadline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.gray.opacity(0.2))
                        .foregroundColor(.blue)
                        .cornerRadius(12)
                }
                .padding(.horizontal, 40)
            }
        }
        .padding()
        .alert("Permission Denied", isPresented: $showSettingsAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Open Settings") {
                AppSettingsHelper.openAppSettings()
            }
        } message: {
            Text("Contacts access was denied. Please enable it in Settings to use the app.")
        }
    }
    
    private func requestContactsPermission() {
        contactsManager.requestAccess { granted in
            if !granted {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    let status = CNContactStore.authorizationStatus(for: .contacts)
                    if status == .denied {
                        showSettingsAlert = true
                    }
                }
            }
        }
    }
}

struct ContentView: View {
    @StateObject private var contactsManager = ContactsManager.shared
    @Binding var showDeleteConfirmation: Bool
    @Binding var showSuccessAlert: Bool
    @Binding var resultMessage: String
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                StatsCard()
                
                RandomButtonsSection()
                
                if !contactsManager.selectedContactIds.isEmpty {
                    SelectedContactsSection(showDeleteConfirmation: $showDeleteConfirmation)
                }
                
                Spacer()
            }
            .padding()
        }
        .alert("Move to Trash", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Move to Trash", role: .destructive) {
                deleteContacts()
            }
        } message: {
            Text("Move \(contactsManager.selectedContactIds.count) contacts to trash? They will be permanently deleted after 2 days.")
        }
        .alert("Deletion Complete", isPresented: $showSuccessAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(resultMessage)
        }
    }
    
    private func deleteContacts() {
        Task {
            let result = await contactsManager.deleteSelectedContacts()
            resultMessage = result.message
            showSuccessAlert = true
        }
    }
}

struct SelectedContactsSection: View {
    @StateObject private var contactsManager = ContactsManager.shared
    @Binding var showDeleteConfirmation: Bool
    @State private var isExpanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text("Selected Contacts")
                    .font(.headline)
                
                Spacer()
                
                Button(role: .destructive) {
                    showDeleteConfirmation = true
                } label: {
                    Label("Delete All", systemImage: "trash")
                        .font(.subheadline)
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
            }
            
            ForEach(contactsManager.getSelectedContacts().prefix(3)) { contact in
                ContactRow(contact: contact)
            }
            
            if contactsManager.selectedContactIds.count > 3 {
                HStack {
                    Text("+ \(contactsManager.selectedContactIds.count - 3) more contacts")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Button {
                        withAnimation(.spring(response: 0.3)) {
                            isExpanded.toggle()
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(isExpanded ? "Show Less" : "Show All")
                                .font(.caption)
                                .fontWeight(.medium)
                            Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                .font(.caption)
                        }
                        .foregroundColor(.blue)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 5)
                
                if isExpanded {
                    VStack(spacing: 0) {
                        Divider()
                            .padding(.vertical, 8)
                        
                        ForEach(Array(contactsManager.getSelectedContacts().dropFirst(3))) { contact in
                            ContactRow(contact: contact)
                        }
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .top)))
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 15)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.05), radius: 10, y: 5)
        )
    }
}

struct ContactRow: View {
    @StateObject private var contactsManager = ContactsManager.shared
    let contact: Contact
    
    var body: some View {
        HStack(spacing: 12) {
            // Avatar
            if let imageData = contact.imageData, let uiImage = UIImage(data: imageData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 40, height: 40)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(Color.blue.opacity(0.2))
                    .frame(width: 40, height: 40)
                    .overlay(
                        Text(contact.initials)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.blue)
                    )
            }
            
            // Contact Info
            VStack(alignment: .leading, spacing: 4) {
                Text(contact.fullName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                if let phone = contact.phoneNumbers.first {
                    Text(phone)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // Checkbox
            Button {
                withAnimation {
                    contactsManager.toggleContactSelection(contact.id)
                }
            } label: {
                Image(systemName: contactsManager.isContactSelected(contact.id) ?
                      "checkmark.circle.fill" : "circle")
                    .foregroundColor(contactsManager.isContactSelected(contact.id) ? .blue : .gray)
            }
        }
        .padding(.vertical, 8)
    }
}

struct StatsCard: View {
    @StateObject private var contactsManager = ContactsManager.shared
    
    var body: some View {
        VStack(spacing: 15) {
            HStack {
                VStack(alignment: .leading) {
                    Text("Total Contacts")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(contactsManager.contacts.count)")
                        .font(.title)
                        .fontWeight(.bold)
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Text("Selected")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(contactsManager.selectedContactIds.count)")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                }
            }
            
            ProgressView(value: Double(contactsManager.selectedContactIds.count),
                        total: Double(max(contactsManager.contacts.count, 1)))
                .tint(.blue)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 15)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.05), radius: 10, y: 5)
        )
    }
}

struct RandomButtonsSection: View {
    @StateObject private var contactsManager = ContactsManager.shared
    
    let buttonOptions = [5, 10, 15, 20]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Quick Select")
                .font(.headline)
                .padding(.horizontal, 5)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 15) {
                ForEach(buttonOptions, id: \.self) { count in
                    RandomSelectButton(count: count)
                }
            }
        }
    }
}

struct RandomSelectButton: View {
    @StateObject private var contactsManager = ContactsManager.shared
    let count: Int
    
    var body: some View {
        Button {
            withAnimation {
                contactsManager.selectRandomContacts(count: count)
            }
        } label: {
            VStack(spacing: 8) {
                Image(systemName: "\(count).circle.fill")
                    .font(.title2)
                Text("Select \(count)")
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(Color.blue.opacity(0.2))
            .foregroundColor(.blue)
            .cornerRadius(12)
        }
    }
}
