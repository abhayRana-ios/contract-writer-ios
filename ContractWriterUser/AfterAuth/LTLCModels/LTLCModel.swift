//
//  LTLCModel.swift
//  LTLC
//
//  Created by Dharmani Apps on 06/01/26.
//

import Foundation

struct LTLCParam:Codable{
    var order_id:String?
    var username:String?
    var country_iso:String?
    var country_code:String?
    var old_password:String?
    var password:String?
    var password_confirmation:String?
    var phone_number:String?
    var role:String?
    var company_name:String?
    var company_size_id:String?
    var company_registration_number:String?
    var search: String?
    var signature_id: Int?
    var contract_agreement_id: Int?
    var estimate_and_contract_id: Int?
    var signature: String?
}

struct getAllUserContractOrEstimateData: Codable{
    let id : Int?
    let unique_code : String?
    let organization_name : String?
    let phone_number : String?
    let client_user_type:String?
    let company_name : String?
    let company_registration_number : String?
    let name : String?
    let job_name : String?
    let estimate_date : String?
    let estimate_type : String?
    let estimate_type_id : Int?
    let total_amount : String?
    let invoice_count : Int?
    let is_pay_button : Bool?
    let payment_status : String?
    let orders_total : String?
    let order_count : Int?
    let total_note : String?
}

struct getAllUserContractDetailData: Codable{
    let id : Int?
    let unique_code : String?
    let user_id : Int?
    let estimate_type_id : Int?
    let contact_id : Int?
    let authorized_signature_id : Int?
    let contract_agreement_id : Int?
    let coupon_code_id : Int?
    let contract_signature_id : Int?
    let coupon_code : String?
    let coupon_code_price : String?
    let discount : String?
    let sales_tax_included : Int?
    let tax_amount : String?
    let notes : String?
    let grand_total : String?
    let status : Int?
    let job_name: String?
    let company_name: String?
    let alt_company_name: String?
    let phone_number: String?
    let email: String?
    let project_address: String?
    let project_city_state: String?
    let zip_code: String?
    let estimate_type : Estimate_type?
    let authorized_signature : Authorized_signature?
    let contact : ContactData?
    let agreement : Agreement?
    let rooms : [Rooms]?
    let room_items : [RoomItems]?
    let rooms_total : String?
    let discount_amount : String?
    let coupon_amount : String?
    let agreement_signed: Bool?
    let authorized_signed: Bool?
    let payment_status:Int?
}
struct Estimate_type : Codable {
    let id : Int?
    let name : String?
}
struct Authorized_signature : Codable {
    let id : Int?
    let user_id : Int?
    let file_path : String?
    let file_url : String?
}
struct ContactData : Codable {
    let id : Int?
    let date : String?
    let user_type_id : Int?
    let first_name : String?
    let last_name : String?
    let contact_number : String?
    let country_code : String?
    let alt_contact_number : String?
    let alt_country_code : String?
    let email : String?
    let alt_email : String?
    let user_type : String?
    let project_address : String?
    let project_city_state : String?
    let zip_code : String?
    let additional_address : Int?
    let alt_project_address : String?
    let alt_project_city_state : String?
    let alt_zip_code : String?
    let status_id : Int?
    let notes : String?
    let status : String?
    let files : [filesArrData]?
}

struct Agreement : Codable {
    let id : Int?
    let name : String?
    let payment_terms : String?
    let sale_terms : String?
    let preliminary_notice : String?
    let fairness_agreement : String?
    let next_step : String?
    let miscellaneous_language : String?
}

struct Rooms : Codable {
    let id : Int?
    let service_id : Int?
    let name : String?
}

struct RoomItems : Codable {
    let service_id : Int?
    let name : String?
    let items : Int?
}

struct InVoiceDetailData : Codable {
    let id : Int?
    let unique_code : String?
    let organization_name : String?
    let company_name : String?
    let company_registration_number : String?
    let name : String?
    let job_name : String?
    let estimate_date : String?
    let estimate_type : String?
    let estimate_type_id : Int?
    let invoice_date : String?
    let invoice_count : Int?
    let total_amount : String?
    let phone_number : String?
    let invoices : [Invoices]?
}

struct Invoices : Codable {
    let invoice_no : Int?
    let invoice_id : Int?
    let amount : String?
    let payment_status : String?
    let is_pay_button : Bool?
}

struct GetSignatureModel : Codable {
    let success : Bool?
    let status : Int?
    let message : String?
    let data : SignatureData?
}

struct SignatureData : Codable {
    let id : Int?
    let user_id : Int?
    let file_path : String?
    let file_url : String?
}

struct InvoiceListData:Codable{
    var id:Int?
    var contract_id:String?
    var order_id:String?
    var client_name:String?
    var client_job_name:String?
    var order_date:String?
    var phone_number:String?
    var client_contact_number:String?
    var organization_company_name:String?
    var organization_company_contact_number:String?
    var date: String?
    var client_user_type: String?
    var total_amount:String?
    var is_pay_button:Bool?
    var payment_status:String?
}


struct InvoiceDetailData:Codable{
    var id:Int?
    var contract_id:String?
    var order_id:String?
    var name:String?
    var country_code:String?
    var phone_number:String?
    var company_name:String?
    var full_phone:String?
    var address:String?
    var job_name:String?
    var amount:String?
    var payment_status:Int?
    var total_price:String?
    var notes:String?
    var status:Int?
    var is_paid:Int?
    var user_id:Int?
    var contact_id:Int?
    var signature: authorizedSignatureData?
    var signature_id:Int?
    var is_signed:Bool?
    var estimate_and_contract_id:Int?
    var contact:FullDetailData?
    var files:[filesArrData]?
    var billings:[BillingItem]?
}

// Billing line items listed under the Billing section of a change order.
struct BillingItem:Codable{
    var id:Int?
    var object_type:Int?
    var object_id:Int?
    var title:String?
    var description:String?
    var unit:String?
    var quantity:String?
    var unit_price:String?
    var price:String?
}

extension BillingItem {
    /// Quantity comes back as "1.00" / "2.50", show it as "1" / "2.5".
    var quantityText:String {
        guard let quantity, let number = Double(quantity) else { return quantity ?? "0" }
        return number == number.rounded() ? String(Int(number)) : String(number)
    }
    var unitPriceText:String { "$\(unit_price ?? "0")" }
    var totalText:String { "$\(price ?? "0")" }
}

struct authorizedSignatureData : Codable {
    let id: Int?
    let user_id: Int?
    let file_path: String?
    let file_url:String?
}
struct FullDetailData:Codable{
    var id: Int?
    var date:String?
    var credentials_sent:Bool?
    var user_type_id:Int?
    var job_name:String?
    var first_name:String?
    var last_name:String?
    var contact_number:String?
    var country_code:String?
    var country_iso:String?
    var alt_contact_number:String?
    var alt_country_code:String?
    var email:String?
    var alt_email:String?
    var user_type:String?
    var project_address:String?
    var project_city_state:String?
    var zip_code:String?
    var additional_address:Int?
    var alt_project_address:String?
    var alt_project_city_state:String?
    var alt_zip_code:String?
    var status_id:Int?
    var notes:String?
    var status:String?
    var files:[filesArrData]?
}

struct filesArrData:Codable{
    var id:Int?
    var type:Int?
    var object_id:String?
    var file_url:String?
    var file_path:String?
    var file_type:String?
    var user_id:Int?
    var date: String?
    var time: String?
    var description: String?
}

struct cardArrData:Codable{
    var card_id, nickname, person_name, card_type: String?
    var card_last_four, card_exp: String?
    var is_default: Int?

}
