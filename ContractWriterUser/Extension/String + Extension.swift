//
//  String + Extension.swift
//  ContractWriterUser
//
//  Created by Dev Dharmaniapps on 12/01/26.
//

import Foundation

extension String {
    func formattedPhoneNumber() -> String {
        let digits = self.filter { $0.isNumber }
        let number = digits.count > 10 ? String(digits.suffix(10)) : digits
        guard number.count == 10 else { return self }
        let areaCode = number.prefix(3)
        let middle = number.dropFirst(3).prefix(3)
        let last = number.suffix(4)
        return "(\(areaCode)) \(middle)-\(last)"
    }
}
