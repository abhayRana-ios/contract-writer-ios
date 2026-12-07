//
//  EstimateModel.swift
//  LTLC
//
//  Created by Dharmani Apps on 05/12/25.
//

import Foundation

class DraftEstimateDataModel: NSObject {

    var roomData: [RoomData]?
    var roomListData: [RoomListData]?
    var uniqueCode: String?
    var estimateData: EstimateData?
    var estimateList: [EstimatedListData]?

    @MainActor func getDraftEstimateDataApi(param: [String: Any], completion: @escaping () -> Void) {
        AFWrapperClass.shared.requestGET(Constant.baseUrl + ApiName.getDraftEstimateDataApi, responseType: NewEstimateModel.self) { response in
            ActivityIndicator.shared.hideActivityIndicator()
            self.roomData      = response.data?.rooms
            self.roomListData  = response.data?.room_items
            self.uniqueCode    = response.data?.unique_code
            self.estimateData  = response.data
            completion()
        } failure: { error in
            ActivityIndicator.shared.hideActivityIndicator()
            #if DEBUG
            print("getDraftEstimateDataApi error: \(error.localizedDescription)")
            #endif
        }
    }

    @MainActor func getEstimateListApi(unique_code: String?, service_id: String?, param: [String: Any], completion: @escaping () -> Void) {
        ActivityIndicator.shared.showActivityIndicator()
        let encCode = (unique_code ?? "").addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ""
        let encSvcID = (service_id ?? "").addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ""
        AFWrapperClass.shared.requestGET(
            Constant.baseUrl + "getAllItems/\(encCode)/\(encSvcID)",
            params: param,
            responseType: EstimatedListModel.self
        ) { response in
            ActivityIndicator.shared.hideActivityIndicator()
            self.estimateList = response.data ?? []
            completion()
        } failure: { error in
            ActivityIndicator.shared.hideActivityIndicator()
            #if DEBUG
            print("getEstimateListApi error: \(error.localizedDescription)")
            #endif
        }
    }
}
