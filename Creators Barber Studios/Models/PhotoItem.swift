//
//  PhotoItem.swift
//  Creators Barber Studios
//
//  Created by Garrett Donaldson on 12/18/25.
//

import SwiftData
import Foundation

@Model
final class PhotoItem {
    var createdAt: Date
    var createdByName: String
    var imageData: Data

    init(imageData: Data, createdByName: String) {
        self.createdAt = Date()
        self.imageData = imageData
        self.createdByName = createdByName
    }
}


