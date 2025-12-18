//
//  Item.swift
//  Creators Barber Studios
//
//  Created by Garrett Donaldson on 12/18/25.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
