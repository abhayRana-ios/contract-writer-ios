//
//  SignUpVC.swift
//  LTLC
//
//  Created by Dr.mac on 16/10/25.
//

import UIKit
import SKCountryPicker
import IQKeyboardManagerSwift

class SignUpVC: UIViewController {
    
    //MARK: - @IBOutlets -
    @IBOutlet weak var signInBtn: UIButton!
    @IBOutlet weak var alreadyHaveaccountLabel: UILabel!
    @IBOutlet weak var signupBtn: UIButton!
    @IBOutlet weak var IagreeLabel: UILabel!
    @IBOutlet weak var checkboxBtn: UIButton!
    @IBOutlet weak var passwordLabel: UILabel!
    @IBOutlet weak var EmailAddressLabel: UILabel!
    @IBOutlet weak var phoneTF: UITextField!
    @IBOutlet weak var flagImgView: UIImageView!
    @IBOutlet weak var PhoneNumberLabel: UILabel!
    @IBOutlet weak var UsernameLabel: UILabel!
    @IBOutlet weak var EnteryourLabel: UILabel!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var countryView: UIView!
    @IBOutlet weak var phoneNumberView: UIView!
    @IBOutlet weak var mainPhoneNoView: UIView!
    @IBOutlet weak var confirmPasswordLbl: UILabel!
    
    @IBOutlet weak var userNameField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var emailField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var passwordField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var confirmPassword: CustomOutlinedFloatingTextField!
    @IBOutlet weak var countryLbl: UILabel!
    @IBOutlet weak var passwordView: UIView!
    @IBOutlet weak var confirmPasswordView: UIView!
    
    var authVM:AuthVM?
    var signupData = SignUpAuthData()
    var dialCode:String?
    var isAgreeStatus = false
    var companySizeID:String?
    var appleData:AuthData?
    var googleData:AuthData?
    var isSignUp:Bool = false
    var countrycode:String?
    /// True while the email/phone check + OTP request is running.
    /// Guards every exit/submit path so nothing can fire twice or navigate mid-request.
    private(set) var isRequestInProgress = false

    //MARK: - LifeCycle -
    override func viewDidLoad() {
        super.viewDidLoad()
        authVM = AuthVM(observer: self)
        self.signupBtn.layer.masksToBounds = false
        self.navigationController?.navigationBar.isHidden = true
        self.setUpFields()
        self.fontsize()
        self.Tapgesture()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // Allow swipe-back to Login. The navigation bar is hidden, so the default
        // delegate would block the gesture; clearing it re-enables edge swipe.
        navigationController?.interactivePopGestureRecognizer?.isEnabled = !isRequestInProgress
        navigationController?.interactivePopGestureRecognizer?.delegate = nil
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // The pop gesture belongs to the shared navigation controller; restore it for the next screen.
        navigationController?.interactivePopGestureRecognizer?.isEnabled = true
    }
    
    func setUpFields() {
        IQKeyboardManager.shared.isEnabled = true
        userNameField.disallowSpaces = true
        emailField.disallowSpaces = true
        if appleData != nil{
            emailField.text = appleData?.email
            UsernameLabel.text = appleData?.username ?? ""
            passwordView.isHidden = true
            confirmPasswordView.isHidden = true
            emailField.textField.isUserInteractionEnabled = false
        }
        
        if googleData != nil{
            emailField.text = googleData?.email
            UsernameLabel.text = googleData?.username ?? ""
            passwordView.isHidden = true
            confirmPasswordView.isHidden = true
            emailField.textField.isUserInteractionEnabled = false
        }
        
        setDefaultCountry()
    }

    /// Picks the country shown when the screen first appears.
    /// Order: US (app default) → device region → hard-coded US, so the flag,
    /// dialing code and `countrycode` are always populated together.
    func setDefaultCountry() {
        let manager = CountryManager.shared
        let defaultCountry = manager.country(withCode: "US")
            ?? manager.currentCountry
            ?? Country(countryCode: "US")
        applyCountry(defaultCountry)
    }

    /// Single place that updates every piece of country state, so the flag in
    /// `flagImgView`, the dialing code in `countryLbl` and the ISO code in
    /// `countrycode` (sent as `country_iso`) can never get out of sync.
    func applyCountry(_ country: Country) {
        flagImgView.image = country.flag
        countryLbl.text = country.dialingCode ?? "+1"
        countrycode = country.countryCode
        print(countrycode ?? "")
        CountryManager.shared.lastCountrySelected = country
    }

    /// Syncs the picker's selected country with the country currently shown,
    /// so SKCountryPicker shows the checkmark on (and scrolls to) that country.
    func syncPickerSelectionWithLabel() {
        let manager = CountryManager.shared
        // Prefer the ISO code: it's unique, unlike dialing codes (+1 is shared by US/Canada etc.)
        if let iso = countrycode, let country = manager.country(withCode: iso) {
            manager.lastCountrySelected = country
            return
        }
        guard let text = countryLbl.text, !text.isEmpty else { return }
        let code = text.hasPrefix("+") ? text : "+\(text)"
        // Keep the current selection if it already matches (e.g. +1 shared by US/Canada)
        if manager.lastCountrySelected?.dialingCode == code { return }
        if let country = manager.countries.first(where: { $0.dialingCode == code }) {
            manager.lastCountrySelected = country
        }
    }
    
