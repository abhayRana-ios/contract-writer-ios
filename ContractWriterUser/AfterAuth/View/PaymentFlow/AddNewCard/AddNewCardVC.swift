//
//  AddNewCardVC.swift
//  ContractWriterUser
//
//  Created by Dharmani Apps on 03/02/26.
//

import UIKit
import CCValidator

class AddNewCardVC: UIViewController,UITextFieldDelegate {
    
    
    
    @IBOutlet weak var countryTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var cardNameTF: CustomOutlinedFloatingTextField!
    
    @IBOutlet weak var zipCodeText: CustomOutlinedFloatingTextField!
    @IBOutlet weak var stateTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var cityTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var streetTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var cvvTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var expireDateTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var cardNumberTF: CustomOutlinedFloatingTextField!
    var datePicker = MonthYearPickerView()
    var monthLbl:String?
    var yearLbl:String?
    var addCardOrg:LTLCVM?
    var cardExpValue:String?
    override func viewDidLoad() {
        super.viewDidLoad()
        addCardOrg = LTLCVM(observer: self)
        configureUI()
    }
    
    
    @IBAction func btnBAck(_ sender: Any) {
        self.navigationController?.popViewController(animated: true)
    }
    
    
    @IBAction func btnSave(_ sender: Any) {
        guard validateFields() else {
            return
        }
        let param = AddCardParam(full_name: self.cardNameTF.text ?? "",card_number:self.cardNumberTF.text ?? "",card_cvv:self.cvvTF.text ?? "", card_exp: cardExpValue ?? "",address_1:self.streetTF.text ?? "",address_city:self.cityTF.text ?? "",address_state:self.stateTF.text ?? "",address_zip: self.zipCodeText.text ?? "",address_country:self.countryTF.text ?? "")
        addCardOrg?.addCard(param: param)
    }
    
    
    func configureUI(){
        self.cardNumberTF.isCardNumberField = true
        self.zipCodeText.isZipCodeField = true
        self.cvvTF.isCVVField = true
        self.cardNumberTF.keyboardType = .phonePad
        self.cvvTF.keyboardType = .phonePad
        self.zipCodeText.keyboardType = .phonePad
        cardNameTF.allowLeadingSpace = true
        cardNameTF.textField.autocapitalizationType = .words
        countryTF.allowLeadingSpace = false
        stateTF.allowLeadingSpace = false
        cityTF.allowLeadingSpace = false
        streetTF.allowLeadingSpace = false
        expireDateTF.allowLeadingSpace = false
        
        self.expireDateTF.textField.inputView =  self.datePicker
        self.datePicker.onDateSelected = { (month: Int, year: Int) in
            let dateString = String(format: "%02d/%d", month, year)
            self.expireDateTF.text = dateString
            let apiMonth = String(format: "%02d", month)
            let apiYear = String(format: "%02d", year % 100)
            let dateComponents = dateString.split(separator: "/")
            if dateComponents.count == 2 {
                self.monthLbl = apiMonth
                self.yearLbl = apiYear
                self.cardExpValue = apiMonth + apiYear   // "0428"
                
            } else {
                #if DEBUG
                print("Invalid card date format")
                #endif
            }
        }
        self.cardNameTF.textField.autocapitalizationType = .words
    }
 
    
    func validateFields() -> Bool {
        // Validate cardholder name
        if let cardName = cardNameTF.text, cardName.trimmingCharacters(in: .whitespaces).isEmpty {
            NotificationAlert.NotificationAlert(titles: "Please enter the cardholder's full name.")
            
            return false
        }
        
        // Validate card number
        if let cardNumber = cardNumberTF.text?.replacingOccurrences(of: " ", with: ""), cardNumber.count != 16 {
            NotificationAlert.NotificationAlert(titles: "Please enter a valid 16-digit card number.")
            
            return false
        }
        
        // Validate expiration date and always derive cardExpValue from the
        // validated text — not solely from the picker callback — so that the
        // API parameter is always populated when btnSave fires.
        if let expireDate = expireDateTF.text {
            let dateComponents = expireDate.split(separator: "/")
            if dateComponents.count == 2 {
                let month = String(dateComponents[0])
                let year  = String(dateComponents[1])
                if !isValidExpirationDate(month: month, year: year) {
                    NotificationAlert.NotificationAlert(titles: "The expiration date is invalid or expired.")
                    return false
                }
                // Derive the MMYY API format (2-digit year) from validated text.
                if let yearInt = Int(year) {
                    cardExpValue = String(format: "%@%02d", month, yearInt % 100)
                } else {
                    NotificationAlert.NotificationAlert(titles: "Please enter a valid expiration date")
                    return false
                }
            } else {
                NotificationAlert.NotificationAlert(titles: "Please enter a valid expiration date")
                return false
            }
        } else {
            NotificationAlert.NotificationAlert(titles: "Please enter a valid expiration date")
            return false
        }
        
        // Validate CVV
        if let cvv = cvvTF.text, cvv.count != 3 {
            NotificationAlert.NotificationAlert(titles: "Please enter a valid CVV code.")
            
            return false
        }
        
        // Street
        guard let street = streetTF.text?.trimmingCharacters(in: .whitespaces),
              !street.isEmpty else {
            NotificationAlert.NotificationAlert(titles:"Please enter street address.")
            return false
        }
        
        // City
        guard let city = cityTF.text?.trimmingCharacters(in: .whitespaces),
              !city.isEmpty else {
            NotificationAlert.NotificationAlert(titles:"Please enter city.")
            return false
        }
        
        // State
        guard let state = stateTF.text?.trimmingCharacters(in: .whitespaces),
              !state.isEmpty else {
            NotificationAlert.NotificationAlert(titles:"Please enter state.")
            return false
        }
        
        // ZIP Code (5–6 digits – adjust if needed)
        guard let zip = zipCodeText.text,
              zip.count >= 5,
              zip.allSatisfy({ $0.isNumber }) else {
            NotificationAlert.NotificationAlert(titles:"Please enter a valid ZIP code.")
            return false
        }
        
        // Country
        guard let country = countryTF.text?.trimmingCharacters(in: .whitespaces),
              !country.isEmpty else {
            NotificationAlert.NotificationAlert(titles:"Please select country.")
            return false
        }
        
        
        return true
    }
    func isValidExpirationDate(month: String, year: String) -> Bool {
        let currentDate = Date()
        let calendar = Calendar.current
        let currentYear = calendar.component(.year, from: currentDate)
        let currentMonth = calendar.component(.month, from: currentDate)
        
        if let expMonth = Int(month), let expYear = Int(year) {
            return (expYear > currentYear) || (expYear == currentYear && expMonth >= currentMonth)
        }
        return false
    }
    
    
}



extension AddNewCardVC:LTLCProtocol{
    func success() {
        self.navigationController?.popViewController(animated: true)
    }
    
    func getProfileData() {}
    func appleLoginSuccess() {}
    func googleLoginSuccess() {}
    func getContractData() {}
    func getSignature() {}
    func getContractDetailData() {}
    func failed(error: String) {}
}
