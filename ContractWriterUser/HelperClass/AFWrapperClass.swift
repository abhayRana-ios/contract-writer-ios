//
//  AFWrapperClass.swift
//  Twin Travel
//
//  Created by Dharmani Apps on 16/04/25.
//

import Foundation
import UIKit
import Alamofire
import SVProgressHUD

class AFWrapperClass {
    
    static let shared = AFWrapperClass()

    func isConnectedToInternet() -> Bool {
        return NetworkReachabilityManager()?.isReachable ?? false
    }

    func requestPOSTURL(_ strURL : String, params : [String : Any]?, headers : HTTPHeaders?, success:@escaping ([String: Any]) -> Void, failure:@escaping (NSError) -> Void){
        if isConnectedToInternet(){
            #if DEBUG
            print("Param ====>", params ?? [String : Any]())
            print("URL ====>", strURL)
            #endif
            guard let urlwithPercentEscapes = strURL.addingPercentEncoding( withAllowedCharacters: CharacterSet.urlQueryAllowed) else { return }
            NetworkSession.shared.request(urlwithPercentEscapes, method: .post, parameters: params, encoding: JSONEncoding.default, headers: headers)
                .responseData { response in
                    // Blocked IP / Wi-Fi — the banner is raised by NetworkBlockMonitor.
                    if NetworkBlockHandler.isBlocked(statusCode: response.response?.statusCode, data: response.data) {
                        DispatchQueue.main.async { SVProgressHUD.dismiss() }
                        failure(NetworkBlockHandler.error())
                        return
                    }
                    if response.response?.statusCode == 401 {
                        DispatchQueue.main.async {
                            SVProgressHUD.dismiss()
                            self.handle401(data: response.data)
                            DataManager.clearUserSession()
                            SceneDelegate.shared?.setInitialVC()
                        }
                        return
                    }
                    switch response.result {
                    case .success(let data):
                        guard let JSON = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                            return
                        }
                        success(JSON)
                    case .failure(let error):
                        failure(error as NSError)
                    }
                }
        } else {
            SVProgressHUD.dismiss()
//            NotificationAlert.notificationAlert(titles: kMessages.noInternet)
        }

    }
    
    
    
    func requestPOST<T: Decodable>(
        _ strURL: String,
        method: HTTPMethod = .post,
        params: Parameters? = nil,
        headers: HTTPHeaders? = nil,
        responseType: T.Type,
        image: URL? = nil,
        images: [String: URL]? = nil,
        imageKey: String? = nil,
        isMultipart: Bool = false,
        success: @escaping (T) -> Void,
        failure: @escaping (NSError) -> Void,
        completion: (() -> Void)? = nil
    ) {
        if isConnectedToInternet() {
            
            guard let urlwithPercentEscapes = strURL.addingPercentEncoding(
                withAllowedCharacters: .urlQueryAllowed
            ) else {
                let error = NSError(
                    domain: "AFWrapperError",
                    code: -1,
                    userInfo: [NSLocalizedDescriptionKey: "Invalid URL"]
                )
                failure(error)
                completion?()      // 🔥 call completion
                return
            }

            let token = DataManager.token ?? ""
            let headerss: HTTPHeaders = [
                "Content-Type": "application/json",
                "Authorization": "Bearer \(token)"
            ]

            if isMultipart, let params = params {
                
                NetworkSession.shared.upload(
                    multipartFormData: { multipartFormData in
                        // your multipart params append logic
                    },
                    to: urlwithPercentEscapes,
                    method: method,
                    headers: headerss
                )
                .responseData { response in
                    self.handleResponse(
                        response,
                        responseType: responseType,
                        success: success,
                        failure: failure
                    )
                    completion?()
                }

            } else {

                NetworkSession.shared.request(
                    urlwithPercentEscapes,
                    method: method,
                    parameters: params,
                    encoding: JSONEncoding.default,
                    headers: headerss
                )
                .responseData { response in
                    self.handleResponse(
                        response,
                        responseType: responseType,
                        success: success,
                        failure: failure
                    )
                    completion?()    // 🔥 call completion here
                }
            }

        } else {
            self.showNoInternetAlert()
            
            let error = NSError(
                domain: "AFWrapperError",
                code: -2,
                userInfo: [NSLocalizedDescriptionKey: "No Internet Connection"]
            )
            failure(error)
            completion?()    // 🔥 call even when no internet
        }
    }

    
    func uploadImage(
        url: String,
        imageURL: URL,
        imageKey: String,
        additionalParams: Parameters? = nil,
        headers: HTTPHeaders? = nil,
        success: @escaping (Data) -> Void,
        failure: @escaping (NSError) -> Void
    ) {
        guard let urlWithEscaping = url.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            let error = NSError(domain: "AFWrapperError", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])
            failure(error)
            return
        }

        let token = DataManager.token ?? ""
        let finalHeaders: HTTPHeaders = headers ?? [
            "Authorization": "Bearer \(token)"
        ]

        NetworkSession.shared.upload(multipartFormData: { multipartFormData in
            if let image = UIImage(contentsOfFile: imageURL.path),
               let compressedData = image.jpegData(compressionQuality: 0.5) {
                multipartFormData.append(
                    compressedData,
                    withName: imageKey,
                    fileName: "image.jpg",
                    mimeType: "image/jpeg"
                )
            }

            // Optional additional params
            additionalParams?.forEach { key, value in
                if let stringValue = value as? String {
                    multipartFormData.append(Data(stringValue.utf8), withName: key)
                } else if let intValue = value as? Int {
                    multipartFormData.append(Data("\(intValue)".utf8), withName: key)
                } else if let doubleValue = value as? Double {
                    multipartFormData.append(Data("\(doubleValue)".utf8), withName: key)
                } else if let boolValue = value as? Bool {
                    multipartFormData.append(Data("\(boolValue)".utf8), withName: key)
                }
            }
        }, to: urlWithEscaping, method: .post, headers: finalHeaders)
        .responseData { response in
            // Blocked IP / Wi-Fi — the banner is raised by NetworkBlockMonitor.
            if NetworkBlockHandler.isBlocked(statusCode: response.response?.statusCode, data: response.data) {
                failure(NetworkBlockHandler.error())
                return
            }
            switch response.result {
            case .success(let data):
                success(data)
            case .failure(let error):
                failure(error as NSError)
            }
        }
    }

    
    func requestDELETE<T: Decodable>(
        _ strURL: String,
        params: Parameters? = nil,
        headers: HTTPHeaders? = nil,
        responseType: T.Type,
        success: @escaping (T) -> Void,
        failure: @escaping (NSError) -> Void
    ) {
        if isConnectedToInternet() {
            guard let urlwithPercentEscapes = strURL.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
                let error = NSError(domain: "AFWrapperError", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])
                failure(error)
                return
            }
            let token = DataManager.token ?? ""
            let  headerss: HTTPHeaders =  ["Content-Type":"application/json",
                              "Authorization":"Bearer \(token)"]
            
            #if DEBUG
            print("URL ====>", strURL)
            print("Parameters ====>", params ?? [:])
            #endif

            NetworkSession.shared.request(urlwithPercentEscapes, method: .delete, parameters: params, encoding: URLEncoding.default, headers: headerss)
                .responseData { response in
                    self.handleResponse(response, responseType: responseType, success: success, failure: failure)
                }
        } else {
            self.showNoInternetAlert()
            let error = NSError(domain: "AFWrapperError", code: -2, userInfo: [NSLocalizedDescriptionKey: "No Internet Connection"])
            failure(error)
        }
    }

    func requestGET<T: Decodable>( _ strURL: String,params: Parameters? = nil,
        headers: HTTPHeaders? = nil,
        responseType: T.Type,
        success: @escaping (T) -> Void,
        failure: @escaping (NSError) -> Void,
        completion: (() -> Void)? = nil   // 👈 Added completion block
    ) {
        if isConnectedToInternet() {
            
            guard let urlwithPercentEscapes = strURL.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
                let error = NSError(domain: "AFWrapperError", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])
                failure(error)
                return
            }
            
            let token = DataManager.token ?? ""
            let headerss: HTTPHeaders = [
                "Content-Type": "application/json",
                "Authorization": "Bearer \(token)"
            ]

            #if DEBUG
            print("URL ====>", strURL)
            print("Parameters ====>", params ?? [:])
            #endif
            print("** token **",token)
            NetworkSession.shared.request(urlwithPercentEscapes,
                       method: .get,
                       parameters: params,
                       encoding: URLEncoding.default,
                       headers: headerss)
            .responseData { response in
                
                self.handleResponse(
                    response,
                    responseType: responseType,
                    success: { decodedObj in
                        success(decodedObj)
                        completion?()     // 👈 Call completion ONLY on success
                    },
                    failure: failure
                )
            }
            
        } else {
            self.showNoInternetAlert()
            let error = NSError(
                domain: "AFWrapperError",
                code: -2,
                userInfo: [NSLocalizedDescriptionKey: "No Internet Connection"]
            )
            failure(error)
        }
    }

    private func handleResponse<T: Decodable>(
        _ response: AFDataResponse<Data>,
        responseType: T.Type,
        success: @escaping (T) -> Void,
        failure: @escaping (NSError) -> Void
    ) {
        switch response.result {
        case .success(let data):
            #if DEBUG
            if let jsonString = String(data: data, encoding: .utf8) {
                print("Server Response Start 📩: ****\n\(jsonString)\nServer Response End ❌ ****")
            }
            #endif
            
            // Blocked IP / Wi-Fi — the banner is raised by NetworkBlockMonitor.
            if NetworkBlockHandler.isBlocked(statusCode: response.response?.statusCode, data: data) {
                failure(NetworkBlockHandler.error())
                return
            }

            guard let statusCode = response.response?.statusCode else {
                let error = NSError(
                    domain: "AFWrapperError",
                    code: -1,
                    userInfo: [NSLocalizedDescriptionKey: "Missing HTTP status code"]
                )
                failure(error)
                return
            }

            switch statusCode {
            case 200:
                do {
                    let decodedObject = try JSONDecoder().decode(responseType, from: data)
                    success(decodedObject)
                } catch {
                    let decodingError = NSError(
                        domain: "AFWrapperError",
                        code: -4,
                        userInfo: [NSLocalizedDescriptionKey: "Failed to decode response: \(error.localizedDescription)"]
                    )
                    failure(decodingError)
                }

            case 401:
                DispatchQueue.main.async {
                    DataManager.clearUserSession()
                    SceneDelegate.shared?.setInitialVC()
                }
                let message = (try? JSONDecoder().decode(ServerResponse.self, from: data))?.message ?? "Session expired. Please log in again."
                let error = NSError(domain: "AFWrapperError", code: 401, userInfo: [NSLocalizedDescriptionKey: message])
                failure(error)

            default:
                let message = (try? JSONDecoder().decode(ServerResponse.self, from: data))?.message ?? "Something went wrong"
                let error = NSError(domain: "AFWrapperError", code: statusCode, userInfo: [NSLocalizedDescriptionKey: message])
                
                #if DEBUG
                print("⚠️ Error [\(statusCode)]: \(message)")
                #endif
                
                failure(error)
            }

        case .failure(let error):
            #if DEBUG
            print("❌ Request failed: \(error.localizedDescription)")
            #endif
            failure(error as NSError)
        }
    }

    
    private func showNoInternetAlert() {
        DispatchQueue.main.async {
            let keyWindow = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
                .first { $0.isKeyWindow }
            if let _ = keyWindow?.rootViewController {
                // Present a no-internet screen here if needed
            }
        }
    }
    
    private func handle401(data: Data?) {
        let message = data.flatMap {
            try? JSONDecoder().decode(ServerResponse.self, from: $0)
        }?.message ?? "Session expired. Please log in again."

        DispatchQueue.main.async {
            guard let topVC = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .flatMap({ $0.windows })
                .first(where: { $0.isKeyWindow })?
                .rootViewController
                .flatMap({ Self.topViewController(from: $0) }) else {
                DataManager.clearUserSession()
                SceneDelegate.shared?.setInitialVC()
                return
            }
            NotificationAlert.NotificationAlert(titles: message)
        }
    }

    private static func topViewController(from root: UIViewController) -> UIViewController {
        if let presented = root.presentedViewController {
            return topViewController(from: presented)
        } else if let nav = root as? UINavigationController, let top = nav.topViewController {
            return topViewController(from: top)
        } else if let tab = root as? UITabBarController, let selected = tab.selectedViewController {
            return topViewController(from: selected)
        }
        return root
    }
}

class DataDecoder: NSObject {
    class func decodeData<T>(_ data: Data?, type: T.Type) -> T? where T : Decodable {
        guard let data = data else {
            return nil
        }
        let decoder = JSONDecoder()
        do {
            let decodedData = try decoder.decode(type.self, from: data)
            return decodedData
        } catch {
            #if DEBUG
            print("Decode error: \(error)")
            #endif
            return nil
        }
    }
}

struct ServerResponse: Codable {
    var message: String?
    var code: Int?
    var status: Int?
}


struct LoginRequest: Encodable {
    let email: String
    let device_token: String
    let password: String
    let time_zone: String
    let device_type: Int
}
