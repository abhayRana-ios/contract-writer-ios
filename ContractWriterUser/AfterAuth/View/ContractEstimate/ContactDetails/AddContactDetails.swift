//
//  AddContactDetails.swift
//  LTLC
//
//  Created by Dev Dharmaniapps on 01/12/25.
//

import UIKit
import IQKeyboardManagerSwift

class AddContactDetails: UIViewController {
    
    //MARK: - @IBOutlets -
    @IBOutlet weak var userTypeField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var jobNameField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var firstNameField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var lastNameField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var contactNumberField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var emailField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var altEmailField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var projectAddressField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var projectCityStateField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var projectZipField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var typeOfEstimateFiedl: CustomOutlinedFloatingTextField!
    
    var saveAction: (()->())?
    var historyFields: [CustomOutlinedFloatingTextField] = []
    var contractDetail: getAllUserContractDetailData?
    //MARK: - LifeCycle -
    override func viewDidLoad() {
        super.viewDidLoad()
        self.setupKeyboardTypes()
        self.setData()
    }
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        IQKeyboardManager.shared.isEnabled = true
    }
    
    func setupKeyboardTypes() {
        contactNumberField.keyboardType = .numberPad
        projectZipField.keyboardType = .numberPad
    }
    
    func setData() {
        guard let data = contractDetail else { return }
        self.userTypeField.text = data.contact?.user_type
        self.jobNameField.text = data.job_name
        self.typeOfEstimateFiedl.text = data.estimate_type?.name
        self.userTypeField.text = data.contact?.user_type
        self.firstNameField.text = data.contact?.first_name
        self.lastNameField.text = data.contact?.last_name
        self.contactNumberField.text = data.contact?.contact_number
        self.emailField.text = data.contact?.email
        self.altEmailField.text = data.contact?.alt_email
        self.projectAddressField.text = data.contact?.project_address
        self.projectCityStateField.text = data.contact?.project_city_state
        self.projectZipField.text = data.contact?.zip_code
    }
    
    //MARK: - @IBActions -
    @IBAction func btnBackAction(_ sender: Any) {
        self.navigationController?.popViewController(animated: true)
    }
    
}
