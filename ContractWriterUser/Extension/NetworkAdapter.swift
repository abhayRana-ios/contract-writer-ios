//  NetworkAdapter.swift
//  LTLC
//
//  Created by Dharmani Apps on 05/01/26.
//

import Foundation
import Alamofire
import SVProgressHUD

enum APIResult<T: Codable>: Codable {
    case success(data: APIResponse<T>)
    case failure(error: String)
}

public enum NetworkMethod: String {
    case OPTIONS, GET, HEAD, PUT, POST, DELETE, TRACE, CONNECT
}

struct LTLCResource {
    let method: NetworkMethod
    let parameter: [String: Any]?
}

protocol APIService {
    var path: String { get }
    var resource: LTLCResource { get }
}

extension APIService {

    // MARK: - GET / POST request

    func request<T: Codable>(t: T.Type, showLoader: Bool = true, result: @escaping (APIResult<T>) -> Void) {
        #if DEBUG
        debugPrint("API Request → \(self.path)")
        #endif

        let tokenHeaders: HTTPHeaders = [
            "Authorization": "Bearer \(DataManager.token ?? "")"
        ]

        if showLoader {
            DispatchQueue.main.async { SVProgressHUD.show() }
        }
        print("** tokenHeaders **",tokenHeaders)
        let method   = self.alamofireMethodForMethod(method: self.resource.method)
        let encoding: ParameterEncoding = (method == .get) ? URLEncoding.queryString : JSONEncoding.default

        NetworkSession.shared.request(path, method: method, parameters: self.resource.parameter, encoding: encoding, headers: tokenHeaders)
            .validate()
            .responseDecodable(of: APIResponse<T>.self) { response in
                if showLoader {
                    DispatchQueue.main.async { SVProgressHUD.dismiss() }
                }
                // Blocked IP / Wi-Fi — the banner is raised by NetworkBlockMonitor.
                if NetworkBlockHandler.isBlocked(statusCode: response.response?.statusCode, data: response.data) {
                    result(.failure(error: NetworkBlockHandler.message))
                    return
                }
                switch response.result {
                case .success(let data):
                    #if DEBUG
                    print(data.convertToDict as Any, "Api Response")
                    #endif
                    result(.success(data: data))

                case .failure(let error):
                    if error.responseCode == 401 {
                        print("DataManager.token",DataManager.token ?? "")
                        DataManager.token = nil
                        SceneDelegate.shared?.setInitialVC()
                        self.handle401(data: response.data)
                        result(.failure(error: "Session expired. Please log in again."))
                    } else {
                        result(.failure(
                            error: error.localizedDescription
                                .replacingOccurrences(of: "URLSessionTask failed with error: ", with: "")
                        ))
                    }
                }
            }
    }

    // MARK: - DELETE request

    func delete<T: Codable>(t: T.Type, showLoader: Bool = true, result: @escaping (APIResult<T>) -> Void) {
        #if DEBUG
        debugPrint("API DELETE → \(self.path)")
        #endif

        let tokenHeaders: HTTPHeaders = [
            "Authorization": "Bearer \(DataManager.token ?? "")"
        ]

        if showLoader {
            DispatchQueue.main.async { SVProgressHUD.show() }
        }

        NetworkSession.shared.request(self.path, method: .delete, parameters: resource.parameter, encoding: URLEncoding.queryString, headers: tokenHeaders)
            .validate()
            .responseDecodable(of: APIResponse<T>.self) { response in
                if showLoader {
                    DispatchQueue.main.async { SVProgressHUD.dismiss() }
                }
                // Blocked IP / Wi-Fi — the banner is raised by NetworkBlockMonitor.
                if NetworkBlockHandler.isBlocked(statusCode: response.response?.statusCode, data: response.data) {
                    result(.failure(error: NetworkBlockHandler.message))
                    return
                }
                switch response.result {
                case .success(let data):
                    #if DEBUG
                    print(data.convertToDict as Any, "Api DELETE Response")
                    #endif
                    result(.success(data: data))

                case .failure(let error):
                    if error.responseCode == 401 {
                        DataManager.token = nil
                        SceneDelegate.shared?.setInitialVC()
                        self.handle401(data: response.data)
                        result(.failure(error: "Session expired. Please log in again."))
                    } else {
                        result(.failure(
                            error: error.localizedDescription
                                .replacingOccurrences(of: "URLSessionTask failed with error: ", with: "")
                        ))
                    }
                }
            }
    }

