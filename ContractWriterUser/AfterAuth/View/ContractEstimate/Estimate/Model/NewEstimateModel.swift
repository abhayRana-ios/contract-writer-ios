//
//  NewEstimateModel.swift
//  LTLC
//
//  Created by Dharmani Apps on 05/12/25.
//

struct NewEstimateModel: Codable {
    let success: Bool?
    let status: Int?
    let message: String?
    let data: EstimateData?
}

struct EstimateData: Codable {
    let id: Int?
    let unique_code: String?
    let user_id: Int?
    let estimate_type_id: Int?
    let contact_id: Int?
    let authorized_signature_id: Int?
    let contract_agreement_id: Int?
    let coupon_code_id: Int?
    let contract_signature_id: Int?
    let coupon_code: String?
    let coupon_code_price: String?
    let discount: String?
    let sales_tax_included: Int?
    let tax_amount: String?
    let notes: String?
    let grand_total: String?
    let status: Int?
    let estimate_type: String?
    let authorized_signature: String?
    let contact: String?
    let agreement: String?
    let rooms: [RoomData]?
    let room_items: [RoomListData]?
    let rooms_total: String?
    let discount_amount: String?
    let coupon_amount: String?
    let agreement_signed: Bool?
    let authorized_signed: Bool?
}

struct RoomData: Codable {
    let id: Int?
    let room_name: String?
    let description: String?
    let amount: String?
    let other: String?
//    let service_id: Int?
//    let name: String?
}

struct RoomListData: Codable {
    let id: Int?
    let service_id: Int?
    let name: String?
    let items:Int?
}

struct EstimatedListModel:Codable{
    var success:Bool?
    var status:Int?
    var message:String?
    var data:[EstimatedListData]?
}

struct EstimatedListData:Codable{
    var service_id:Int?
    var name:String?
    var count:Int?
    var rooms: [RoomData]?
}
