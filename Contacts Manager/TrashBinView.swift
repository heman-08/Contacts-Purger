//
//  TrashBinView.swift
//  Contacts Manager
//
//  Created by ATEU on 12/18/25.
//

import SwiftUI
import UIKit

struct TrashBinView: View {
    @StateObject private var contactsManager = ContactsManager.shared
    @State private var showEmptyTrashAlert = false
    @State private var showRestoreAllAlert = false
    @State private var selectedTrashItem: TrashItem?
    @State private var restoreResult: (success: Bool, message: String)?
    @State private var isRestoring = false
    
    var body: some View {
        NavigationStack {
            Group {
                if contactsManager.trashItems.isEmpty {
                    EmptyTrashView()
                } else {
                    TrashListView(
                        selectedTrashItem: $selectedTrashItem
                    )
                }
            }
            .navigationTitle("Trash Bin")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !contactsManager.trashItems.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            Button {
                                showRestoreAllAlert = true
                            } label: {
                                Label("Restore All", systemImage: "arrow.uturn.backward")
                            }
                            
                            Button(role: .destructive) {
                                showEmptyTrashAlert = true
                            } label: {
                                Label("Empty Trash", systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                    }
                }
            }
            .alert("Restore Contact", isPresented: .constant(selectedTrashItem != nil)) {
                Button("Cancel", role: .cancel) {
                    selectedTrashItem = nil
                }
                Button("Restore") {
                    if let item = selectedTrashItem {
                        restoreContact(item)
                    }
                }
            } message: {
                if let item = selectedTrashItem {
                    Text("Restore \(item.contact.fullName) back to your contacts?")
                }
            }
            .alert("Empty Trash", isPresented: $showEmptyTrashAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Empty", role: .destructive) {
                    emptyTrash()
                }
            } message: {
                Text("This will permanently delete all \(contactsManager.trashItems.count) contacts in trash. This action cannot be undone.")
            }
            .alert("Restore All Contacts", isPresented: $showRestoreAllAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Restore All") {
                    restoreAllContacts()
                }
            } message: {
                Text("Restore all \(contactsManager.trashItems.count) contacts from trash?")
            }
            .alert(
                restoreResult?.success == true ? "Success" : "Error",
                isPresented: .init(
                    get: { restoreResult != nil },
                    set: { if !$0 { restoreResult = nil } }
                )
            ) {
                Button("OK", role: .cancel) { }
            } message: {
                if let result = restoreResult {
                    Text(result.message)
                }
            }
        }
    }
    
    // MARK: - Actions
    
    private func restoreContact(_ trashItem: TrashItem) {
        Task {
            isRestoring = true
            let success = await contactsManager.restoreFromTrash(trashItem)
            restoreResult = (
                success,
                success ?
                "Successfully restored \(trashItem.contact.fullName)" :
                "Failed to restore contact"
            )
            selectedTrashItem = nil
            isRestoring = false
        }
    }
    
    private func restoreAllContacts() {
        Task {
            isRestoring = true
            let result = await contactsManager.restoreAllFromTrash()
            restoreResult = (
                true,
                "Restored \(result.successCount) contacts. \(result.failedCount) failed."
            )
            isRestoring = false
        }
    }
    
    private func emptyTrash() {
        contactsManager.emptyTrash()
        restoreResult = (true, "Trash emptied successfully")
    }
}

// MARK: - Subviews

struct EmptyTrashView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "trash.slash")
                .font(.system(size: 70))
                .foregroundColor(.gray)
            
            Text("Trash is Empty")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Deleted contacts will appear here for 2 days before being permanently removed.")
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .padding(.top, 100)
    }
}

struct TrashListView: View {
    @StateObject private var contactsManager = ContactsManager.shared
    @Binding var selectedTrashItem: TrashItem?
    
    var sortedTrashItems: [TrashItem] {
        contactsManager.trashItems.sorted { item1, item2 in
            // Show expired items last
            if item1.isExpired != item2.isExpired {
                return !item1.isExpired
            }
            // Sort by expiry date (soonest first)
            return item1.expiryDate < item2.expiryDate
        }
    }
    
    var body: some View {
        List {
            // Stats Section
            Section {
                VStack(spacing: 16) {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Contacts in Trash")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("\(contactsManager.trashItems.count)")
                                .font(.title2)
                                .fontWeight(.bold)
                        }
                        
                        Spacer()
                        
                        VStack(alignment: .trailing) {
                            Text("Expiring Today")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("\(contactsManager.trashStats.expiringToday)")
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(.orange)
                        }
                    }
                    
                    if contactsManager.trashStats.expired > 0 {
                        HStack {
                            Image(systemName: "exclamationmark.triangle")
                                .foregroundColor(.red)
                            Text("\(contactsManager.trashStats.expired) contact(s) have expired")
                                .font(.caption)
                                .foregroundColor(.red)
                            Spacer()
                        }
                    }
                }
                .padding(.vertical, 8)
            }
            
            // Contacts List
            Section {
                ForEach(sortedTrashItems) { trashItem in
                    TrashItemRow(
                        trashItem: trashItem,
                        selectedTrashItem: $selectedTrashItem
                    )
                }
            } header: {
                Text("Contacts")
            } footer: {
                VStack(alignment: .leading, spacing: 8) {
                    Text("• Tap any contact to restore it")
                        .font(.caption)
                    Text("• Expired contacts (grayed out) cannot be restored")
                        .font(.caption)
                }
                .foregroundColor(.secondary)
            }
        }
        .listStyle(.insetGrouped)
    }
}

struct TrashItemRow: View {
    @StateObject private var contactsManager = ContactsManager.shared
    let trashItem: TrashItem
    
    @Binding var selectedTrashItem: TrashItem?
    
    var body: some View {
        HStack(spacing: 12) {
            // Avatar
            if let imageData = trashItem.contact.imageData, let uiImage = UIImage(data: imageData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 40, height: 40)
                    .clipShape(Circle())
                    .opacity(trashItem.isExpired ? 0.5 : 1)
            } else {
                Circle()
                    .fill(trashItem.isExpired ? Color.gray.opacity(0.3) : Color.blue.opacity(0.2))
                    .frame(width: 40, height: 40)
                    .overlay(
                        Text(trashItem.contact.initials)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(trashItem.isExpired ? .gray : .blue)
                    )
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(trashItem.contact.fullName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .strikethrough(trashItem.isExpired)
                    .foregroundColor(trashItem.isExpired ? .gray : .primary)
                
                if !trashItem.contact.organizationName.isEmpty {
                    Text(trashItem.contact.organizationName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                // Time remaining
                HStack(spacing: 4) {
                    Image(systemName: trashItem.isExpired ? "clock.badge.xmark" : "clock")
                        .font(.caption2)
                    
                    if trashItem.isExpired {
                        Text("Expired")
                            .font(.caption)
                            .foregroundColor(.red)
                    } else {
                        Text("\(trashItem.daysLeft) day\(trashItem.daysLeft == 1 ? "" : "s") left")
                            .font(.caption)
                            .foregroundColor(trashItem.daysLeft <= 1 ? .orange : .green)
                    }
                }
            }
            
            Spacer()
            
            // Restore button
            if !trashItem.isExpired {
                Button {
                    selectedTrashItem = trashItem
                } label: {
                    Image(systemName: "arrow.uturn.backward.circle.fill")
                        .foregroundColor(.green)
                        .font(.title3)
                }
            }
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .onTapGesture {
            if !trashItem.isExpired {
                selectedTrashItem = trashItem
            }
        }
    }
}
