//
//  ProfileVC.swift
//  LTLC
//
//  Created by Dev Dharmaniapps on 26/11/25.
//

import UIKit
import SDWebImage

class ProfileVC: UIViewController {
    
    //MARK: - @IBOutlets -
    @IBOutlet weak var profileView: UIView!
    @IBOutlet weak var profileImgVw: UIImageView!
    @IBOutlet weak var userNameLbl: UILabel!
    @IBOutlet weak var emailLbl: UILabel!
    @IBOutlet weak var changePassword: UIView!
    
    var profileVM:LTLCVM?

    //MARK: - LifeCycle -
    override func viewDidLoad() {
        super.viewDidLoad()
        configureUI()
        // Render whatever we already know (e.g. from a previous visit, or an
        // edit just made on EditProfileVC) instantly, instead of the static
        // xib placeholder, while the network refresh below runs in the background.
        renderProfile(ProfileSessionStore.shared.profile)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        renderProfile(ProfileSessionStore.shared.profile)
        profileVM?.getProfile()
        self.navigationController?.interactivePopGestureRecognizer?.isEnabled = true
        self.navigationController?.interactivePopGestureRecognizer?.delegate = nil
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        self.navigationController?.interactivePopGestureRecognizer?.isEnabled = true
    }
    
    func configureUI(){
        profileVM = LTLCVM(observer: self)
        self.navigationItem.hidesBackButton = true
        self.navigationController?.navigationBar.isHidden = true
        profileView.layer.shadowColor = UIColor.lightGray.cgColor
        profileView.layer.shadowRadius = 5
        profileView.layer.shadowOpacity = 0.3
        profileView.layer.masksToBounds = false
    }
    
    //MARK: - @IBActions -
    @IBAction func btnBackAction(_ sender: Any) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func btnEditProfileAction(_ sender: Any) {
        let vc = EditProfileVC()
        vc.profileData = profileVM?.profileData
        self.navigationController?.pushViewController(vc, animated: true)
    }
    
    @IBAction func addSignatureBtnAction(_ sender: Any) {
        let vc = SignatureVC()
        self.navigationController?.pushViewController(vc, animated: true)
    }
    
    @IBAction func btnTermsAction(_ sender: Any) {
        if let url = URL(string: "https://ltlc.us/terms-and-conditions") {
            UIApplication.shared.open(url)
        }
    }
    
    @IBAction func btnPrivacyPolicyAction(_ sender: Any) {
        if let url = URL(string: "https://ltlc.us/privacy-policy") {
            UIApplication.shared.open(url)
        }
    }
    
    @IBAction func btnAboutAppAction(_ sender: Any) {
        let vc = AboutAppVC()
        self.navigationController?.pushViewController(vc, animated: true)
    }
    
    @IBAction func btnChangePasswordAction(_ sender: Any) {
        let vc = ChangePassowordVC()
        self.navigationController?.pushViewController(vc, animated: true)
    }
    
    @IBAction func btnDeleteAccountAction(_ sender: Any) {
        let vc = DeletePopUpVC()
        vc.action = .deleteAccount
        presentPopup(vc)
    }

    @IBAction func btnLogoutAction(_ sender: Any) {
        let vc = DeletePopUpVC()
        vc.action = .logout
        presentPopup(vc)
    }

    //MARK: - Render -
    private func renderProfile(_ data: AuthData?) {
        guard let data else { return }
        profileImgVw.setProfileImage(from: data.profile_photo_url)
        profileImgVw.layer.cornerRadius = profileImgVw.frame.height/2
        profileImgVw.clipsToBounds = true
        userNameLbl.text = data.username ?? ""
        emailLbl.text = data.email ?? ""
        if data.google_token?.count ?? 0 > 0 || data.apple_token?.count ?? 0 > 0 {
            changePassword.isHidden = true
        } else {
            changePassword.isHidden = false
        }
    }
}

extension ProfileVC : LTLCProtocol{
    func getSignature() {}
    func getContractDetailData() {}
    func getContractData() {}
    func success() {
        renderProfile(profileVM?.profileData)
    }
    func getProfileData() {}
    func appleLoginSuccess() {}
    func googleLoginSuccess() {}
    func failed(error: String) {}
}