    // MARK: - Multipart / FormData request

    func FormDataRequest<T: Codable>(
        t: T.Type,
        showLoader: Bool = true,
        imageData: Data? = nil,
        imageParam: String = "",
        videoData: Data? = nil,
        videoParam: String = "",
        videoThumnail: Data? = nil,
        videoThumnailParam: String = "",
        result: @escaping (APIResult<T>) -> Void
    ) {
        if showLoader {
            DispatchQueue.main.async { SVProgressHUD.show() }
        }
        #if DEBUG
        debugPrint("API FormData → \(path)")
        #endif

        let tokenHeaders: HTTPHeaders = ["Authorization": "Bearer \(DataManager.token ?? "")"]

        NetworkSession.shared.upload(multipartFormData: { multiPart in
            for (key, value) in self.resource.parameter ?? [:] {
                if let temp = value as? String, let data = temp.data(using: .utf8) {
                    multiPart.append(data, withName: key)
                } else if let temp = value as? Int, let data = "\(temp)".data(using: .utf8) {
                    multiPart.append(data, withName: key)
                } else if let array = value as? [String] {
                    for (i, item) in array.enumerated() {
                        if let data = item.data(using: .utf8) {
                            multiPart.append(data, withName: "\(key)[\(i)]")
                        }
                    }
                }
            }
            if let imageData = imageData {
                multiPart.append(
                    imageData,
                    withName: imageParam,
                    fileName: "\(UUID().uuidString).jpg",
                    mimeType: "image/jpeg"
                )
            }
        }, to: path, usingThreshold: UInt64(), method: .post, headers: tokenHeaders)
        .responseData { response in
            if showLoader {
                DispatchQueue.main.async { SVProgressHUD.dismiss() }
            }
            #if DEBUG
            print("response code", response.response?.statusCode ?? 0)
            #endif

            // Blocked IP / Wi-Fi — the banner is raised by NetworkBlockMonitor.
            if NetworkBlockHandler.isBlocked(statusCode: response.response?.statusCode, data: response.data) {
                result(.failure(error: NetworkBlockHandler.message))
                return
            }

            switch response.result {
            case .success(let data):
                // Catch 401 from multipart responses — show alert then redirect to login
                if response.response?.statusCode == 401 {
                    DataManager.token = nil
                    SceneDelegate.shared?.setInitialVC()
                    self.handle401(data: data)
                    result(.failure(error: "Session expired. Please log in again."))
                    return
                }
                #if DEBUG
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    print(json, "Api Response")
                }
                #endif
                guard let decoded = try? JSONDecoder().decode(APIResponse<T>.self, from: data) else {
                    result(.failure(error: ConstantStringMsg.networkError))
                    return
                }
                result(.success(data: decoded))

            case .failure(let error):
                result(.failure(error: error.localizedDescription))
            }
        }
    }

    private func alamofireMethodForMethod(method: NetworkMethod) -> HTTPMethod {
        return Alamofire.HTTPMethod(rawValue: method.rawValue)
    }

    // MARK: - 401 Alert Helper

    /// Decodes the server's message from a 401 response body (if available),
    /// shows an alert on the top-most view controller, then redirects to login.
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

// MARK: - TLS Session
enum NetworkSession {
    static let shared: Session = {
//        let host = "charlesh199.sg-host.com"
        let host = "ltlc.us"
        let evaluator: ServerTrustEvaluating
        #if DEBUG
        evaluator = DisabledEvaluator()
        #else
        evaluator = DefaultTrustEvaluator()
        #endif
        return Session(serverTrustManager: ServerTrustManager(evaluators: [host: evaluator]),
                       eventMonitors: [AlamofireNotifications(),
                                       NetworkBlockMonitor(),
                                       CrashlyticsNetworkMonitor()])
    }()
}
