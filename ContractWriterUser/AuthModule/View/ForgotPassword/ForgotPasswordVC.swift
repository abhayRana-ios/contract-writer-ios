//
//  ForgotPasswordVC.swift
//  LTLC
//
//  Created by Dr.mac on 16/10/25.
//

import UIKit

class ForgotPasswordVC: UIViewController {
    
    //MARK: - @IBOutlets -
    @IBOutlet weak var emailCustomField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var submitBtn: UIButton!
    @IBOutlet weak var PleaseEnterLabel: UILabel!
    @IBOutlet weak var forgotPasswordLabel: UILabel!
    @IBOutlet weak var btnSubmit: UIButton!
    
    var authVM:AuthVM?
    //MARK: - LifeCycle -
    override func viewDidLoad() {
        super.viewDidLoad()
        authVM = AuthVM(observer: self)
        self.btnSubmit.layer.masksToBounds = false
        self.fontsize()
        self.navigationController?.navigationBar.isHidden = true
    }
    
    func fontsize(){
        FontManager.shared.setLabelFont([forgotPasswordLabel], font: .Poppins_SemiBold, size: 30)
        FontManager.shared.setLabelFont([PleaseEnterLabel], font: .Poppins_Regular, size: 16)
        FontManager.shared.setButtonFont([submitBtn], font: .Poppins_Medium, size: 21)
    }
    //MARK: - @IBActions -
    @IBAction func actionBack(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func actionSubmit(_ sender: UIButton) {
        let param = AuthParam(role: RoleType.User,email: emailCustomField.text)
        authVM?.forgot(param: param)
    }
}
extension ForgotPasswordVC:AuthProtocol{
    func success() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3){
            self.navigationController?.popViewController(animated: true)
        }
    }
    
    func getProfileData() {
        
    }
    
    func appleLoginSuccess() {
    }
    
    
    func googleLoginSuccess() {
        
    }
    
    func failed(error: String) {
        
    }
    
    
}
