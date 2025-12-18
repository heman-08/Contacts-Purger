//
//  AllContactsView.swift
//  Contacts Manager
//
//  Created by ATEU on 12/18/25.
//

import SwiftUI
import Contacts

struct AllContactsView: View {
    @StateObject private var contactsManager = ContactsManager.shared
    @State private var searchText = ""
    @State private var showDeleteConfirmation = false
    @State private var deletionResult: (success: Bool, message: String, movedToTrash: Int)?
    
    var filteredContacts: [Contact] {
        if searchText.isEmpty {
            return contactsManager.contacts
        } else {
            return contactsManager.contacts.filter { contact in
                contact.fullName.localizedCaseInsensitiveContains(searchText) ||
                contact.organizationName.localizedCaseInsensitiveContains(searchText) ||
                contact.phoneNumbers.contains { $0.localizedCaseInsensitiveContains(searchText) } ||
                contact.emailAddresses.contains { $0.localizedCaseInsensitiveContains(searchText) }
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            Group {
                if contactsManager.isLoading {
                    ProgressView("Loading contacts...")
                        .scaleEffect(1.2)
                } else if filteredContacts.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "person.slash")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        
                        Text(searchText.isEmpty ? "No contacts found" : "No matching contacts")
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 100)
                } else {
                    List {
                        ForEach(filteredContacts) { contact in
                            ContactListItem(contact: contact)
                                .swipeActions(edge: .trailing) {
                                    Button(role: .destructive) {
                                        contactsManager.selectedContactIds = [contact.id]
                                        showDeleteConfirmation = true
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("All Contacts")
            .searchable(text: $searchText, prompt: "Search contacts")
            .toolbar {
                if !contactsManager.selectedContactIds.isEmpty {
                    ToolbarItem(placement: .bottomBar) {
                        HStack {
                            Text("\(contactsManager.selectedContactIds.count) selected")
                                .font(.subheadline)
                                .foregroundColor(.blue)
                            
                            Spacer()
                            
                            Button("Clear") {
                                contactsManager.clearSelection()
                            }
                            
                            Button("Delete") {
                                showDeleteConfirmation = true
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.red)
                        }
                        .padding(.horizontal)
                        .padding(.vertical, 8)
                    }
                }
            }
            .alert("Move to Trash", isPresented: $showDeleteConfirmation) {
                Button("Cancel", role: .cancel) { }
                Button("Move to Trash", role: .destructive) {
                    deleteSelectedContacts()
                }
            } message: {
                Text("Move \(contactsManager.selectedContactIds.count) contacts to trash? They will be permanently deleted after 2 days.")
            }
            .alert(
                deletionResult?.success == true ? "Success" : "Error",
                isPresented: .init(
                    get: { deletionResult != nil },
                    set: { if !$0 { deletionResult = nil } }
                )
            ) {
                Button("OK", role: .cancel) { }
            } message: {
                if let result = deletionResult {
                    Text(result.message)
                }
            }
        }
    }
    
    private func deleteSelectedContacts() {
        Task {
            let result = await contactsManager.deleteSelectedContacts()
            deletionResult = result
            
            // Clear selection after deletion
            contactsManager.clearSelection()
        }
    }
}

struct ContactListItem: View {
    @StateObject private var contactsManager = ContactsManager.shared
    let contact: Contact
    
    var body: some View {
        HStack(spacing: 12) {
            // Checkbox
            Button {
                withAnimation {
                    contactsManager.toggleContactSelection(contact.id)
                }
            } label: {
                Image(systemName: contactsManager.isContactSelected(contact.id) ?
                      "checkmark.circle.fill" : "circle")
                    .foregroundColor(contactsManager.isContactSelected(contact.id) ? .blue : .gray)
                    .font(.title3)
            }
            .buttonStyle(.plain)
            
            // Avatar
            if let imageData = contact.imageData, let uiImage = UIImage(data: imageData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 45, height: 45)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(Color.blue.opacity(0.2))
                    .frame(width: 45, height: 45)
                    .overlay(
                        Text(contact.initials)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.blue)
                    )
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(contact.fullName)
                    .font(.headline)
                
                if !contact.organizationName.isEmpty {
                    Text(contact.organizationName)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                if let phone = contact.phoneNumbers.first {
                    Text(phone)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation {
                contactsManager.toggleContactSelection(contact.id)
            }
        }
    }
}

extension CNContact {
    var fullName: String {
        return [givenName, familyName].filter { !$0.isEmpty }.joined(separator: " ")
    }
    
    var initials: String {
        let first = givenName.first?.uppercased() ?? ""
        let last = familyName.first?.uppercased() ?? ""
        return first + last
    }
}

struct AllContactRow: View {
    @StateObject private var contactsManager = ContactsManager.shared
    let contact: CNContact
    
    var body: some View {
        HStack(spacing: 12) {
            // Selection Checkbox
            Button {
                contactsManager.toggleContactSelection(contact.identifier)
            } label: {
                Image(systemName: contactsManager.isContactSelected(contact.identifier) ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(contactsManager.isContactSelected(contact.identifier) ? .blue : .gray)
            }
            
            // Contact Info
            VStack(alignment: .leading, spacing: 4) {
//                let contact = Contact.fromCNContact(cnContact)
                Text(contact.fullName)
                    .font(.headline)
                
                if !contact.organizationName.isEmpty {
                    Text(contact.organizationName)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                if let phone = contact.phoneNumbers.first?.value.stringValue {
                    Text(phone)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // Quick actions
            if !contact.phoneNumbers.isEmpty {
                Button {
                    callContact(contact.phoneNumbers.first!.value.stringValue)
                } label: {
                    Image(systemName: "phone")
                        .foregroundColor(.green)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture {
            contactsManager.toggleContactSelection(contact.identifier)
        }
    }
    
    private func callContact(_ phoneNumber: String) {
        let cleanedNumber = phoneNumber.filter { $0.isNumber }
        if let url = URL(string: "tel://\(cleanedNumber)") {
            UIApplication.shared.open(url)
        }
    }
}
