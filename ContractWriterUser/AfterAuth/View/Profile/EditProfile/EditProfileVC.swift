//
//  EditProfileVC.swift
//  LTLC
//
//  Created by Dev Dharmaniapps on 27/11/25.
//

import UIKit
import SKCountryPicker
import IQKeyboardManagerSwift
import AVFoundation

var updateSetProfile:(()->())?

class EditProfileVC: UIViewController {
    
    //MARK: - @IBOutlets -
    @IBOutlet weak var userNameField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var flagImgView: UIImageView!
    @IBOutlet weak var phoneTF: UITextField!
    @IBOutlet weak var phoneNumberView: UIView!
    @IBOutlet weak var btnSave: UIButton!
    @IBOutlet weak var userImage: UIImageView!
    @IBOutlet weak var countryCodeLbl: UILabel!
    
    var profileData:AuthData?
    var profileVM:LTLCVM?
    var countryCode:String?
    /// Set only when the user picks a new photo, so unchanged images aren't re-uploaded.
    private var pickedProfileImage: UIImage?

    //MARK: - LifeCycle -
    override func viewDidLoad() {
        super.viewDidLoad()
        profileVM = LTLCVM(observer: self)
        self.btnSave.layer.masksToBounds = false
        self.navigationController?.navigationBar.isHidden = true
        IQKeyboardManager.shared.isEnabled = true
        userNameField.disallowSpaces = true
        updateProfileData()
    }
        
    func setCountry(iso: String?, dialingCode: String?) {
        let manager = CountryManager.shared
        let isoCountry = iso
            .flatMap { $0.trimmingCharacters(in: .whitespaces).uppercased() }
            .flatMap { $0.isEmpty ? nil : manager.country(withCode: $0) }
        let dialCountry = dialingCode
            .flatMap { $0.trimmingCharacters(in: .whitespaces) }
            .flatMap { $0.isEmpty ? nil : ($0.hasPrefix("+") ? $0 : "+\($0)") }
            .flatMap { code in manager.countries.first(where: { $0.dialingCode == code }) }
        let country = isoCountry
            ?? dialCountry
            ?? manager.country(withCode: "US")
            ?? Country(countryCode: "US")
        applyCountry(country)
    }

    func applyCountry(_ country: Country) {
        flagImgView.image = country.flag
        countryCodeLbl.text = country.dialingCode ?? ""
        countryCode = country.countryCode
        CountryManager.shared.lastCountrySelected = country
    }

    func syncPickerSelectionWithLabel() {
        let manager = CountryManager.shared
        // Prefer the ISO code: it's unique, unlike dialing codes
        if let iso = countryCode, let country = manager.country(withCode: iso) {
            manager.lastCountrySelected = country
            return
        }
        guard let text = countryCodeLbl.text, !text.isEmpty else { return }
        let code = text.hasPrefix("+") ? text : "+\(text)"
        if manager.lastCountrySelected?.dialingCode == code { return }
        if let country = manager.countries.first(where: { $0.dialingCode == code }) {
            manager.lastCountrySelected = country
        }
    }
    
    func updateProfileData(){
        userImage.layer.cornerRadius = userImage.frame.height / 2
        userImage.clipsToBounds = true
        if profileData != nil {
            userImage.setProfileImage(from: profileData?.profile_photo_url)
            userNameField.text = profileData?.username ?? ""
            setCountry(iso: profileData?.country_iso, dialingCode: profileData?.country_code)
            phoneTF.text = profileData?.phone_number ?? ""
        }
    }
    
