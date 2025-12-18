import Foundation
import Contacts
import Combine

@MainActor
class ContactsManager: ObservableObject {
    static let shared = ContactsManager()
    
    private let contactStore = CNContactStore()
    private let trashKey = "contact_trash_items"
    
    @Published var contacts: [Contact] = []
    @Published var selectedContactIds: Set<String> = []
    @Published var trashItems: [TrashItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var permissionGranted = false
    
    private var cleanupTimer: Timer?
    
    private init() {
        checkPermissionStatus()
        loadTrashItems()
        startCleanupTimer()
    }
    
    deinit {
        cleanupTimer?.invalidate()
    }
    
    // MARK: - Trash Management
    
    private func saveTrashItems() {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(trashItems)
            UserDefaults.standard.set(data, forKey: trashKey)
        } catch {
            print("Failed to save trash items: \(error)")
        }
    }
    
    private func loadTrashItems() {
        guard let data = UserDefaults.standard.data(forKey: trashKey) else {
            trashItems = []
            return
        }
        
        do {
            let decoder = JSONDecoder()
            trashItems = try decoder.decode([TrashItem].self, from: data)
            removeExpiredItems()
        } catch {
            print("Failed to load trash items: \(error)")
            trashItems = []
        }
    }
    
    private func startCleanupTimer() {
        cleanupTimer = Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { [weak self] _ in
            self?.removeExpiredItems()
        }
    }
    
    func removeExpiredItems() {
        let expiredItems = trashItems.filter { $0.isExpired }
        if !expiredItems.isEmpty {
            trashItems.removeAll { $0.isExpired }
            saveTrashItems()
        }
    }
    
    func moveToTrash(_ contacts: [Contact]) {
        for contact in contacts {
            let trashItem = TrashItem.fromContact(contact)
            trashItems.append(trashItem)
        }
        saveTrashItems()
    }
    
    func restoreFromTrash(_ trashItem: TrashItem) async -> Bool {
        do {
            let saveRequest = CNSaveRequest()
            let cnContact = trashItem.restoreToCNContact()
            saveRequest.add(cnContact.mutableCopy() as! CNMutableContact, toContainerWithIdentifier: nil)
            
            try contactStore.execute(saveRequest)
            
            trashItems.removeAll { $0.id == trashItem.id }
            saveTrashItems()
            
            await loadContactsAsync()
            
            return true
        } catch {
            errorMessage = "Failed to restore contact: \(error.localizedDescription)"
            return false
        }
    }
    
    func restoreAllFromTrash() async -> (successCount: Int, failedCount: Int) {
        var successCount = 0
        var failedCount = 0
        
        for trashItem in trashItems {
            let success = await restoreFromTrash(trashItem)
            if success {
                successCount += 1
            } else {
                failedCount += 1
            }
        }
        
        return (successCount, failedCount)
    }
    
    func emptyTrash() {
        trashItems.removeAll()
        saveTrashItems()
    }
    
    // MARK: - Contact Management
    
    func deleteSelectedContacts() async -> (success: Bool, message: String, movedToTrash: Int) {
        guard !selectedContactIds.isEmpty else {
            return (false, "No contacts selected", 0)
        }
        
        let selectedContacts = contacts.filter { selectedContactIds.contains($0.id) }
        var deletedCount = 0
        
        do {
            let saveRequest = CNSaveRequest()
            
            for contact in selectedContacts {
                let keys = [CNContactIdentifierKey] as [CNKeyDescriptor]
                let predicate = CNContact.predicateForContacts(withIdentifiers: [contact.id])
                
                let cnContacts = try contactStore.unifiedContacts(matching: predicate, keysToFetch: keys)
                
                if let cnContact = cnContacts.first {
                    let mutableContact = cnContact.mutableCopy() as! CNMutableContact
                    saveRequest.delete(mutableContact)
                    deletedCount += 1
                }
            }
            
            try contactStore.execute(saveRequest)
            
            moveToTrash(selectedContacts)
            
            contacts.removeAll { selectedContactIds.contains($0.id) }
            selectedContactIds.removeAll()
            
            return (true, "Moved \(deletedCount) contacts to trash", deletedCount)
            
        } catch {
            return (false, "Failed to delete contacts: \(error.localizedDescription)", 0)
        }
    }
    
    // MARK: - Permission & Loading
    
    func checkPermissionStatus() {
        let status = CNContactStore.authorizationStatus(for: .contacts)
        permissionGranted = status == .authorized
        
        if permissionGranted {
            loadContacts()
        }
    }
    
    func requestAccess() async -> Bool {
        do {
            let granted = try await contactStore.requestAccess(for: .contacts)
            self.permissionGranted = granted
            
            if granted {
                self.loadContacts()
            } else {
                self.errorMessage = "Contacts access denied. Please enable in Settings."
            }
            
            return granted
        } catch {
            self.errorMessage = "Failed to request contacts access: \(error.localizedDescription)"
            return false
        }
    }
    
    func requestAccess(completion: ((Bool) -> Void)? = nil) {
        Task { @MainActor in
            let granted = await self.requestAccess()
            completion?(granted)
        }
    }
    
    private func loadContactsAsync() async {
        guard permissionGranted else { return }
        
        await MainActor.run {
            self.isLoading = true
            self.errorMessage = nil
        }
        
        do {
            let keys = [CNContactGivenNameKey, CNContactFamilyNameKey, CNContactPhoneNumbersKey,
                       CNContactEmailAddressesKey, CNContactImageDataKey, CNContactIdentifierKey,
                       CNContactOrganizationNameKey] as [CNKeyDescriptor]
            
            let request = CNContactFetchRequest(keysToFetch: keys)
            request.sortOrder = .givenName
            
            var fetchedContacts: [Contact] = []
            
            try contactStore.enumerateContacts(with: request) { contact, _ in
                fetchedContacts.append(Contact.fromCNContact(contact))
            }
            
            await MainActor.run {
                self.contacts = fetchedContacts
                self.isLoading = false
            }
            
        } catch {
            await MainActor.run {
                self.errorMessage = "Failed to load contacts: \(error.localizedDescription)"
                self.isLoading = false
            }
        }
    }
    
    func loadContacts() {
        Task {
            await loadContactsAsync()
        }
    }
    
    // MARK: - Selection Methods
    
    func selectRandomContacts(count: Int) {
        guard count <= contacts.count else {
            errorMessage = "Not enough contacts to select \(count)"
            return
        }
        
        selectedContactIds.removeAll()
        let randomContacts = Array(contacts.shuffled().prefix(count))
        selectedContactIds = Set(randomContacts.map { $0.id })
    }
    
    func toggleContactSelection(_ contactId: String) {
        if selectedContactIds.contains(contactId) {
            selectedContactIds.remove(contactId)
        } else {
            selectedContactIds.insert(contactId)
        }
    }
    
    func isContactSelected(_ contactId: String) -> Bool {
        return selectedContactIds.contains(contactId)
    }
    
    func clearSelection() {
        selectedContactIds.removeAll()
    }
    
    func getSelectedContacts() -> [Contact] {
        return contacts.filter { selectedContactIds.contains($0.id) }
    }
    
    // MARK: - Stats
    
    var trashStats: (total: Int, expired: Int, expiringToday: Int) {
        let total = trashItems.count
        let expired = trashItems.filter { $0.isExpired }.count
        let today = Calendar.current.startOfDay(for: Date())
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today)!
        let expiringToday = trashItems.filter { $0.expiryDate < tomorrow && !$0.isExpired }.count
        
        return (total, expired, expiringToday)
    }
}
