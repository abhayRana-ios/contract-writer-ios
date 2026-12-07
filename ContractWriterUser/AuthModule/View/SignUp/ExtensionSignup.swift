//
//  ExtensionSignup.swift
//  LTLC
//
//  Created by Dev Dharmaniapps on 28/11/25.
//

import Foundation
import UIKit

extension SignUpVC{
    
    func validateSignup() -> String? {
        // MARK: - Username Validation
        guard let username = userNameField.text?.trimmingCharacters(in: .whitespaces),
              !username.isEmpty else {
            return "Please enter username"
        }
        
        if username.count < 6 {
            return "Username must be minimum 6 characters long"
        }
        
        if username.contains(" ") {
            return "Username should not contain spaces"
        }
        
        if !isValidUsername(username) {
            return "Username can contain only alphabets, numbers, and underscore"
        }
        // MARK: - Phone Validation
        guard let phone = phoneTF.text?.trimmingCharacters(in: .whitespaces), !phone.isEmpty else {
            return "Please enter phone number"
        }
        // MARK: - Email Validation
        guard let email = emailField.text?.trimmingCharacters(in: .whitespaces), !email.isEmpty else {
            return "Please enter email address"
        }
        
        if !isValidEmail(email) {
            return "Please enter a valid email address"
        }
        
        // MARK: - Password Validation
        // Skip password checks for Google/Apple signup (password fields are hidden)
        let isSocialSignup = appleData != nil || googleData != nil
        if !isSocialSignup {
            guard let password = passwordField.text, !password.isEmpty else {
                return "Please enter password"
            }

            if password.count < 8 {
                return "Password must be minimum 8 characters long"
            }

            // MARK: - Confirm Password Validation
            guard let confirmPass = confirmPassword.text, !confirmPass.isEmpty else {
                return "Please confirm your password"
            }

            if password != confirmPass {
                return "Passwords do not match"
            }
        }
        
        // MARK: - Terms & Conditions
        if !isAgreeStatus {
            return "Please agree to Terms & Conditions"
        }
        
        return nil
    }
    
    // MARK: - Helper Email Validator
    
    func isValidUsername(_ username: String) -> Bool {
        // Only letters, numbers, underscore | min 6 chars | no spaces
        let usernameRegex = "^[A-Za-z0-9_]{6,}$"
        let predicate = NSPredicate(format: "SELF MATCHES %@", usernameRegex)
        return predicate.evaluate(with: username)
    }

    private func isValidEmail(_ email: String) -> Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}"
        let emailPredicate = NSPredicate(format:"SELF MATCHES %@", emailRegEx)
        return emailPredicate.evaluate(with: email)
    }
    
    func isValidPassword(_ password: String) -> Bool {
        // Minimum 8 chars, at least 1 uppercase, 1 lowercase, 1 number, 1 special character
        let passwordRegex = "^(?=.*[A-Z])(?=.*[a-z])(?=.*\\d)(?=.*[!@#$&*()_+=|<>?{}\\[\\]~-]).{8,}$"
        let passwordTest = NSPredicate(format: "SELF MATCHES %@", passwordRegex)
        return passwordTest.evaluate(with: password)
    }
    
    func Tapgesture(){
        let fullText = "I agree with Terms of conditions & Privacy Policy"
        let baseFont = UIFont(.Poppins_Regular, 14) ?? UIFont.systemFont(ofSize: 14)
        let attributed = NSMutableAttributedString(
            string: fullText,
            attributes: [
                .foregroundColor: UIColor(hex: "#000000"),
                .font: baseFont
            ]
        )
        
        let termsRange = (fullText as NSString).range(of: "Terms of conditions")
        let termsFont = UIFont(.Poppins_Medium, 14) ?? UIFont.systemFont(ofSize: 14)
        let privacyFont = UIFont(.Poppins_Medium, 14) ?? UIFont.systemFont(ofSize: 14)

        let privacyRange = (fullText as NSString).range(of: "Privacy Policy")
        attributed.addAttributes([
            .foregroundColor: UIColor(hex: "#29007F"),
            .font:termsFont
        ], range: termsRange)
        
        attributed.addAttributes([
            .foregroundColor: UIColor(hex: "#29007F"),
            .font:privacyFont
        ], range: privacyRange)
        IagreeLabel.attributedText = attributed
        IagreeLabel.isUserInteractionEnabled = true
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleLabelTap(_:)))
        IagreeLabel.addGestureRecognizer(tap)
    }
    
    @objc func handleLabelTap(_ gesture: UITapGestureRecognizer) {
        guard let label = gesture.view as? UILabel,
              let attributedText = label.attributedText else { return }
        
        let layoutManager = NSLayoutManager()
        let textContainer = NSTextContainer(size: label.bounds.size)
        let textStorage = NSTextStorage(attributedString: attributedText)
        
        layoutManager.addTextContainer(textContainer)
        textStorage.addLayoutManager(layoutManager)
        
        textContainer.lineFragmentPadding = 0
        textContainer.maximumNumberOfLines = label.numberOfLines
        textContainer.lineBreakMode = label.lineBreakMode
        
        let location = gesture.location(in: label)
        let glyphIndex = layoutManager.glyphIndex(for: location, in: textContainer)
        
        // Detect tap on substrings
        let fullText = attributedText.string
        let termsRange = (fullText as NSString).range(of: "Terms of conditions")
        let privacyRange = (fullText as NSString).range(of: "Privacy Policy")
        
        if NSLocationInRange(glyphIndex, termsRange) {
            // TODO: navigate to Terms of Conditions screen
            if let url = URL(string: "https://ltlc.us/terms-and-conditions") {
                UIApplication.shared.open(url)
            }
        } else if NSLocationInRange(glyphIndex, privacyRange) {
            // TODO: navigate to Privacy Policy screen
            if let url = URL(string: "https://ltlc.us/privacy-policy") {
                UIApplication.shared.open(url)
            }
        }
    }
    
    func fontsize(){
        FontManager.shared.setLabelFont([titleLabel], font: .Poppins_Bold, size: 32)
        FontManager.shared.setLabelFont([EnteryourLabel], font: .Poppins_Regular, size: 14)
        FontManager.shared.setTextFieldFont([phoneTF], font: .Poppins_Medium, size: 13)
        FontManager.shared.setLabelFont([IagreeLabel], font: .Poppins_Regular, size: 16)
        FontManager.shared.setButtonFont([signupBtn], font: .Poppins_Medium, size: 21)
        FontManager.shared.setLabelFont([alreadyHaveaccountLabel], font: .Poppins_Regular, size: 14)
        FontManager.shared.setButtonFont([signInBtn], font: .Poppins_Medium, size: 14)
    }
    
}
