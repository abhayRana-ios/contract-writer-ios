//
//  VerificationCodeVC.swift
//  LTLC
//
//  Created by Dr.mac on 16/10/25.
//

import UIKit
import IQKeyboardManagerSwift

protocol BackspaceDetectingTextFieldDelegate: AnyObject {
    func textFieldDidDeleteBackward(_ textField: UITextField)
}

class BackspaceDetectingTextField: UITextField {
    weak var backspaceDelegate: BackspaceDetectingTextFieldDelegate?
    
    override func deleteBackward() {
        super.deleteBackward()
        backspaceDelegate?.textFieldDidDeleteBackward(self)
    }
}

class VerificationCodeVC: UIViewController {
    
    //MARK: - @IBOutlets -
    @IBOutlet weak var firstTF: BackspaceDetectingTextField!
    @IBOutlet weak var secondTF: BackspaceDetectingTextField!
    @IBOutlet weak var thirdTF: BackspaceDetectingTextField!
    @IBOutlet weak var fourthTF: BackspaceDetectingTextField!
    @IBOutlet weak var fifthTF: BackspaceDetectingTextField!
    @IBOutlet weak var sixthTF: BackspaceDetectingTextField!
    @IBOutlet weak var pleaseEnterLabel: UILabel!
    @IBOutlet weak var verificatonCodeLabel: UILabel!
    @IBOutlet weak var btnSubmit: UIButton!
    @IBOutlet weak var viewBottomConstraint: NSLayoutConstraint!
    @IBOutlet weak var durationCountLbl: UILabel!
    @IBOutlet weak var btnresend: UIButton!
    @IBOutlet weak var btnBack: UIButton!
    
    var number:String?
    var keyboard: KeyboardVM?
    var signupData:SignUpAuthData?
    var authVM:AuthVM?
    private var resendTimer: Timer?
    private var remainingSeconds = 30

    //MARK: - LifeCycle -
    override func viewDidLoad() {
        super.viewDidLoad()
        authVM = AuthVM(observer: self)
        verificationuiupdate()
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopResendTimer()
        IQKeyboardManager.shared.isEnabled = true

    }
    
