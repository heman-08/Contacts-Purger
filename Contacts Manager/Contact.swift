//
//  Contact.swift
//  Contacts Manager
//
//  Created by ATEU on 12/18/25.
//

import Foundation
import Contacts

struct Contact: Identifiable, Equatable, Codable {
    let id: String
        let givenName: String
        let familyName: String
        let phoneNumbers: [String]
        let emailAddresses: [String]
        let organizationName: String
        let imageData: Data?
    
    var fullName: String {
           [givenName, familyName].filter { !$0.isEmpty }.joined(separator: " ")
       }
    
    var initials: String {
            let first = givenName.first?.uppercased() ?? ""
            let last = familyName.first?.uppercased() ?? ""
            return first + last
        }
    
    static func fromCNContact(_ cnContact: CNContact) -> Contact {
        return Contact(
            id: cnContact.identifier,
            givenName: cnContact.givenName,
            familyName: cnContact.familyName,
            phoneNumbers: cnContact.phoneNumbers.map { $0.value.stringValue },
            emailAddresses: cnContact.emailAddresses.map { $0.value as String },
            organizationName: cnContact.organizationName,
            imageData: cnContact.imageData
        )
    }
}
