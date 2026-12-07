//
//  LoginVC.swift
//  LTLC
//
//  Created by Dr.mac on 16/10/25.
//

import UIKit
import AuthenticationServices
import GoogleSignIn

class LoginVC: UIViewController {
    
    //MARK: - @IBOutlets -
    
    @IBOutlet weak var mainImage: UIImageView!
    @IBOutlet weak var enterYouremailLabel: UILabel!
    @IBOutlet weak var TitleLabel: UILabel!
    @IBOutlet weak var logoImgvw: UIImageView!
    @IBOutlet weak var emailTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var passwordTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var forgotPasswordbtn: UIButton!
    @IBOutlet weak var SignUpBtn: UIButton!
    @IBOutlet weak var dontHaveanAccountLabel: UILabel!
    @IBOutlet weak var orLabel: UILabel!
    @IBOutlet weak var SignInBtn: UIButton!
    @IBOutlet weak var rememberMeLabel: UILabel!
    @IBOutlet weak var checkboxBtn: UIButton!
    
    var authVM:AuthVM?
    var rememberMeSelected = false
    
    //MARK: - LifeCycle -
    override func viewDidLoad() {
        super.viewDidLoad()
        authVM = AuthVM(observer: self)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.fontsize()
        self.setTextFieldDelegate()
    }
    
    func fontsize(){
        rememberMeSelected = DataManager.isRememberMe
        emailTF.text = self.getEmail()
        passwordTF.text = self.getPassword()
        emailTF.disallowSpaces = true
        checkboxBtn.isSelected = rememberMeSelected
        checkboxBtn.setImage(UIImage(named: rememberMeSelected ? "checked" : "uncheckIcon"), for: .normal)
        SignInBtn.layer.masksToBounds = false
        self.navigationController?.navigationBar.isHidden = true
        FontManager.shared.setLabelFont([TitleLabel], font: .Poppins_Bold, size: 32)
        FontManager.shared.setLabelFont([enterYouremailLabel], font: .Poppins_Regular, size: 14)
        FontManager.shared.setLabelFont([rememberMeLabel], font: .Poppins_Regular, size: 15)
        FontManager.shared.setButtonFont([forgotPasswordbtn], font: .Poppins_Regular, size: 14)
        FontManager.shared.setButtonFont([SignInBtn], font: .Poppins_Medium, size: 21)
        FontManager.shared.setLabelFont([orLabel], font: .Poppins_Regular, size: 14)
        FontManager.shared.setLabelFont([dontHaveanAccountLabel], font: .Poppins_Regular, size: 14)
        FontManager.shared.setButtonFont([SignUpBtn], font: .Poppins_Medium, size: 14)
    }

    
    func setTextFieldDelegate(){
        passwordTF.isPasswordField = true
    }
    //MARK: - @IBActions -
    @IBAction func actionCheckbox(_ sender: UIButton) {
        sender.isSelected.toggle()
        self.rememberMeSelected = sender.isSelected
        checkboxBtn.setImage(UIImage(named: rememberMeSelected == true ? "checked" : "uncheckIcon"), for: .normal)
    }
    
    @IBAction func actionForgotPassword(_ sender: UIButton) {
        let vc = ForgotPasswordVC()
        self.navigationController?.pushViewController(vc, animated: true)
    }
    
    @IBAction func actionSignIn(_ sender: UIButton) {
        let param = AuthParam(role: RoleType.User,email: emailTF.text ?? "",password: passwordTF.text ?? "",device_token:DataManager.deviceToken ?? "",device_type: "ios")
        print(param)
        authVM?.loginAPi(param: param, isRememberMe: rememberMeSelected)
    }
    
    @IBAction func actionGoogleSignin(_ sender: UIButton) {
        googleLogin()
    }
    
    @IBAction func actionAppleSignIn(_ sender: UIButton) {
        appleLogin()
    }
    
    @IBAction func actionSignUp(_ sender: UIButton) {
        let vc = SignUpVC()
        self.navigationController?.pushViewController(vc, animated: true)
    }
    
