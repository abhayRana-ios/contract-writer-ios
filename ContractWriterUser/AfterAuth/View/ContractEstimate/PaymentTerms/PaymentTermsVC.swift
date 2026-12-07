//
//  PaymentTermsVC.swift
//  LTLC
//
//  Created by Dharmani Apps on 03/12/25.
//

import UIKit
import SVProgressHUD

protocol PaymentTermsDelegate: AnyObject {
    func didSubmitPaymentTerms(param: LTLCParam, signatureData: Data)
}

enum TermsType {
    case payment
    case saleTerms
    case preliminaryNotice
    case fairness
    case nextStep
    case mislleaneous
}

class PaymentTermsVC: UIViewController {

    @IBOutlet weak var signatureView: YPDrawSignatureView!
    @IBOutlet weak var descriptionLbl: UILabel!
    @IBOutlet weak var mainLbl: UILabel!
    
    var contractDetail: getAllUserContractDetailData?
    var type: TermsType?
    var viewModel: LTLCVM?
    var param = LTLCParam()
    var imageData: Data?
    weak var delegate: PaymentTermsDelegate?
    var signatureBool:String?
    var signatureUpdate:(()->())?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.setupUI()
        self.setViewModel()
    }
    
    func setupUI() {
        guard let data = contractDetail else { return }
        switch type {
        case .payment:
            mainLbl.text = "Payment Terms"
            if let data = data.agreement?.payment_terms?.data(using: .utf8),
               let attributedString = try? NSAttributedString(
                   data: data,
                   options: [
                        .documentType: NSAttributedString.DocumentType.html,
                        .characterEncoding: String.Encoding.utf8.rawValue],documentAttributes: nil) {
                descriptionLbl.attributedText = attributedString
            } else {
                descriptionLbl.text = data.agreement?.payment_terms
            }
        case .saleTerms:
            mainLbl.text = "Terms and Conditions of Sale"
            if let data = data.agreement?.sale_terms?.data(using: .utf8),
               let attributedString = try? NSAttributedString(
                   data: data,
                   options: [
                        .documentType: NSAttributedString.DocumentType.html,
                        .characterEncoding: String.Encoding.utf8.rawValue],documentAttributes: nil) {
                descriptionLbl.attributedText = attributedString
            } else {
                descriptionLbl.text = data.agreement?.sale_terms
            }
        case .preliminaryNotice:
            mainLbl.text = "20-Day Preliminary Notice"
            if let data = data.agreement?.preliminary_notice?.data(using: .utf8),
               let attributedString = try? NSAttributedString(
                   data: data,
                   options: [
                        .documentType: NSAttributedString.DocumentType.html,
                        .characterEncoding: String.Encoding.utf8.rawValue],documentAttributes: nil) {
                descriptionLbl.attributedText = attributedString
            } else {
                descriptionLbl.text = data.agreement?.preliminary_notice
            }
        case .fairness:
            mainLbl.text = "Fairness Agreement"
            if let data = data.agreement?.fairness_agreement?.data(using: .utf8),
               let attributedString = try? NSAttributedString(
                   data: data,
                   options: [
                        .documentType: NSAttributedString.DocumentType.html,
                        .characterEncoding: String.Encoding.utf8.rawValue],documentAttributes: nil) {
                descriptionLbl.attributedText = attributedString
            } else {
                descriptionLbl.text = data.agreement?.fairness_agreement
            }
        case .nextStep:
            mainLbl.text = "Next Steps"
            if let data = data.agreement?.next_step?.data(using: .utf8),
               let attributedString = try? NSAttributedString(
                   data: data,
                   options: [
                        .documentType: NSAttributedString.DocumentType.html,
                        .characterEncoding: String.Encoding.utf8.rawValue],documentAttributes: nil) {
                descriptionLbl.attributedText = attributedString
            } else {
                descriptionLbl.text = data.agreement?.next_step
            }
        case .mislleaneous:
            mainLbl.text = "Miscellaneous"
            if let data = data.agreement?.miscellaneous_language?.data(using: .utf8),
               let attributedString = try? NSAttributedString(
                   data: data,
                   options: [
                        .documentType: NSAttributedString.DocumentType.html,
                        .characterEncoding: String.Encoding.utf8.rawValue],documentAttributes: nil) {
                descriptionLbl.attributedText = attributedString
            } else {
                descriptionLbl.text = data.agreement?.miscellaneous_language
            }
        case .none:
            break
        }
    }
    
    func setViewModel(){
        self.viewModel = LTLCVM(observer: self)
        self.viewModel?.getSignatureAPI()
    }
    
    @IBAction func btnDoneAction(_ sender: Any) {
        if signatureBool == "Signed"{
            dismiss(animated: true)
            return
        }
        param.signature_id = viewModel?.signatureData?.id
        param.contract_agreement_id = contractDetail?.contract_agreement_id
        param.estimate_and_contract_id = contractDetail?.id
        if let signatureImage = signatureView.getCroppedSignature() {
            imageData = signatureImage.pngData()
        }
        else if let existingImageView = signatureView.subviews.first(where: { $0.tag == 999 }) as? UIImageView,
                let existingImage = existingImageView.image {
            imageData = existingImage.pngData()
        }
        guard let finalImageData = imageData else {
            NotificationAlert.NotificationAlert(titles: "Signature is required")
            return
        }
        delegate?.didSubmitPaymentTerms(param: param, signatureData: finalImageData)
        self.viewModel?.addSignatureOnContractAgreementApi(param: param, signatureData: finalImageData)
    }
    
    func loadSignatureImage(from url: URL) {
        SVProgressHUD.show()
        URLSession.shared.dataTask(with: url) { [weak self] data, _, error in
            DispatchQueue.main.async {
                SVProgressHUD.dismiss()
                guard let self, error == nil, let data, let image = UIImage(data: data) else { return }
                self.signatureView.clear()
                self.signatureView.loadExistingSignature(image)
            }
        }.resume()
    }

}

extension PaymentTermsVC: LTLCProtocol {
    func getSignature() {
        self.dismiss(animated: true) { [self] in
            signatureUpdate?()
        }
    }
    
    func getContractDetailData() {}
    func success() {
        guard let urlString = viewModel?.signatureData?.file_url,
              let url = URL(string: urlString) else { return }
        
        loadSignatureImage(from: url)
        self.signatureView.isEditable = false
    }
    func getProfileData() {}
    func appleLoginSuccess() {}
    func googleLoginSuccess() {}
    func getContractData() {}
    func failed(error: String) { }
}
