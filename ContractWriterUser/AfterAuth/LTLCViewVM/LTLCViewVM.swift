//
//  LTLCViewVM.swift
//  LTLC
//
//  Created by Dharmani Apps on 06/01/26.
//

import Foundation
import Alamofire
import SVProgressHUD

// @MainActor ensures all property reads/writes happen on the main thread,
// eliminating data races with Alamofire background callbacks.
@MainActor
class LTLCVM {

    // weak prevents the ViewModel ↔ ViewController retain cycle.
    weak var observer: (any LTLCProtocol)?

    var profileData: AuthData?
    var serviceCategoryData: [ServiceCategory]?
    var contractOrEstimateList: [getAllUserContractOrEstimateData] = []
    var contractDetailData: getAllUserContractDetailData?
    var contractInvoiceDetailData: InVoiceDetailData?
    var signatureData: SignatureData?
    var invoiceList: [InvoiceListData]?
    var invoiceDetail: InvoiceDetailData?
    var cardList: [cardArrData]?
    var orderList: [InvoiceListData]?
    var orderDetail: InvoiceDetailData?
    var signatureID: String?
    var newprofileData: AuthData?
    var currentPage = 1
    var isFetching = false
    let perPage = 10
    var totalContractCount: String?

    init(observer: (any LTLCProtocol)? = nil) {
        self.observer = observer
    }

    // Maps raw network/decoding errors to a user-safe string.
    // Raw Alamofire/Swift errors contain internal type names that must never
    // appear in a user-facing banner.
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

    private func handleFailure(errorDescription: String) {
        if errorDescription.contains("Response could not be decoded") {
            NotificationAlert.NotificationAlert(titles: "Something went wrong with server. Please try again later or with a different internet connection.")
        } else if errorDescription.contains("Response status code was unacceptable: 404.") {
        }else {
            NotificationAlert.NotificationAlert(titles: errorDescription)
        }
        observer?.failed(error: errorDescription)
    }
    
    // MARK: - Signature