    //MARK: - Timer -
    private func startResendTimer() {
        remainingSeconds = 30
        durationCountLbl.isHidden = false
        btnresend.isHidden = false
        btnresend.isUserInteractionEnabled = false
        updateTimerLabel()
        stopResendTimer()
        resendTimer = Timer.scheduledTimer(timeInterval: 1.0, target: self, selector: #selector(timerTick), userInfo: nil, repeats: true)
    }
    
    private func stopResendTimer() {
        resendTimer?.invalidate()
        resendTimer = nil
    }
    
    @objc private func timerTick() {
        remainingSeconds -= 1
        if remainingSeconds <= 0 {
            stopResendTimer()
            durationCountLbl.isHidden = true
            btnresend.isHidden = false
            btnresend.isUserInteractionEnabled = true
        } else {
            updateTimerLabel()
        }
    }
    
    private func updateTimerLabel() {
        let minutes = remainingSeconds / 60
        let seconds = remainingSeconds % 60
        durationCountLbl.text = String(format: "%02d:%02d", minutes, seconds)
    }
    
    func verificationuiupdate(){
        IQKeyboardManager.shared.isEnabled = false
        setDelegates()
        self.navigationController?.navigationBar.isHidden = true
        self.btnSubmit.layer.masksToBounds = false
        pleaseEnterLabel.text = "Please enter the code send to \(signupData?.country_code ?? "") \(signupData?.phone_number ?? "")"
        startResendTimer()

    }
    
    
    func setDelegates(){
        self.firstTF.delegate = self
        self.secondTF.delegate = self
        self.thirdTF.delegate = self
        self.fourthTF.delegate = self
        self.fifthTF.delegate = self
        self.sixthTF.delegate = self
        self.firstTF.backspaceDelegate = self
        self.secondTF.backspaceDelegate = self
        self.thirdTF.backspaceDelegate = self
        self.fourthTF.backspaceDelegate = self
        self.fifthTF.backspaceDelegate = self
        self.sixthTF.backspaceDelegate = self
    }
    
    //MARK: - @IBActions -
    @IBAction func actionBack(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func btnSubmitAction(_ sender: Any) {
        if (firstTF.text?.count ?? 0 > 0) && (secondTF.text?.count ?? 0 > 0) && (thirdTF.text?.count ?? 0 > 0) && (fourthTF.text?.count ?? 0 > 0) && (fifthTF.text?.count ?? 0 > 0) && (sixthTF.text?.count ?? 0 > 0) {
            ActivityIndicator.shared.showActivityIndicator()
            setRequestInProgress(true)
            let codeTextField = "\(firstTF.text ?? "")\(secondTF.text ?? "")\(thirdTF.text ?? "")\(fourthTF.text ?? "")\(fifthTF.text ?? "")\(sixthTF.text ?? "")"
            AuthManager.shared.verifyCode(smsCode: codeTextField) { [weak self] success in
                guard let self else { return }
                ActivityIndicator.shared.hideActivityIndicator()
                if success{
                    // Stay locked while the signup API runs; success()/failed(error:) decide what happens next.
                    let param = AuthParam(role: RoleType.User,
                                          username: signupData?.username,
                                          email: signupData?.email,
                                          password: signupData?.password,
                                          password_confirmation: signupData?.password_confirmation,
                                          country_iso: signupData?.country_iso,
                                          country_code: signupData?.country_code,
                                          phone_number: signupData?.phone_number,
                                          device_token: DataManager.deviceToken ?? "",
                                          device_type: "ios")
                    authVM?.signup(param: param, isTermsAccepted: signupData?.isAgree ?? false)
                }else{
                    setRequestInProgress(false)
                    NotificationAlert.NotificationAlert(titles: "Invalid otp. Please check and try again")
                }
            }
        }else{
            NotificationAlert.NotificationAlert(titles: "Please Fill OTP")
        }
    }
    
    @IBAction func btnResendCodeAction(_ sender: Any) {
        otpFields.forEach { $0.text = "" }
        setRequestInProgress(true)
        let fullNumber = (signupData?.country_code ?? "") + (signupData?.phone_number ?? "")
        AuthManager.shared.startAuth(phoneNumber: fullNumber) { [weak self] success in
            DispatchQueue.main.async {
                guard let self else { return }
                ActivityIndicator.shared.hideActivityIndicator()
                self.setRequestInProgress(false)
                if success {
                    self.startResendTimer()
                }
            }
        }
    }

    //MARK: - Helpers -
    private var otpFields: [BackspaceDetectingTextField] {
        [firstTF, secondTF, thirdTF, fourthTF, fifthTF, sixthTF]
    }

    /// Locks the OTP fields, submit/resend/back buttons and swipe-back while a submit
    /// (verify + signup) or resend request is in flight, so the user can't type or
    /// leave the screen before the request finishes.
    /// On unlock, resend is only re-enabled if the countdown isn't running.
    private func setRequestInProgress(_ inProgress: Bool) {
        if inProgress {
            view.endEditing(true)
        }
        otpFields.forEach { $0.isUserInteractionEnabled = !inProgress }
        btnBack?.isUserInteractionEnabled = !inProgress
        btnresend.isUserInteractionEnabled = !inProgress && resendTimer == nil
        btnSubmit.isUserInteractionEnabled = !inProgress
        navigationController?.interactivePopGestureRecognizer?.isEnabled = !inProgress
    }
}

//MARK: - UITextFieldDelegate -
extension VerificationCodeVC: UITextFieldDelegate{
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        if string.isEmpty {
            return true
        }
        textField.text = string
        switch textField {
        case firstTF:
            secondTF.becomeFirstResponder()
        case secondTF:
            thirdTF.becomeFirstResponder()
        case thirdTF:
            fourthTF.becomeFirstResponder()
        case fourthTF:
            fifthTF.becomeFirstResponder()
        case fifthTF:
            sixthTF.becomeFirstResponder()
        case sixthTF:
            sixthTF.resignFirstResponder()
        default:
            break
        }
        return false
    }
}

//MARK: - BackspaceDetectingTextFieldDelegate -
extension VerificationCodeVC: BackspaceDetectingTextFieldDelegate{
    func textFieldDidDeleteBackward(_ textField: UITextField) {
        switch textField {
        case secondTF:
            firstTF.becomeFirstResponder()
        case thirdTF:
            secondTF.becomeFirstResponder()
        case fourthTF:
            thirdTF.becomeFirstResponder()
        case fifthTF:
            fourthTF.becomeFirstResponder()
        case sixthTF:
            fifthTF.becomeFirstResponder()
        default:
            break
        }
    }
}

extension VerificationCodeVC:AuthProtocol{
    func success() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8){
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let sceneDelegate = scene.delegate as? SceneDelegate else { return }
        let loginVC = LoginVC(nibName: "LoginVC", bundle: nil)
        let navigationController = UINavigationController(rootViewController: loginVC)
        sceneDelegate.window?.rootViewController = navigationController
        sceneDelegate.window?.makeKeyAndVisible()
        }
    }
    
    func getProfileData() {
    }
    
    func appleLoginSuccess() {
    }
    
    func googleLoginSuccess() {
    }
    
    func failed(error: String) {
        // Signup API failed; unlock so the user can retry or go back.
        setRequestInProgress(false)
        NotificationAlert.NotificationAlert(titles: error)
    }
}
