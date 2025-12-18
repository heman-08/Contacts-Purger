//
//  DeleteConfirmationView.swift
//  Contacts Manager
//
//  Created by ATEU on 12/18/25.
//

import SwiftUI

struct DeleteConfirmationView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var contactsManager = ContactsManager.shared
    @State private var isDeleting = false
    @State private var deletionResult: (success: Bool, message: String, movedToTrash: Int)?
    
    let contactsToDelete: [Contact]
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.orange)
                        .padding(.top, 20)
                    
                    Text("Move to Trash")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("\(contactsToDelete.count) contact\(contactsToDelete.count == 1 ? "" : "s") will be moved to trash")
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .padding(.bottom, 30)
                
                // Contacts List
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(contactsToDelete.prefix(10)) { contact in
                            ContactPreviewRow(contact: contact)
                        }
                        
                        if contactsToDelete.count > 10 {
                            Text("+ \(contactsToDelete.count - 10) more contacts")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .padding(.top, 8)
                        }
                    }
                    .padding(.horizontal)
                }
                .frame(maxHeight: 300)
                
                Spacer()
                
                // Info Text
                VStack(spacing: 8) {
                    HStack {
                        Image(systemName: "trash")
                            .foregroundColor(.blue)
                        Text("Contacts will remain in trash for 2 days")
                            .font(.caption)
                    }
                    .foregroundColor(.secondary)
                    
                    HStack {
                        Image(systemName: "arrow.uturn.backward")
                            .foregroundColor(.green)
                        Text("You can restore them from the Trash tab")
                            .font(.caption)
                    }
                    .foregroundColor(.secondary)
                }
                .padding(.vertical, 20)
                
                // Action Buttons
                VStack(spacing: 12) {
                    if isDeleting {
                        ProgressView("Moving to trash...")
                            .padding()
                    } else {
                        Button {
                            performDeletion()
                        } label: {
                            Text("Move \(contactsToDelete.count) to Trash")
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.red)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                        }
                        
                        Button("Cancel") {
                            dismiss()
                        }
                        .foregroundColor(.blue)
                        .padding(.bottom)
                    }
                }
                .padding(.horizontal)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                }
            }
            .alert(
                deletionResult?.success == true ? "Success" : "Error",
                isPresented: .init(
                    get: { deletionResult != nil },
                    set: { if !$0 { deletionResult = nil } }
                )
            ) {
                Button("OK", role: .cancel) {
                    if deletionResult?.success == true {
                        dismiss()
                    }
                }
            } message: {
                if let result = deletionResult {
                    Text(result.message)
                }
            }
        }
    }
    
    private func performDeletion() {
        isDeleting = true
        
        Task {
            // Select these contacts first
            contactsManager.selectedContactIds = Set(contactsToDelete.map { $0.id })
            
            // Perform deletion
            let result = await contactsManager.deleteSelectedContacts()
            deletionResult = result
            isDeleting = false
            
            // Clear selection after deletion
            contactsManager.clearSelection()
        }
    }
}

struct ContactPreviewRow: View {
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
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 40, height: 40)
                    .overlay(
                        Text(contact.initials)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.gray)
                    )
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(contact.fullName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                if !contact.organizationName.isEmpty {
                    Text(contact.organizationName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if let phone = contact.phoneNumbers.first {
                    Text(phone)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }
}