    func addSignaturebyOrder(param: LTLCParam) {
        LTLCViewApiService.addSignatureToOrder(param: param).FormDataRequest(t: AuthData.self) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        self.signatureID = data.data?.id.map { "\($0)" }
                        self.observer?.getSignature()
                    } else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    self.handleFailure(errorDescription: error.localizedDescription)
                }
            }
        }
    }

    func getSignature() {
        LTLCViewApiService.getSignature.request(t: AuthData.self) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        self.profileData = data.data
                        self.observer?.success()
                    } else if data.status == 404{
                        
                    }else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    self.handleFailure(errorDescription: error.localizedDescription)
                }
            }
        }
    }

    func addSignature(param: LTLCParam, imageData: Data?, imageParam: String?) {
        LTLCViewApiService.addSignature(param: param).FormDataRequest(t: AuthData.self, imageData: imageData, imageParam: imageParam ?? "") { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        self.signatureID = data.data?.id.map { "\($0)" }
                        self.newprofileData = data.data
                        self.observer?.getContractData()
                        NotificationAlert.NotificationAlert(titles: data.message ?? "Signature uploaded successfully")
                    } else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    self.handleFailure(errorDescription: error.localizedDescription)
                }
            }
        }
    }

    func addSignatureOnContractAgreementApi(param: LTLCParam, signatureData: Data?) {
        LTLCViewApiService
            .addSignatureOnContractAgreement(param: param)
            .FormDataRequest(t: SignatureData.self, imageData: signatureData, imageParam: "signature") { result in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    switch result {
                    case .success(let data):
                        if data.status == 200 {
                            NotificationAlert.NotificationAlert(titles: data.message ?? "Signature uploaded successfully")
                            self.observer?.getSignature()
                        } else {
                            NotificationAlert.NotificationAlert(titles: data.message ?? "")
                        }
                    case .failure(let error):
                        self.handleFailure(errorDescription: error.localizedDescription)
                    }
                }
            }
    }

    func getSignatureAPI() {
        LTLCViewApiService.getSignature.request(t: SignatureData.self, showLoader: true) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let response):
                    if response.status == 200 {
                        self.signatureData = response.data
                        self.observer?.success()
                    }else if response.status == 404{
                        
                    }else {
                        NotificationAlert.NotificationAlert(titles: response.message ?? "Something went wrong")
                    }
                case .failure(let error):
                    self.handleFailure(errorDescription: error.localizedDescription)
                }
            }
        }
    }

    // MARK: - Invoices

    func getInvoiceListing(search: String?) {
        LTLCViewApiService.getAllUserInvoices(search: search ?? "").request(t: [InvoiceListData].self) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        self.invoiceList = data.data ?? []
                        self.observer?.success()
                    } else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    self.handleFailure(errorDescription: error.localizedDescription)
                }
            }
        }
    }

    func getInvoiceDetail(invoiceID: String?) {
        LTLCViewApiService.getUserInvoiceDetail(invoiceID: invoiceID ?? "").request(t: InvoiceDetailData.self) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        self.invoiceDetail = data.data
                        self.observer?.success()
                    } else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    self.handleFailure(errorDescription: error.localizedDescription)
                }
            }
        }
    }

    // MARK: - Orders

    func getOrderListing(search: String?) {
        LTLCViewApiService.getAllUserOrders(search: search ?? "").request(t: [InvoiceListData].self) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        self.orderList = data.data ?? []
                        self.observer?.success()
                    } else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    self.handleFailure(errorDescription: error.localizedDescription)
                }
            }
        }
    }

    func getOrderDetail(orderId: String?) {
        LTLCViewApiService.getUserOrderDetail(orderID: orderId ?? "").request(t: InvoiceDetailData.self) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        self.orderDetail = data.data
                        self.observer?.getContractDetailData()
                    } else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    self.handleFailure(errorDescription: error.localizedDescription)
                }
            }
        }
    }

    // MARK: - Payment

    func cardListing() {
        LTLCViewApiService.getcardList.request(t: [cardArrData].self) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        self.cardList = data.data ?? []
                        self.observer?.success()
                    } else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    self.handleFailure(errorDescription: error.localizedDescription)
                }
            }
        }
    }

    func addCard(param: AddCardParam) {
        LTLCViewApiService.addCard(param: param).FormDataRequest(t: AuthData.self) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        self.observer?.success()
                    } else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    self.handleFailure(errorDescription: error.localizedDescription)
                }
            }
        }
    }

    func proceedPay(param: ChargeCustomerParam) {
        LTLCViewApiService.proceedPay(param: param).FormDataRequest(t: AuthData.self) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        self.observer?.getSignature()
                    } else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    self.handleFailure(errorDescription: error.localizedDescription)
                }
            }
        }
    }
    
    func proceedDelePay(param: ChargeCustomerParam) {
        LTLCViewApiService.proceedPay(param: param).FormDataRequest(t: AuthData.self) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        self.observer?.getSignature()
                    } else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    self.handleFailure(errorDescription: error.localizedDescription)
                }
            }
        }
    }

    func deleteCard(id: String) {
        LTLCViewApiService.deleteCard(id: id).request(t: AuthData.self, showLoader: true) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let response):
                    if response.status == 200 {
                        self.observer?.getContractDetailData()
                    } else {
                        NotificationAlert.NotificationAlert(titles: response.message ?? "Something went wrong")
                    }
                case .failure(let error):
                    self.handleFailure(errorDescription: error.localizedDescription)
                }
            }
        }
    }

    func customerRegister() {
        LTLCViewApiService.customerRegister.request(t: AuthData.self, showLoader: true) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let response):
                    if response.status == 200 {
                        self.observer?.getContractData()
                    } else {
                        NotificationAlert.NotificationAlert(titles: response.message ?? "Something went wrong")
                    }
                case .failure(let error):
                    self.handleFailure(errorDescription: error.localizedDescription)
                }
            }
        }
    }

    // MARK: - Profile

    func getProfile() {
        LTLCViewApiService.getProfile.request(t: AuthData.self) { result in
            print(result)
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        self.profileData = data.data
                        ProfileSessionStore.shared.update(data.data)
                        self.observer?.success()
                    } else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    self.handleFailure(errorDescription: friendlyMessage(error.localizedDescription))
                }
            }
        }
    }

    func updateProfileDetail(param: LTLCParam, profileData: Data?, imageParam: String?) {
        LTLCViewApiService.updateProfile(param: param).FormDataRequest(t: AuthData.self, imageData: profileData, imageParam: imageParam ?? "") { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let data):
                    if data.status == 200 {
                        self.profileData = data.data
                        ProfileSessionStore.shared.update(data.data)
                        NotificationAlert.NotificationAlert(titles: data.message ?? "Profile updated successfully")
                        self.observer?.success()
                    } else {
                        NotificationAlert.NotificationAlert(titles: data.message ?? "")
                    }
                case .failure(let error):
                    self.handleFailure(errorDescription: error.localizedDescription)
                }
            }
        }
    }

    func companySize() {
        LTLCViewApiService.companySize.request(t: [ServiceCategory].self, showLoader: true) { result in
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
                    self.handleFailure(errorDescription: error.localizedDescription)
                }
            }
        }
    }

    func changePassword(param: LTLCParam) {
        guard let currentPassword = param.old_password, !currentPassword.isEmpty else {
            NotificationAlert.NotificationAlert(titles: "Please enter current password")
            return
        }
        guard let newPassword = param.password, !newPassword.isEmpty else {
            NotificationAlert.NotificationAlert(titles: "Please enter new password")
            return
        }
        guard let confirmPassword = param.password_confirmation, !confirmPassword.isEmpty else {
            NotificationAlert.NotificationAlert(titles: "Please confirm your new password")
            return
        }
        guard newPassword.count >= 8 else {
            NotificationAlert.NotificationAlert(titles: "Password must be at least 8 characters")
            return
        }
        guard newPassword != currentPassword else {
            NotificationAlert.NotificationAlert(titles: "New password must be different from current password")
            return
        }
        guard newPassword == confirmPassword else {
            NotificationAlert.NotificationAlert(titles: "Passwords do not match")
            return
        }

        let url = LTLCViewApiService.changePassword(param: param).path
        let headers: HTTPHeaders = [
            "Authorization": "Bearer \(DataManager.token ?? "")",
            "Accept": "application/json"
        ]
        let params: [String: Any] = [
            "old_password": currentPassword,
            "password": newPassword,
            "password_confirmation": confirmPassword
        ]

        SVProgressHUD.show()
        AFWrapperClass.shared.requestPOSTURL(url, params: params, headers: headers) { response in
            Task { @MainActor [weak self] in
                SVProgressHUD.dismiss()
                guard let self else { return }
                let status = response["status"] as? Int ?? 0
                let message = response["message"] as? String ?? "Something went wrong"
                if status == 200 {
                    NotificationAlert.NotificationAlert(titles: response["message"] as? String ?? "Password changed successfully")
                    self.observer?.success()
                } else {
                    NotificationAlert.NotificationAlert(titles: message)
                }
            }
        } failure: { _ in
            Task { @MainActor in
                SVProgressHUD.dismiss()
                NotificationAlert.NotificationAlert(titles: "Something went wrong. Please try again.")
            }
        }
    }

    // MARK: - Contracts

    func getAllUserContractOrEstimateAPI(search: String?,showLoader:Bool) {
        LTLCViewApiService.getAllUserContractOrEstimate(search: search ?? "").request(t: [getAllUserContractOrEstimateData].self, showLoader: showLoader) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let response):
                    if response.status == 200 {
                        self.contractOrEstimateList = response.data ?? []
                        self.observer?.getContractData()
                    } else {
                        NotificationAlert.NotificationAlert(titles: response.message ?? "Something went wrong")
                    }
                case .failure(let error):
                    self.handleFailure(errorDescription: error.localizedDescription)
                }
            }
        }
    }

    func getAllUserContractDetailAPI(id: Int) {
        LTLCViewApiService.getAllUserContractDetail(id: id).request(t: getAllUserContractDetailData.self, showLoader: true) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let response):
                    if response.status == 200 {
                        self.contractDetailData = response.data
                        self.observer?.getContractDetailData()
                    } else {
                        NotificationAlert.NotificationAlert(titles: response.message ?? "Something went wrong")
                    }
                case .failure(let error):
                    self.handleFailure(errorDescription: error.localizedDescription)
                }
            }
        }
    }

    func getAllUserContractInvoiceDetailAPI(id: Int) {
        LTLCViewApiService.getUserEstimateInvoiceDetail(id: id).request(t: InVoiceDetailData.self, showLoader: true) { result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch result {
                case .success(let response):
                    if response.status == 200 {
                        self.contractInvoiceDetailData = response.data
                        self.observer?.success()
                    } else {
                        NotificationAlert.NotificationAlert(titles: response.message ?? "Something went wrong")
                    }
                case .failure(let error):
                    self.handleFailure(errorDescription: error.localizedDescription)
                }
            }
        }
    }
}
