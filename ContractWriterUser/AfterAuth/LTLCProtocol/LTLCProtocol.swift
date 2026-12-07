//
//  LTLCProtocol.swift
//  LTLC
//
//  Created by Dharmani Apps on 06/01/26.
//

import Foundation

protocol LTLCProtocol: AnyObject {
    func success()
    func getProfileData()
    func appleLoginSuccess()
    func googleLoginSuccess()
    func getContractData()
    func getSignature()
    func getContractDetailData()
    func failed(error: String)
}
