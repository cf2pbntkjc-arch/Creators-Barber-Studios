//
//  UserAccount.swift
//  Creators Barber Studios
//
//  Created by Garrett Donaldson on 12/18/25.
//

import Foundation
import SwiftData

@Model
class UserAccount {
    @Attribute(.unique) var pin: String
    var name: String
    var isOwner: Bool
    

    init(pin: String, name: String, isOwner: Bool = false) {
        self.pin = pin
        self.name = name
        self.isOwner = isOwner
    }
}
