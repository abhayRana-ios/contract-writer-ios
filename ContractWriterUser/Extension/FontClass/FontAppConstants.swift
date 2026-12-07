//
//  AppConstants.swift
//  YumiBiz
//
//  Created by Dharmani Apps on 07/09/24.
//

import UIKit

// MARK: - Font Manager
final class FontManager: @unchecked Sendable {
    static let shared = FontManager()
    private init() {}

    // MARK: - Set Fonts
    @MainActor
    func setLabelFont(_ labels: [UILabel], font: FONT_NAME, size: CGFloat) {
        labels.forEach { $0.font = UIFont(font, size) }
    }
    
    @MainActor
    func setTextFieldFont(_ textFields: [UITextField], font: FONT_NAME, size: CGFloat) {
        textFields.forEach { $0.font = UIFont(font, size) }
    }
    
    @MainActor
    func setButtonFont(_ buttons: [UIButton], font: FONT_NAME, size: CGFloat) {
        buttons.forEach { $0.titleLabel?.font = UIFont(font, size) }
    }
    
    @MainActor
    func setTextViewFont(_ textViews: [UITextView], font: FONT_NAME, size: CGFloat) {
        textViews.forEach { $0.font = UIFont(font, size) }
    }
}

// MARK: - Enum for Custom Fonts
enum FONT_NAME: String {
    // Poppins
    case Poppins_Bold = "Poppins-Bold"
    case Poppins_ExtraBold = "Poppins-ExtraBold"
    case Poppins_Medium = "Poppins-Medium"
    case Poppins_Regular = "Poppins-Regular"
    case Poppins_SemiBold = "Poppins-SemiBold"
    case Poppins_Light = "Poppins-Light"
    
}

// MARK: - UIFont Extension
extension UIFont {
    static func setCustom(_ font: FONT_NAME, _ size: CGFloat) -> UIFont {
        UIFont(name: font.rawValue, size: size) ?? UIFont.systemFont(ofSize: size)
    }
    
    convenience init?(_ font: FONT_NAME, _ size: CGFloat) {
        self.init(name: font.rawValue, size: size)
    }
    
    /// Debug helper – prints available font families. No-op in Release builds.
    static func printFontFamilies() {
        #if DEBUG
        for family in UIFont.familyNames.sorted() {
            print("\n-- \(family)")
            for fontName in UIFont.fontNames(forFamilyName: family) {
                print("   \(fontName)")
            }
        }
        #endif
    }
}

