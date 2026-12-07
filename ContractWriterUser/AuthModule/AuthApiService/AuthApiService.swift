//
//  AuthApiService.swift
//  LTLC
//
//  Created by Dharmani Apps on 05/01/26.
//

import Foundation
import Alamofire

enum AuthViewApiService: APIService {
    
    //    MARK: API'S
    case signup(param:AuthParam)
    case login(param:AuthParam)
    case appleLogin(param:AuthParam)
    case googleLogin(param:AuthParam)
    case updateProfile(param:AuthParam)
    case forgetPassword(param:AuthParam)
    case changePassword(param:AuthParam)
    case logout
    case deleteAccount
    case companySize
    case checkPhoneNumberAndEmail(param:AuthParam)
    
    var path: String {
        var path = ""
        switch self {
        case .signup(param: _):
            path = Constant.baseUrl + "signup"
        case .login(param: _):
            path = Constant.baseUrl + "login"
        case .appleLogin(param: _):
            path = Constant.baseUrl + "appleLogin"
        case .googleLogin(param: _):
            path = Constant.baseUrl + "googleLogin"
        case .updateProfile(param: _):
            path = Constant.baseUrl + "updateProfile"
        case .forgetPassword(param: _):
            path = Constant.baseUrl + "forgetPassword"
        case .changePassword(param: _):
            path = Constant.baseUrl + "changePassword"
        case .logout:
            path = Constant.baseUrl + "logout"
        case .deleteAccount:
            path = Constant.baseUrl + "deleteAccount"
        case .companySize:
            path = Constant.baseUrl + "companySize"
        case .checkPhoneNumberAndEmail(param: _):
            path = Constant.baseUrl + "checkPhoneNumber"
        }
        return path
    }

    var resource: LTLCResource {
        switch self {
        case .signup(param: let param):
            return LTLCResource(method: .POST, parameter: param.convertToDict)
        case .login(param: let param):
            return LTLCResource(method: .POST, parameter: param.convertToDict)
        case .appleLogin(param: let param):
            return LTLCResource(method: .POST, parameter: param.convertToDict)
        case .googleLogin(param: let param):
            return LTLCResource(method: .POST, parameter: param.convertToDict)
        case .updateProfile(param: let param):
            return LTLCResource(method: .POST, parameter: param.convertToDict)
        case .forgetPassword(param: let param):
            return LTLCResource(method: .POST, parameter: param.convertToDict)
        case .changePassword(param: let param):
            return LTLCResource(method: .POST, parameter: param.convertToDict)
        case .logout:
            return LTLCResource(method: .POST, parameter: [:])
        case .deleteAccount:
            return LTLCResource(method: .DELETE, parameter: [:])
        case .companySize:
            return LTLCResource(method: .GET, parameter: [:])
        case .checkPhoneNumberAndEmail(param: let param):
            return LTLCResource(method: .POST, parameter: param.convertToDict)
        }
    }

}
    
    