    func openCamera() {
        let cameraStatus = AVCaptureDevice.authorizationStatus(for: .video)
        switch cameraStatus {
        case .authorized:
            DispatchQueue.main.async {
                self.presentCamera()
            }
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            self.presentCamera()
                        }
                    } else {
                        self.showCameraPermissionAlert()
                    }
                }
            }
        case .denied, .restricted:
            showCameraPermissionAlert()
        @unknown default:
            break
        }
    }

    private func presentCamera() {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else { return }
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = self
        picker.allowsEditing = true
        present(picker, animated: true)
    }

    private func showCameraPermissionAlert() {
        let alert = UIAlertController(
            title: "Camera Permission Required",
            message: "Camera access is required to take a profile photo. Please enable camera permission from Settings.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Open Settings", style: .default) { _ in
            if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(settingsURL)
            }
        })
        present(alert, animated: true)
    }

    func openGallery() {
        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary
        picker.delegate = self
        picker.allowsEditing = true
        present(picker, animated: true)
    }
    
    // MARK: - Username Validation-
    func validateUsername() -> String? {
        guard let username = userNameField.text?
            .trimmingCharacters(in: .whitespaces),
              !username.isEmpty else {
            return "Please enter username"
        }
        if username.count < 6 {
            return "Username must be minimum 6 characters long"
        }
        if username.contains(" ") {
            return "Username should not contain spaces"
        }
        if !isValidUsername(username) {
            return "Username can contain only alphabets, numbers, and underscore"
        }
        
        return nil
    }

    func isValidUsername(_ username: String) -> Bool {
        let usernameRegex = "^[A-Za-z0-9_]+$"
        let predicate = NSPredicate(format: "SELF MATCHES %@", usernameRegex)
        return predicate.evaluate(with: username)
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
    
    @IBAction func btnBackAction(_ sender: Any) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func btnAddProfileAction(_ sender: Any) {
        let alert = UIAlertController(title: "Select Image",message: nil,preferredStyle: .actionSheet)
        alert.addAction(UIAlertAction(title: "Camera", style: .default) { _ in
            self.openCamera()
        })
        alert.addAction(UIAlertAction(title: "Gallery", style: .default) { _ in
            self.openGallery()
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        if UIDevice.current.userInterfaceIdiom == .pad,
           let popover = alert.popoverPresentationController {
            popover.sourceView = self.view
            popover.sourceRect = CGRect(x: self.view.bounds.midX,y: self.view.bounds.maxY,width: 0,height: 0)
            popover.permittedArrowDirections = []
        }
        present(alert, animated: true)
    }

    
    @IBAction func btnSaveAction(_ sender: Any) {
        if let errorMessage = validateUsername() {
            NotificationAlert.NotificationAlert(titles: errorMessage)
            return
        }
        let param =  LTLCParam(username: userNameField.text ?? "",country_iso: countryCode,country_code: countryCodeLbl.text,phone_number: phoneTF.text,role: RoleType.User)
        // Upload the image only if the user picked a new one.
        let profileImageData = pickedProfileImage?.jpegData(compressionQuality: 0.5)
        profileVM?.updateProfileDetail(param: param,profileData: profileImageData,imageParam: "profile_image")
    }
}

extension EditProfileVC:UIImagePickerControllerDelegate,UINavigationControllerDelegate {
    func imagePickerController(_ picker: UIImagePickerController,didFinishPickingMediaWithInfo info:[UIImagePickerController.InfoKey : Any]) {
        let image = (info[.editedImage] ?? info[.originalImage]) as? UIImage
        if let image {
            pickedProfileImage = image
        }
        userImage.image = image ?? userImage.image
        userImage.contentMode = .scaleAspectFill
        userImage.clipsToBounds = true
        picker.dismiss(animated: true)
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }

}
extension EditProfileVC:LTLCProtocol{
    func getSignature() {
        
    }
    
    func getContractDetailData() {
        
    }
    
    func getContractData() {
        
    }
    
    func success() {
        // Seed the image cache with the uploaded photo so Profile/Home show it instantly.
        if let pickedProfileImage {
            UIImageView.cacheUploadedProfileImage(pickedProfileImage, for: profileVM?.profileData?.profile_photo_url)
        }
        self.navigationController?.popViewController(animated: true) {
            updateSetProfile?()
        }
    }
    func getProfileData() {}
    func appleLoginSuccess() {}
    func googleLoginSuccess() {}
    func failed(error: String) {}
}
