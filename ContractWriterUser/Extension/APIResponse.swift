//
//  APIResponse.swift
//  ContractWriterUser
//
//  Created by Dharmani Apps on 06/01/26.
//

import Foundation
struct APIResponse<T: Codable>: Codable{
    var responseCode:Int?
    var status: Int?
    var success:Bool?
    var total:String?
    var message: String?
    var responseMessage:String?
    var responseData: T?
    var data: T?
}
