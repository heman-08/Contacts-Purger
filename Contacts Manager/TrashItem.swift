//
//  TrashItem.swift
//  Contacts Manager
//
//  Created by ATEU on 12/18/25.
//

import Foundation
import Contacts

struct CodableContact: Codable {
    let id: String
    let givenName: String
    let familyName: String
    let phoneNumbers: [String]
    let emailAddresses: [String]
    let organizationName: String
    let imageData: Data?
    
    init(from contact: Contact) {
        self.id = contact.id
        self.givenName = contact.givenName
        self.familyName = contact.familyName
        self.phoneNumbers = contact.phoneNumbers
        self.emailAddresses = contact.emailAddresses
        self.organizationName = contact.organizationName
        self.imageData = contact.imageData
    }
    
    func toContact() -> Contact {
        return Contact(
            id: id,
            givenName: givenName,
            familyName: familyName,
            phoneNumbers: phoneNumbers,
            emailAddresses: emailAddresses,
            organizationName: organizationName,
            imageData: imageData
        )
    }
}

struct TrashItem: Identifiable, Codable {
    let id: String
    let contactData: CodableContact
    let deletedDate: Date
    let expiryDate: Date
    
    var contact: Contact {
        return contactData.toContact()
    }
    
    var isExpired: Bool {
        Date() > expiryDate
    }
    
    var daysLeft: Int {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.day], from: Date(), to: expiryDate)
        return max(components.day ?? 0, 0)
    }
    
    static func fromContact(_ contact: Contact) -> TrashItem {
        let now = Date()
        let twoDaysLater = Calendar.current.date(byAdding: .day, value: 2, to: now)!
        
        return TrashItem(
            id: UUID().uuidString,
            contactData: CodableContact(from: contact),
            deletedDate: now,
            expiryDate: twoDaysLater
        )
    }
    
    func restoreToCNContact() -> CNContact {
        let contact = contactData
        let cnContact = CNMutableContact()
        cnContact.givenName = contact.givenName
        cnContact.familyName = contact.familyName
        cnContact.organizationName = contact.organizationName
        
        // Add phone numbers
        for phone in contact.phoneNumbers {
            let phoneNumber = CNPhoneNumber(stringValue: phone)
            let labeledValue = CNLabeledValue(label: CNLabelPhoneNumberMain, value: phoneNumber)
            cnContact.phoneNumbers.append(labeledValue)
        }
        
        // Add email addresses
        for email in contact.emailAddresses {
            let labeledValue = CNLabeledValue(label: CNLabelHome, value: email as NSString)
            cnContact.emailAddresses.append(labeledValue)
        }
        
        // Add image data if exists
        if let imageData = contact.imageData {
            cnContact.imageData = imageData
        }
        
        return cnContact
    }
}
