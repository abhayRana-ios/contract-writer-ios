//
//  AuthManager.swift
//  ContractWriterUser
//
//  Created by Dharmani Apps on 17/02/26.
//

import Foundation
import FirebaseAuth
import SVProgressHUD

class AuthManager {

    static let shared = AuthManager()
    private var auth: Auth {
        return Auth.auth()
    }

    private var verificationId: String?

    func startAuth(phoneNumber: String, completion: @escaping (Bool) -> Void) {
        SVProgressHUD.show()
        PhoneAuthProvider.provider().verifyPhoneNumber(phoneNumber, uiDelegate: nil) { [weak self] verificationId, error in
            SVProgressHUD.dismiss()
            guard let verificationId = verificationId, error == nil else {
                #if DEBUG
                print("Phone auth error:", error?.localizedDescription ?? "unknown")
                #endif
                let desc = error?.localizedDescription ?? ""
                if desc == "TOO_SHORT" || desc == "TOO_LONG" || desc == "Invalid format." {
                    NotificationAlert.NotificationAlert(titles: "Please enter a valid mobile number")
                } else {
                    NotificationAlert.NotificationAlert(titles: desc.isEmpty ? "Something went wrong" : desc)
                }
                completion(false)
                return
            }
            self?.verificationId = verificationId
            completion(true)
        }
    }

    public func verifyCode(smsCode: String, completion: @escaping (Bool) -> Void) {
        guard let verificationId = verificationId else {
            completion(false)
            return
        }

        let credential = PhoneAuthProvider.provider().credential(
            withVerificationID: verificationId,
            verificationCode: smsCode
        )
        auth.signIn(with: credential) { _, error in
            if let error = error {
                #if DEBUG
                print("OTP verification error:", error.localizedDescription)
                #endif
                NotificationAlert.NotificationAlert(titles: "Invalid OTP. Please check and try again.")
                completion(false)
                return
            }
            completion(true)
        }
    }
}
