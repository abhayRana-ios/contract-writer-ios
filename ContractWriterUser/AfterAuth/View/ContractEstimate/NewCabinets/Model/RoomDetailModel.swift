//
//  RoomDetailModel.swift
//  LTLC
//
//  Created by Dharmani Apps on 05/12/25.
//

import Foundation

struct UserContractOrEstimateRoomDetailModel: Codable{
    let success: Bool?
    let status: Int?
//    let message: String
    let data: UserContractOrEstimateRoomDetail?
}

struct UserContractOrEstimateRoomDetail: Codable{
    let id: Int?
    let room_id: Int?
    let estimate_and_contract_id: Int?
    let code: String?
    let service_id: Int?
    let coupon_code: String?
    let description: String?
    let other: String?
    let room_name: String?
    let service_name: String?
    let grand_total: String?
    let room_service_categories: [RoomServiceDetail]?
    let subtotal: String?
    let code_discount: String?
    let coupon_discount: String?
    let total: String?
}

struct RoomServiceDetail: Codable{
    let id : Int?
    let estimate_and_contract_id: Int?
    let estimate_and_contract_room_id: Int?
    let service_id: Int?
    let service_category_id: Int?
    let service_name: String?
    let category_name: String?
    let formFields: FormData?
    let room_service_category_details: [RoomServiceCategoryDetails]?
}

struct FormData: Codable{
    let mainTitle: String?
    let mainPrice: String?
    let mainQuantity: String?
    let mainTotalPrice: String?
    let mainNotes: String?
    let mainDropdown:String?
    let hasDependent : Bool?
    let isDropdown:Bool?
    let dropdown_value:String?
    let hasMultiple: Bool?
    let hasDependentTitle : String?
    let extraFields: [ExtraField]?
    let multipleFieldsTitle:[ExtraField]?
}

struct RoomServiceCategoryDetails: Codable{
    let id : Int?
    let estimate_and_contract_room_service_category_id : Int?
    let service_category_id : Int?
    let service_category_type_id : Int?
    let has_dependent_title_id : Int?
    let has_dependent_title : String?
    let has_multiple : Bool?
    let quantity : Int?
    let unit_of_measure : String?
    let base_price : String?
    let dropdown_value:String?
    let total_price : String?
    let notes : String?
    let price : String?
    let category_name : String?
    let category_type : String?
    let files : [Files]?
    let picture_catalog : PictureCatalog?
    let extra_field_data : [ExtraField]?
    let multiple_fields : [MultipleFieldData]?
}


struct Files : Codable {
    let id : Int?
    let file_path : String?
    let file_type : String?
    let file_url : String?
}

struct MultipleFieldData: Codable{
    let id:Int?
    let name:String?
    let field_id: Int?
    let field_name: String?
    let field_value_id: Int?
    let field_value: String?
    let unit_of_measure: String?
}

struct ExtraField: Codable{
    let fieldName: String?
    let id:Int?
    let name:String?
}

struct PictureCatalog: Codable {
    let id: Int?
    let file_path: String?
    let url: String?
}


