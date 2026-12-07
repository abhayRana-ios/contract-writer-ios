//
//  ChangePassowordVC.swift
//  LTLC
//
//  Created by Dev Dharmaniapps on 28/11/25.
//

import UIKit

class ChangePassowordVC: UIViewController {
    
    //MARK: - @IBOutlets -
    
    @IBOutlet weak var oldPasswordField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var passwordField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var confirmPasswordField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var btnSave: UIButton!
    
    var profileVM:LTLCVM?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.btnSave.layer.masksToBounds = false
        profileVM = LTLCVM(observer: self)
        oldPasswordField.delegate = self
        passwordField.delegate = self
        confirmPasswordField.delegate = self
    }
    
    //MARK: - @IBActions -
    @IBAction func btnBackAction(_ sender: Any) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func btnSaveAction(_ sender: Any) {
        let param =  LTLCParam(old_password: oldPasswordField.text ?? "",  password: passwordField.text ?? "", password_confirmation: confirmPasswordField.text ?? "")
        profileVM?.changePassword(param: param)
    }
}

extension ChangePassowordVC: UITextFieldDelegate {
    func textField(_ textField: UITextField,shouldChangeCharactersIn range: NSRange,replacementString string: String) -> Bool {
        // Space restrict
        if string.contains(" ") {
            return false
        }
        return true
    }
}

extension ChangePassowordVC:LTLCProtocol{
    func getSignature() {
        
    }
    
    func getContractDetailData() {
        
    }
    
    func getContractData() {
        
    }
    
    func success() {
        self.navigationController?.popViewController(animated: true)
    }
    func getProfileData() {}
    func appleLoginSuccess() {}
    func googleLoginSuccess() {}
    func failed(error: String) {}
}