    func setTextFieldDelegate(){
        passwordField.isPasswordField = true
        confirmPassword.isPasswordField = true
    }
    
    //MARK: - @IBActions -
    @IBAction func actionSelectflag(_ sender: UIButton) {
        syncPickerSelectionWithLabel()
        let _: () = CountryPickerWithSectionViewController.presentController(on: self) { [weak self] country in
            guard let self = self else { return }
            self.dismiss(animated: true)
            self.applyCountry(country)
            self.phoneTF.text = ""
            self.phoneTF.becomeFirstResponder()
            if let newPos = self.phoneTF.position(from: self.phoneTF.endOfDocument, offset: 0) {
                self.phoneTF.selectedTextRange = self.phoneTF.textRange(from: newPos, to: newPos)
            }
        }
    }
    
    @IBAction func actionCheckbox(_ sender: UIButton) {
        sender.isSelected.toggle()
        self.isAgreeStatus = sender.isSelected
        checkboxBtn.setImage(UIImage(named: isAgreeStatus == true ? "checked" : "uncheckIcon"), for: .normal)
    }
    
    @IBAction func actionSignup(_ sender: UIButton) {
        guard !isRequestInProgress else { return }
        if let errorMessage = validateSignup(){
            NotificationAlert.NotificationAlert(titles: errorMessage)
            return
        }
        signupData = SignUpAuthData()
        signupData.role = RoleType.Organizer
        signupData.username = userNameField.text ?? ""
        signupData.country_code = countryLbl.text ?? "+1"
        signupData.country_iso = countrycode
        signupData.phone_number = phoneTF.text ?? ""
        signupData.email = emailField.text ?? ""
        signupData.password = passwordField.text ?? ""
        signupData.password_confirmation = confirmPassword.text ?? ""
        signupData.isAgree = isAgreeStatus
        signupData.google_token = googleData?.google_token ?? ""
        signupData.apple_token = appleData?.apple_token ?? ""
        signupData.company_size_id = Int(companySizeID ?? "")
        if isAgreeStatus == true{
            setScreenLoading(true)
            if appleData != nil{
                let param = AuthParam(role: RoleType.User,email: emailField.text ?? "",country_code: countryLbl.text ?? "+1",phone_number: phoneTF.text ?? "",is_signup: "1",apple_token: appleData?.apple_token ?? "")
                print(param)
                authVM?.checkEmailOrPhoneNumber(param: param,sendButton: signupBtn)
            }else if googleData != nil{
                let param = AuthParam(role: RoleType.User,email: emailField.text ?? "",country_code: countryLbl.text ?? "+1",phone_number: phoneTF.text ?? "",is_signup: "1",google_token: googleData?.google_token ?? "")
                print(param)
                authVM?.checkEmailOrPhoneNumber(param: param,sendButton: signupBtn)
            }else{
                let param = AuthParam(role: RoleType.User,email: emailField.text ?? "",country_code: countryLbl.text ?? "+1",phone_number: phoneTF.text ?? "",is_signup: "1")
                print(param)
                authVM?.checkEmailOrPhoneNumber(param: param,sendButton: signupBtn)
            }
        }
    }
    
    @IBAction func actionSignIn(_ sender: UIButton) {
        guard !isRequestInProgress else { return }
        self.navigationController?.popViewController(animated: true)
    }

    /// Locks the screen while the signup check / OTP request is running:
    /// no field edits and no Sign Up / Sign In (back) taps.
    /// Swipe-back is also blocked while loading so the screen can't be popped mid-request.
    func setScreenLoading(_ isLoading: Bool) {
        isRequestInProgress = isLoading
        if isLoading {
            view.endEditing(true)
        }
        navigationController?.interactivePopGestureRecognizer?.isEnabled = !isLoading
        view.isUserInteractionEnabled = !isLoading
        signupBtn.isUserInteractionEnabled = !isLoading
        signInBtn.isUserInteractionEnabled = !isLoading
    }
    
}

extension SignUpVC:AuthProtocol{
    func success() {
        // Email/phone check passed; keep the screen locked until the OTP request finishes.
        let fullNumber = (countryLbl.text ?? "") + (phoneTF.text ?? "")
        // Block swipe-back while the OTP request runs; setScreenLoading(false) re-enables it.
        navigationController?.interactivePopGestureRecognizer?.isEnabled = false
        AuthManager.shared.startAuth(phoneNumber: fullNumber) { [weak self] success in
            DispatchQueue.main.async {
                guard let self else { return }
                self.setScreenLoading(false)
                guard success else { return }
                let vc = VerificationCodeVC()
                vc.signupData = self.signupData
                self.navigationController?.pushViewController(vc, animated: true)
            }
        }
    }
    
    func getProfileData() {

    }
    
    func appleLoginSuccess() {}
    
    func googleLoginSuccess() {}
    
    func failed(error: String) {
        setScreenLoading(false)
        NotificationAlert.NotificationAlert(titles: error)
    }
}
