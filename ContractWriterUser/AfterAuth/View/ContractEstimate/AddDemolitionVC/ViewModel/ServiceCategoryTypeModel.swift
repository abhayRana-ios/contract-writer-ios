//
//  SelectTypeModel.swift
//  LTLC
//
//  Created by Dharmani Apps on 06/12/25.
//

import Foundation
 
class ServiceCategoryTypeModel: NSObject {
    
    var serviceCategoryData: [ServiceCategory]?
    
    @MainActor func getServiceListApi(id: Int?, param: [String:Any], completion:@escaping() -> Void) {
        ActivityIndicator.shared.showActivityIndicator()
        AFWrapperClass.shared.requestGET(Constant.baseUrl+ApiName.serviceCategoryTypeListApi + "/\(id ?? 0)",responseType: ServiceCategoryModel.self) { response in
            ActivityIndicator.shared.hideActivityIndicator()
            self.serviceCategoryData = response.data
            completion()
        } failure: { (error) in
            ActivityIndicator.shared.hideActivityIndicator()
            #if DEBUG
            print("ServiceCategoryTypeModel error: \(error.localizedDescription)")
            #endif
        }
    }
}
