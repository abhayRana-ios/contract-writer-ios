//
//  LTLCManageClass.swift
//  ContractWriterUser
//
//  Created by Dharmani Apps on 06/01/26.
//

import Foundation

func storeCredential(email: String, password: String) {
    Keychain.save(email, forKey: KeychainKey.userEmail)
    Keychain.save(password, forKey: KeychainKey.userPassword)
}

func removeCredential() {
    Keychain.delete(forKey: KeychainKey.userEmail)
    Keychain.delete(forKey: KeychainKey.userPassword)
}
