//
//  AuthModel.swift
//  LTLC
//
//  Created by Dharmani Apps on 05/01/26.
//

import Foundation

struct AuthData:Codable {
    var id : Int?
    var organization_id: Int?
    var role: String?
    var username: String?
    var first_name: String?
    var last_name: String?
    var email: String?
    var email_verified_at: String?
    var country_code: String?
    var country_iso:String?
    var phone_number: String?
    var company_name: String?
    var company_registration_number: String?
    var company_size_id: Int?
    var apple_token: String?
    var google_token: String?
    var mobile_verified: Bool?
    var verification_link: String?
    var status: Bool?
    var auth_token: String?
    var company_size: String?
    var is_signup:Bool?
    var profile_photo_url: String?
    var file_path:String?
    var file_url:String?

}

struct SignUpAuthData:Codable {
    var id: Int?
    var organization_id:String?
    var role: String?
    var username: String?
    var first_name: String?
    var last_name: String?
    var email: String?
    var email_verified_at: String?
    var password:String?
    var password_confirmation:String?
    var country_code: String?
    var country_iso: String?
    var phone_number: String?
    var company_name: String?
    var company_registration_number: String?
    var company_size_id: Int?
    var status: Bool?
    var apple_token:String?
    var google_token:String?
    var verification_link: String?
    var company_size: String?
    var profile_photo_url: String?
    var is_signup:Bool?
    var mobile_verified: Bool?
    var auth_token: String?
    var isAgree:Bool?
}


struct AuthParam:Codable {
    var role:String?
    var first_name: String?
    var last_name: String?
    var username:String?
    var email:String?
    var access_token:String?
    var old_password:String?
    var password:String?
    var password_confirmation:String?
    var country_iso:String?
    var country_code:String?
    var phone_number:String?
    var is_signup:String?
    var company_name:String?
    var companySize:String?
    var company_registration_number:String?
    var company_size_id:String?
    var apple_token:String?
    var google_token:String?
    var device_token:String?
    var device_type:String?
}


struct AddCardParam:Codable {
    var full_name:String?
    var card_number:String?
    var card_cvv:String?
    var card_exp:String?
    var address_1:String?
    var address_city:String?
    var address_state:String?
    var address_zip:String?
    var address_country:String?
  
}

struct ChargeCustomerParam:Codable {
    var card_id:String?
    var amount:String?
    var object_type:String?
    var object_id:Int?
   
  
}
