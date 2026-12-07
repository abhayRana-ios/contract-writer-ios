//
//  LTLCApiService.swift
//  LTLC
//
//  Created by Dharmani Apps on 06/01/26.
//

import Foundation
import Alamofire

enum LTLCViewApiService: APIService {
    
    //    MARK: API'S
    case getProfile
    case updateProfile(param:LTLCParam)
    case companySize
    case changePassword(param:LTLCParam)
    case getAllUserContractOrEstimate(search:String)
    case getAllUserContractDetail(id: Int)
    case getUserEstimateInvoiceDetail(id: Int)
    case getSignature
    case addSignatureOnContractAgreement(param:LTLCParam)
    case addSignature(param:LTLCParam)

//    MARK: INVOICE API'S
    case getAllUserInvoices(search:String)
    case getUserInvoiceDetail(invoiceID:String)

//    MARK: ORDER API'S
    case getAllUserOrders(search:String)
    case getUserOrderDetail(orderID:String)
    case addSignatureToOrder(param:LTLCParam)
    
    //MARK: PaymentApi's
    case getcardList
    case addCard(param:AddCardParam)
    case proceedPay(param:ChargeCustomerParam)
    case deleteCard(id:String)
    case customerRegister
    
    var path: String {
        var path = ""
        switch self {
        case .getProfile:
            path = Constant.baseUrl + "getProfile"
        case .updateProfile(param: _):
            path = Constant.baseUrl + "updateProfile"
        case .companySize:
            path = Constant.baseUrl + "companySize"
        case .changePassword(param: _):
            path = Constant.baseUrl + "changePassword"
        case .getAllUserContractOrEstimate(search: let search):
            let s1 = search.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? search
            path = Constant.baseUrl + "getAllUserContractOrEstimate?search=\(s1)"
        case .getAllUserContractDetail(let id):
            path = Constant.baseUrl + "getAllUserContractOrEstimateDetail/\(id)"
        case .getUserEstimateInvoiceDetail(let id):
            path = Constant.baseUrl + "getUserEstimateOrContractInvoiceDetail/\(id)"
        case .getSignature:
            path = Constant.baseUrl + "getSignature"
        case .addSignatureOnContractAgreement:
            path = Constant.baseUrl + "addSignatureOnContractAgreement"
        case .getAllUserInvoices(search: let search):
            let s2 = search.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? search
            path = Constant.baseUrl + "getAllUserInvoices?search=\(s2)"
        case .getUserInvoiceDetail(invoiceID: let invoiceID):
            let encInvoiceID = invoiceID.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? invoiceID
            path = Constant.baseUrl + "getUserInvoiceDetail/\(encInvoiceID)"
        case .getAllUserOrders(search: let search):
            let s3 = search.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? search
            path = Constant.baseUrl + "getAllUserOrders?search=\(s3)"
        case .getUserOrderDetail(orderID: let orderID):
            let encOrderID = orderID.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? orderID
            path = Constant.baseUrl + "getUserOrderDetail/\(encOrderID)"
        case .addSignatureToOrder(param: ):
            path = Constant.baseUrl + "addSignatureToOrder"
        case .addSignature(param: let param):
            path = Constant.baseUrl + "addSignature"
        case .getcardList:
            path = Constant.baseUrl + "stax/getUserCards"
        case .addCard(param: _):
            path = Constant.baseUrl + "stax/addCard"

        case .deleteCard(id: let id):
            let encCardID = id.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? id
            path = Constant.baseUrl + "stax/deleteCard/\(encCardID)"

        case .customerRegister:
            path = Constant.baseUrl + "stax/createCustomer"
        case .proceedPay(param: let param):
            path = Constant.baseUrl + "stax/chargeCustomer"
        }
        return path
    }

    var resource: LTLCResource {
        switch self {
        case .getProfile:
            return LTLCResource(method: .GET, parameter: [:])
        case .updateProfile(param: let param):
            return LTLCResource(method: .POST, parameter: param.convertToDict)
        case .companySize:
            return LTLCResource(method: .GET, parameter: [:])
        case .changePassword(param: let param):
            return LTLCResource(method: .POST, parameter: param.convertToDict)
        case .getAllUserContractOrEstimate:
            return LTLCResource(method: .GET, parameter: [:])
        case .getAllUserContractDetail:
            return LTLCResource(method: .GET, parameter: [:])
        case .getUserEstimateInvoiceDetail:
            return LTLCResource(method: .GET, parameter: [:])
        case .getSignature:
            return LTLCResource(method: .GET, parameter: [:])
        case .addSignatureOnContractAgreement(param: let param):
            return LTLCResource(method: .POST, parameter: param.convertToDict)
        case .getAllUserInvoices:
            return LTLCResource(method: .GET, parameter: [:])
        case .getUserInvoiceDetail:
            return LTLCResource(method: .GET, parameter: [:])
        case .getAllUserOrders:
            return LTLCResource(method: .GET, parameter: [:])
        case .getUserOrderDetail:
            return LTLCResource(method: .GET, parameter: [:])
        case .addSignatureToOrder(param: let param):
            return LTLCResource(method: .POST, parameter: param.convertToDict)
        case .addSignature(param: let param):
            return LTLCResource(method: .POST, parameter: param.convertToDict)
        case .getcardList:
            return LTLCResource(method: .GET, parameter: [:])
        case .addCard(param: let param):
            return LTLCResource(method: .POST, parameter: param.convertToDict)
        case .deleteCard:
            return LTLCResource(method: .DELETE, parameter: [:])
        case .customerRegister:
            return LTLCResource(method: .POST, parameter: [:])
        case .proceedPay(param: let param):
            return LTLCResource(method: .POST, parameter: param.convertToDict)
        }
    }

}
