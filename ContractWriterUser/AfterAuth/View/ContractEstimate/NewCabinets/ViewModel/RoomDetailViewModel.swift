//
//  RoomDetailViewModel.swift
//  LTLC
//
//  Created by Dharmani Apps on 06/12/25.
//

import Foundation
import UIKit
import Alamofire
 
 
class RoomDetailViewModel: NSObject {
    
    var userContractOrEstimateRoomDetailData: UserContractOrEstimateRoomDetail?
    
//    @MainActor func getServiceListApi(id: Int?,controller: UIViewController, param: [String:Any],completion:@escaping() -> Void) {
//        ActivityIndicator.shared.showActivityIndicator()
//        AFWrapperClass.shared.requestGET(Constant.baseUrl+ApiName.getRoomDetailApi + "/\(id ?? 0)", responseType: RoomDetailModel.self) { response in
//            ActivityIndicator.shared.hideActivityIndicator()
//            self.roomDetailData = response.data
//            print(response)
//            completion()
//        } failure: { (error) in
//            ActivityIndicator.shared.hideActivityIndicator()
//            print("Failed to decode JSON: \(error)")
//        }
//    }
    
    @MainActor func getUserContractOrEstimateRoomDetail(id: Int?,controller: UIViewController, param:[String:Any],completion:@escaping() -> Void) {
        ActivityIndicator.shared.showActivityIndicator()
        AFWrapperClass.shared.requestGET(Constant.baseUrl+ApiName.getUserContractOrEstimateRoomDetailApi + "/\(id ?? 0)", responseType: UserContractOrEstimateRoomDetailModel.self) { response in
            ActivityIndicator.shared.hideActivityIndicator()
            self.userContractOrEstimateRoomDetailData = response.data
            completion()
        } failure: { (error) in
            ActivityIndicator.shared.hideActivityIndicator()
            #if DEBUG
            print("RoomDetailViewModel error: \(error.localizedDescription)")
            #endif
        }
    }
}
