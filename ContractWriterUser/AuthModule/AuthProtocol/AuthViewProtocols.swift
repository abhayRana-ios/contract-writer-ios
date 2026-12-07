//
//  AuthViewProtocols.swift
//  LTLC
//
//  Created by Dharmani Apps on 05/01/26.
//

import Foundation

protocol AuthProtocol: AnyObject {
    func success()
    func getProfileData()
    func appleLoginSuccess()
    func googleLoginSuccess()
    func failed(error: String)
}
