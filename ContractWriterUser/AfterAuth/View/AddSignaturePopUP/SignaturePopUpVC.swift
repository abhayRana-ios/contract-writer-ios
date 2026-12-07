//
//  SignaturePopUpVC.swift
//  LTLC
//
//  Created by Dharmani Apps on 03/12/25.
//

import UIKit
protocol SignatureDataDelegate: AnyObject {
    func getIDData(data: String)
    func getSignatureData(signatureData: AuthData?)
}

class SignaturePopUpVC: UIViewController {
    
    //MARK: - @IBOutlets -
    @IBOutlet weak var signatureView: YPDrawSignatureView!
    
    var onSignatureDone: ((UIImage) -> Void)?
    var existingSignatureImage: UIImage?
    weak var delegate: SignatureDataDelegate?
    var signatureOrg:LTLCVM?
    var orderID:String?
    private var hasLoadedExistingSignature = false

    override func viewDidLoad() {
        super.viewDidLoad()
        signatureOrg = LTLCVM(observer: self)
        self.signatureView.backgroundColor = .clear
        signatureOrg?.getSignature()

    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if !hasLoadedExistingSignature, let existing = existingSignatureImage {
            hasLoadedExistingSignature = true
            signatureView.loadExistingSignature(existing)
        }
    }
    
    //MARK: - @IBAction - 
    @IBAction func btnDoneAction(_ sender: Any) {
        if let signatureImage = signatureView.getSignature() {
            onSignatureDone?(signatureImage)
            let param = LTLCParam()
            let imageData = signatureImage.jpegData(compressionQuality: 0.5)
            signatureOrg?.addSignature(param: param,imageData: imageData,imageParam: "signature")
        }
    }
    
    @IBAction func btnClearSignatureAction(_ sender: Any) {
        signatureView.clear()
    }

    @IBAction func btnCrossAction(_ sender: Any) {
        self.dismiss(animated: true)
    }
}

extension SignaturePopUpVC:LTLCProtocol{
    func success() {
//        let param = LTLCParam(order_id: "\(orderID ?? "")",signature_id: Int(signatureOrg?.signatureID ?? ""))
//        signatureOrg?.addSignaturebyOrder(param: param)
        signatureView.isUserInteractionEnabled = true
        if let urlString = signatureOrg?.profileData?.file_url, let url = URL(string: urlString) {
            URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
                if let data = data, let image = UIImage(data: data) {
                    DispatchQueue.main.async {
                        self?.signatureView.loadExistingSignature(image)
                    }
                }
            }.resume()
        }
    }
    func getProfileData() {}
    func appleLoginSuccess() {}
    func googleLoginSuccess() {}
    func getContractData() {
        delegate?.getIDData(data: "\(signatureOrg?.newprofileData?.id ?? 0)")
        dismiss(animated: true) { [weak self] in
            self?.delegate?.getSignatureData(signatureData: self?.signatureOrg?.newprofileData)
        }
    }
    func getSignature() {
        dismiss(animated: true) { [weak self] in
            self?.delegate?.getIDData(data: "")
        }
    }
    func getContractDetailData() {}
    func failed(error: String) {}
}
