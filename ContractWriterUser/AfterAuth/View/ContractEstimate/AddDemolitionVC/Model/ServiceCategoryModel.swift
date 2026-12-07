//
//  ServiceCategoryModel.swift
//  LTLC
//
//  Created by Dharmani Apps on 06/12/25.
//

import Foundation

struct ServiceCategoryModel: Codable {
    let success: Bool
    let status: Int
    let message: String
    let data: [ServiceCategory]
}

struct ServiceCategory: Codable {
    let id: Int
    let name: String
    let price: String
}
