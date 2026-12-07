//
//  AuthVM.swift
//  LTLC
//
//  Created by Dharmani Apps on 05/01/26.
//

import Foundation
import UIKit

// @MainActor ensures all property reads/writes and observer callbacks
// happen on the main thread, eliminating data races with Alamofire callbacks.
@MainActor
class AuthVM {

    // weak prevents the ViewModel ↔ ViewController retain cycle.
    weak var observer: (any AuthProtocol)?
    var registerData: AuthData?
    var serviceCategoryData: [ServiceCategory]?

    init(observer: (any AuthProtocol)? = nil) {
        self.observer = observer
    }

    // MARK: - Login

    func loginAPi(param: AuthParam, isRememberMe: Bool) {
        guard let email = param.email, !email.isEmpty else {
            NotificationAlert.NotificationAlert(titles: ConstantStringMsg.emailAddress)
            return
        }
        guard isValidEmail(email) else {
            NotificationAlert.NotificationAlert(titles: ConstantStringMsg.validEmailAddress)
            return
        }
        guard let password = param.password, !password.isEmpty else {
            NotificationAlert.NotificationAlert(titles: ConstantStringMsg.password)
            return
        }
        AuthViewApiService.login(param: param).FormDataRequest(t: AuthData.self) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        self.registerData = data.data
                        DataManager.token = data.data?.auth_token ?? ""
                        self.observer?.success()
                    } else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    self.observer?.failed(error: friendlyMessage(error.localizedDescription))
                }
            }
        }
    }

    // MARK: - Sign Up

    func signup(param: AuthParam, isTermsAccepted: Bool) {
        AuthViewApiService.signup(param: param).FormDataRequest(t: AuthData.self) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        self.registerData = data.data
                        DataManager.token = data.data?.auth_token ?? ""
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                        self.observer?.success()
                    } else if data.status == 404 {
                        // Route every non-200 through `failed` so the screen can unlock itself.
                        self.observer?.failed(error: "User not found")
                    } else {
                        self.observer?.failed(error: data.message ?? "Something went wrong")
                    }
                case .failure(let error):
                    self.observer?.failed(error: friendlyMessage(error.localizedDescription))
                }
            }
        }
    }

    // MARK: - Check Email or PhoneNumber

    func checkEmailOrPhoneNumber(param: AuthParam,sendButton:UIButton!) {
        AuthViewApiService.checkPhoneNumberAndEmail(param: param).FormDataRequest(t: AuthData.self,showLoader: false) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    sendButton.isUserInteractionEnabled = true
                    if data.status == 200 {
                        self.observer?.success()
                    } else {
                        // Route every non-200 through `failed` so the screen can unlock itself.
                        self.observer?.failed(error: data.message ?? "Something went wrong")
                    }
                case .failure(let error):
                    sendButton.isUserInteractionEnabled = true
                    self.observer?.failed(error: friendlyMessage(error.localizedDescription))
                }
            }
        }
    }

    // MARK: - Forgot Password

    func forgot(param: AuthParam) {
        guard let email = param.email, !email.isEmpty else {
            NotificationAlert.NotificationAlert(titles: ConstantStringMsg.emailAddress)
            return
        }
        guard isValidEmail(email) else {
            NotificationAlert.NotificationAlert(titles: ConstantStringMsg.validEmailAddress)
            return
        }
        AuthViewApiService.forgetPassword(param: param).FormDataRequest(t: AuthData.self) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                        self.observer?.success()
                    } else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    self.observer?.failed(error: friendlyMessage(error.localizedDescription))
                }
            }
        }
    }

    // MARK: - Company Size

    func companySize() {
        AuthViewApiService.companySize.request(t: [ServiceCategory].self, showLoader: true) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        self.serviceCategoryData = data.data ?? []
                        self.observer?.getProfileData()
                    } else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    self.observer?.failed(error: friendlyMessage(error.localizedDescription))
                }
            }
        }
    }

    // MARK: - Logout

    func logoutApi() {
        AuthViewApiService.logout.request(t: AuthData.self) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        DataManager.token = nil
                        DataManager.userName = nil
                        DataManager.profileImage = nil
                        ProfileSessionStore.shared.clear()
                        self.observer?.success()
                        NotificationAlert.NotificationAlert(titles: data.message ?? "Logged out successfully")
                    } else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    self.observer?.failed(error: error.localizedDescription)
                }
            }
        }
    }

    // MARK: - Delete Account

    func deleteAccount() {
        AuthViewApiService.deleteAccount.request(t: AuthData.self) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        DataManager.clearUserSession()
                        self.observer?.success()
                    } else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    self.observer?.failed(error: error.localizedDescription)
                }
            }
        }
    }

    // MARK: - Apple Login
    func appleLogin(param: AuthParam) {
        AuthViewApiService.appleLogin(param: param).FormDataRequest(t: AuthData.self) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        self.registerData = data.data
                        DataManager.token = data.data?.auth_token ?? ""
                        DataManager.profileImage = data.data?.profile_photo_url ?? ""
                        DataManager.userName = data.data?.username ?? ""
                        self.observer?.appleLoginSuccess()
                    } else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    print(error.localizedDescription)
                    print(error)
                    NotificationAlert.NotificationAlert(titles: error.localizedDescription)
                    self.observer?.failed(error: friendlyMessage(error.localizedDescription))
                }
            }
        }
    }

    // MARK: - Google Login

    func googleLogin(param: AuthParam) {
        AuthViewApiService.googleLogin(param: param).FormDataRequest(t: AuthData.self) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        self.registerData = data.data
                        DataManager.token        = data.data?.auth_token ?? ""
                        DataManager.profileImage = data.data?.profile_photo_url ?? ""
                        DataManager.userName     = data.data?.username ?? ""
                        
                        self.observer?.googleLoginSuccess()
                    } else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    NotificationAlert.NotificationAlert(titles: error.localizedDescription)
                    self.observer?.failed(error: friendlyMessage(error.localizedDescription))
                }
            }
        }
    }

    // MARK: - Error Helpers

    // Strips internal framework detail from error strings before they reach a
    // user-facing banner. Raw Alamofire/Swift errors must never appear in the UI.
    private func friendlyMessage(_ raw: String) -> String {
        if raw.contains("URLSessionTask failed") ||
           raw.contains("DecodingError") ||
           raw.contains("AFError") ||
           raw.contains("keyNotFound") ||
           raw.contains("typeMismatch") {
            return ConstantStringMsg.wrongMessage
        }
        return raw
    }

    // MARK: - Validation Helpers

    private func isValidEmail(_ email: String) -> Bool {
        let regex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}"
        return NSPredicate(format: "SELF MATCHES %@", regex).evaluate(with: email)
    }

    func isValidPassword(_ password: String) -> Bool {
        let regex = "^(?=.*[A-Z])(?=.*[a-z])(?=.*\\d)(?=.*[!@#$&*()_+=|<>?{}\\[\\]~-]).{8,}$"
        return NSPredicate(format: "SELF MATCHES %@", regex).evaluate(with: password)
    }
}