    //    MARK: APPLE LOGIN
    func appleLogin(){
        let appleIDProvider = ASAuthorizationAppleIDProvider()
        let request = appleIDProvider.createRequest()
        request.requestedScopes = [.fullName, .email]
        let authorizationController = ASAuthorizationController(authorizationRequests: [request])
        authorizationController.delegate = self
        authorizationController.presentationContextProvider = self
        authorizationController.performRequests()
    }
    
    func getEmail() -> String {
        guard rememberMeSelected, let email = Keychain.load(forKey: KeychainKey.userEmail) else { return "" }
        return email
    }

    func getPassword() -> String {
        guard rememberMeSelected, let password = Keychain.load(forKey: KeychainKey.userPassword) else { return "" }
        return password
    }
    
    //MARK: - Google Login -
    func googleLogin() {
        guard let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
              let plist = NSDictionary(contentsOfFile: path),
              let clientID = plist["CLIENT_ID"] as? String else {
            return
        }
        let config = GIDConfiguration(clientID: clientID)
        GIDSignIn.sharedInstance.configuration = config
        GIDSignIn.sharedInstance.signIn(withPresenting: self) { signInResult, error in
            if let error = error {
                #if DEBUG
                print("Google SignIn Error:", error.localizedDescription)
                #endif
                return
            }

            guard let user = signInResult?.user else { return }

            let idToken = user.userID ?? ""
            let email = user.profile?.email ?? ""
            let fullName = user.profile?.name ?? ""
            let accessToken = user.accessToken.tokenString

            let param = AuthParam(
                role: RoleType.User,
                first_name: "\(user.profile?.givenName ?? "")",
                last_name: "\(user.profile?.familyName ?? "")",
                username: "\(fullName)",
                email: email,
                access_token: accessToken,
                google_token: idToken,
                device_token: DataManager.deviceToken ?? "",
                device_type: "ios"
            )
            print("** param **",param)
            self.authVM?.googleLogin(param: param)
        }
    }
    
}

extension LoginVC: ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        return view.window ?? UIWindow()
    }
    
    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        #if DEBUG
        print("Apple Sign-In error:", error.localizedDescription)
        #endif
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        if let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential {
            let appleId = appleIDCredential.user
            let accessToken = appleIDCredential.identityToken.flatMap { String(data: $0, encoding: .utf8) }
            let appleUserEmail = appleIDCredential.email ?? ""
            let param = AuthParam(role: RoleType.User,
                                  email: appleUserEmail,
                                  access_token: accessToken,
                                  apple_token: appleId,
                                  device_token: DataManager.deviceToken ?? "",
                                  device_type: "ios")
            print("param",param)
            authVM?.appleLogin(param: param)
        }
    }
}

extension LoginVC: AuthProtocol{
    func success() {
        self.SignInBtn.isUserInteractionEnabled = true
        DataManager.isRememberMe = self.rememberMeSelected
        if self.rememberMeSelected {
            storeCredential(email: self.emailTF.text ?? "", password: self.passwordTF.text ?? "")
        } else {
            removeCredential()
        }
        showHome()
    }

    /// Replaces the whole navigation stack with HomeVC so Login is no longer
    /// underneath it — otherwise swipe-back on Home would return to Login.
    func showHome() {
        self.navigationController?.setViewControllers([HomeVC()], animated: true)
    }

    func getProfileData() {}
    
    func appleLoginSuccess() {
        if authVM?.registerData?.is_signup == true{
//            let signUp = SignUpVC()
//            signUp.appleData = authVM?.registerData
//            self.navigationController?.pushViewController(signUp, animated: true)
            showHome()
        }else{
            showHome()
        }
    }
    
    func googleLoginSuccess() {
        if authVM?.registerData?.is_signup == true {
//            let signUp = SignUpVC()
//            signUp.googleData = authVM?.registerData
//            self.navigationController?.pushViewController(signUp, animated: true)
            showHome()
        } else {
            showHome()
        }
    }
    
    func failed(error: String) {
        self.SignInBtn.isUserInteractionEnabled = true
    }
    
}
