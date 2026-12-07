//
//  SignatureVC.swift
//  ContractWriterUser
//
//  Created by Dev Dharmaniapps on 16/12/25.
//

import UIKit

class SignatureVC: UIViewController {

    @IBOutlet weak var signatureImageView: UIImageView!
    @IBOutlet weak var placeholderView: UIView!

    var savedSignatureImage: UIImage?
    var signatureOrg:LTLCVM?

    private var dashLayer: CAShapeLayer?

    override func viewDidLoad() {
        super.viewDidLoad()
        signatureOrg = LTLCVM(observer: self)
        self.signatureImageView.backgroundColor = .clear
        placeholderView.addTarget(target: self, action: #selector(placeholderTapped))
        showPlaceholder(true)
        signatureOrg?.getSignature()
//        signatureImageView.contentMode = .scaleAspectFit
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        dashLayer?.removeFromSuperlayer()
        let shapeLayer = CAShapeLayer()
        shapeLayer.frame = placeholderView.bounds
        shapeLayer.fillColor = UIColor.clear.cgColor
        shapeLayer.strokeColor = UIColor(white: 0.78, alpha: 1).cgColor
        shapeLayer.lineWidth = 2
        shapeLayer.lineJoin = .round
        shapeLayer.lineDashPattern = [6, 5]
        shapeLayer.path = UIBezierPath(roundedRect: placeholderView.bounds.insetBy(dx: 1, dy: 1),
                                       cornerRadius: 10).cgPath
        placeholderView.layer.addSublayer(shapeLayer)
        dashLayer = shapeLayer
    }

    /// Shows the "No signature found" placeholder, or the signature itself.
    private func showPlaceholder(_ show: Bool) {
        placeholderView.isHidden = !show
        signatureImageView.isHidden = show
    }

    @objc private func placeholderTapped() {
        addYourSignatureBtnAction(UIButton())
    }

    //MARK: -ACTIONS-
    @IBAction func backbtnAction(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func addYourSignatureBtnAction(_ sender: UIButton) {
        let vc = SignaturePopUpVC()
        vc.modalTransitionStyle = .crossDissolve
        vc.modalPresentationStyle = .overFullScreen
        vc.onSignatureDone = { [weak self] image in
            guard let self = self else { return }
            self.savedSignatureImage = image
            self.signatureImageView.image = image
            self.showPlaceholder(false)
        }
        self.present(vc, animated: true)
    }
    
    @IBAction func doneBtnAction(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
    
}
extension SignatureVC:LTLCProtocol{
    func success() {
        signatureImageView.isUserInteractionEnabled = true
        guard let urlString = signatureOrg?.profileData?.file_url,
              !urlString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let url = URL(string: urlString) else {
            showPlaceholder(true)
            return
        }
        URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            guard let self = self else { return }
            let image = data.flatMap { UIImage(data: $0) }
            DispatchQueue.main.async {
                self.signatureImageView.image = image
                self.showPlaceholder(image == nil)
            }
        }.resume()
    }
    
    func getProfileData() {}
    func appleLoginSuccess() {}
    func googleLoginSuccess() {}
    func getContractData() {}
    func getSignature() {}
    func getContractDetailData() {}
    func failed(error: String) {
        showPlaceholder(signatureImageView.image == nil)
    }
}

extension SignatureVC: SignatureDataDelegate {
    func getIDData(data: String) {
        
    }
    
    func getSignatureData(signatureData: AuthData?) {
        
    }
}
