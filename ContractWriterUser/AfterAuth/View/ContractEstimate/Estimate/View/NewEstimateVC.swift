//
//  NewEstimateVC.swift
//  LTLC
//
//  Created by Dev Dharmaniapps on 28/11/25.
//

import UIKit
import SDWebImage

class NewEstimateVC: UIViewController {
    
    //MARK: - @IBOutlets -
    @IBOutlet weak var ContactDetailView: UIView!
    @IBOutlet weak var contractNumberTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var estimateTotalTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var tableViewProjetType: UITableView!
    @IBOutlet weak var tableViewHeight: NSLayoutConstraint!
    @IBOutlet weak var couponCodeTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var discountTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var salesTaxTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var taxAmountTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var NotesTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var signatureTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var GrandTotalTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var SelectContractField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var btnSubmit: UIButton!
    @IBOutlet weak var contractMainLbl: UILabel!
    @IBOutlet weak var streetAddressLbl: UILabel!
    @IBOutlet weak var zipCodeCountryLbl: UILabel!
    @IBOutlet weak var paymentTermsLbl: UILabel!
    @IBOutlet weak var termaAndConditionSalelbl: UILabel!
    @IBOutlet weak var dayPreliminaryLbl: UILabel!
    @IBOutlet weak var fairnessLbl: UILabel!
    @IBOutlet weak var nextStepLbl: UILabel!
    @IBOutlet weak var paymentTermsSignedLbl: UILabel!
    @IBOutlet weak var termaAndConditionSaleSignedLbl: UILabel!
    @IBOutlet weak var dayPreliminarySignedLbl: UILabel!
    @IBOutlet weak var fairnessSignedLbl: UILabel!
    @IBOutlet weak var nextStepSignedLbl: UILabel!
    @IBOutlet weak var misseleaneousSignedLbl: UILabel!
    
//    MARK: NEW OUTLETS
    @IBOutlet weak var typeofEstimateTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var jobNameTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var projectAddressTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var ProjectCityStateTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var projectZipTF: CustomOutlinedFloatingTextField!
    
    var viewModel = DraftEstimateDataModel()
    var selectedServiceIDs: [Int] = []
    var contractOrEstimateId: Int?
    var detailViewModel: LTLCVM?
    var signedParam: LTLCParam?
    var signedImageData: Data?
    var isSubmitCompleted = false

    private var contentSizeObservation: NSKeyValueObservation?
    
    //MARK: - LifeCycle -
    override func viewDidLoad() {
        super.viewDidLoad()
        self.setupTable()
        self.setViewModel()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        btnSubmit.setTitle(isSubmitCompleted ? "Mark as Paid" : "Submit", for: .normal)
        setViewModel()
        startObservingNetworkQuality()
        textActionField()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopObservingNetworkQuality()
    }
    
    func setViewModel(){
        self.detailViewModel = LTLCVM(observer: self)
        self.detailViewModel?.getAllUserContractDetailAPI(id: self.contractOrEstimateId ?? 0)
    }
    
    func setupTable() {
        self.btnSubmit.layer.masksToBounds = false
        self.tableViewProjetType.dataSource = self
        self.tableViewProjetType.delegate = self
        self.tableViewProjetType.register(UINib(nibName: "ProjectTypeTVC", bundle: nil), forCellReuseIdentifier: "ProjectTypeTVC")
        // or when this VC is deallocated — no manual removeObserver needed.
        contentSizeObservation = tableViewProjetType.observe(
            \.contentSize,
            options: [.new]
        ) { [weak self] _, change in
            guard let self, let newSize = change.newValue else { return }
            DispatchQueue.main.async {
                self.tableViewHeight.constant = newSize.height
            }
        }
    }
    
    func setUI(){
        let data = self.detailViewModel?.contractDetailData
        if let contact = data?.contact {
            let line1 = "\(data?.contact?.first_name ?? "\(contact.first_name ?? "")")"
            let line2 = "\(data?.project_address ?? "\(data?.project_address ?? "")"),\(data?.project_city_state ?? "\(data?.project_address ?? "")"), \(data?  .zip_code ?? "\(data?.zip_code ?? "")")"
            self.zipCodeCountryLbl.text = line2
            self.streetAddressLbl.text = line1
        }
        self.contractMainLbl.text = data?.job_name
        self.SelectContractField.text = data?.agreement?.name
        self.couponCodeTF.text = data?.coupon_code
        self.discountTF.text = "$\(data?.discount ?? "0")"
        self.taxAmountTF.text = "$\(data?.tax_amount ?? "0")"
        self.NotesTF.text = data?.notes
        self.GrandTotalTF.text = "$\(data?.grand_total ?? "0")"
        self.contractNumberTF.text = data?.unique_code
        self.estimateTotalTF.text = "$\(data?.rooms_total ?? "0")"
        self.typeofEstimateTF.text = data?.estimate_type?.name ?? ""
        self.jobNameTF.text = data?.job_name ?? ""
        self.projectAddressTF.text = data?.project_address ?? ""
        self.ProjectCityStateTF.text = data?.project_city_state ?? ""
        self.projectZipTF.text = data?.zip_code ?? ""
        if data?.sales_tax_included == 1 {
            self.salesTaxTF.text = "Yes"
        } else {
            self.salesTaxTF.text = "No"
        }
        let fileURL = data?.authorized_signature?.file_url
        let isAgreementSigned = data?.agreement_signed ?? false
        let isFullyPaid = (data?.payment_status ?? 0) == 1
        if isFullyPaid {
            btnSubmit.isHidden = true
            isSubmitCompleted = false
        } else if let url = fileURL, !url.isEmpty, isAgreementSigned {
            btnSubmit.isHidden = true
            btnSubmit.setTitle("Mark as Paid", for: .normal)
            isSubmitCompleted = true
        } else {
            btnSubmit.isHidden = true
            btnSubmit.setTitle("Mark as Paid", for: .normal)
            isSubmitCompleted = false
        }
        if let urlString = data?.authorized_signature?.file_url,
           let url = URL(string: urlString) {
            signatureTF.setRightImage( from: url,placeholder: UIImage(named: "") )
        }
        self.updateAgreementUI(isSigned: data?.agreement_signed == true)
        
    }
    
    func textActionField(){
        NotesTF.configureDropdown(full: true) {
            let vc = NoteVC()
            vc.note = self.NotesTF.text
            vc.titleTxt = "Note"
            vc.noteTextField = { text in
                self.NotesTF.text = text
            }
            self.presentSheet(vc)
        }
    }
    
    func updateAgreementUI(isSigned: Bool) {
        let signedLabels = [paymentTermsSignedLbl,termaAndConditionSaleSignedLbl,dayPreliminarySignedLbl,fairnessSignedLbl,nextStepSignedLbl,misseleaneousSignedLbl]
        signedLabels.forEach { label in
            label?.isHidden = !isSigned
        }
    }

    //MARK: - @IBActions-
    @IBAction func btnBackAction(_ sender: Any) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func btnAddContactDetailsAction(_ sender: Any) {
        let vc = AddContactDetails()
        vc.contractDetail = self.detailViewModel?.contractDetailData
        self.navigationController?.pushViewController(vc, animated: true)
    }
    
    @IBAction func btnPaymenTermsAction(_ sender: Any) {
        let vc = PaymentTermsVC()
        vc.contractDetail = self.detailViewModel?.contractDetailData
        vc.delegate = self
        vc.type = .payment
        if paymentTermsSignedLbl.isHidden == false{
            vc.signatureBool = "Signed"
        }else{
            vc.signatureBool = ""
        }
        vc.signatureUpdate = { [self] in
            setViewModel()
        }
        presentSheet(vc)
    }
    
    @IBAction func btnTermsAction(_ sender: Any) {
        let vc = PaymentTermsVC()
        vc.contractDetail = self.detailViewModel?.contractDetailData
        vc.delegate = self
        vc.type = .saleTerms
        if termaAndConditionSaleSignedLbl.isHidden == false{
            vc.signatureBool = "Signed"
        }else{
            vc.signatureBool = ""
        }
        vc.signatureUpdate = { [self] in
            setViewModel()
        }
        presentSheet(vc)
    }
    
    @IBAction func btnNoticeAction(_ sender: Any) {
        let vc = PaymentTermsVC()
        vc.contractDetail = self.detailViewModel?.contractDetailData
        vc.delegate = self
        vc.type = .preliminaryNotice
        if dayPreliminarySignedLbl.isHidden == false{
            vc.signatureBool = "Signed"
        }else{
            vc.signatureBool = ""
        }
        vc.signatureUpdate = { [self] in
            setViewModel()
        }
        presentSheet(vc)
    }
    
    
    @IBAction func btnAgreementAction(_ sender: Any) {
        let vc = PaymentTermsVC()
        vc.contractDetail = self.detailViewModel?.contractDetailData
        vc.delegate = self
        vc.type = .fairness
        if fairnessSignedLbl.isHidden == false{
            vc.signatureBool = "Signed"
        }else{
            vc.signatureBool = ""
        }
        vc.signatureUpdate = { [self] in
            setViewModel()
        }
        presentSheet(vc)
    }
    
    @IBAction func btnNextStepAction(_ sender: Any) {
        let vc = PaymentTermsVC()
        vc.contractDetail = self.detailViewModel?.contractDetailData
        vc.delegate = self
        vc.type = .nextStep
        if nextStepSignedLbl.isHidden == false{
            vc.signatureBool = "Signed"
        }else{
            vc.signatureBool = ""
        }
        vc.signatureUpdate = { [self] in
            setViewModel()
        }
        presentSheet(vc)
    }
    
    @IBAction func miscellaneousbtnAction(_ sender: UIButton) {
        let vc = PaymentTermsVC()
        vc.contractDetail = self.detailViewModel?.contractDetailData
        vc.delegate = self
        vc.type = .mislleaneous
        if misseleaneousSignedLbl.isHidden == false{
            vc.signatureBool = "Signed"
        }else{
            vc.signatureBool = ""
        }
        vc.signatureUpdate = { [self] in
            setViewModel()
        }
        presentSheet(vc)
    }
    
    
    
    @IBAction func btnSubmitAction(_ sender: Any) {
//        let vc = PaymentMethodVC()
//        vc.paymentId =  String(self.detailViewModel?.contractDetailData?.id ?? Int())
//        vc.paymentType = "estimate"
//        vc.payAmount = self.detailViewModel?.contractDetailData?.grand_total ?? ""
//        self.navigationController?.pushViewController(vc, animated: true)     
        let param = ChargeCustomerParam(amount: self.detailViewModel?.contractDetailData?.grand_total ?? "", object_type: "estimate", object_id: self.detailViewModel?.contractDetailData?.id ?? 0)
        detailViewModel?.proceedPay(param: param)


    }
}
//MARK: - UITableViewDelegate, UITableViewDataSource
extension NewEstimateVC: UITableViewDelegate, UITableViewDataSource{
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return self.detailViewModel?.contractDetailData?.room_items?.count ?? 0
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: "ProjectTypeTVC", for: indexPath
        ) as? ProjectTypeTVC else {
            assertionFailure("ProjectTypeTVC cell misconfigured — check nib registration in setupTable()")
            return UITableViewCell()
        }
        let data = self.detailViewModel?.contractDetailData?.room_items?[indexPath.row]
        cell.lblTitle.text = data?.name
        cell.itemCountLbl.text = "\(data?.items ?? 0) Item"
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let vc = EstimateListUserVC()
        vc.serviceID = "\(self.detailViewModel?.contractDetailData?.room_items?[indexPath.row].service_id ?? 0)"
        vc.uniqueID = self.detailViewModel?.contractDetailData?.unique_code ?? ""
        self.navigationController?.pushViewController(vc, animated: true)
    }
    
}

extension NewEstimateVC: PaymentTermsDelegate {
    func didSubmitPaymentTerms(param: LTLCParam, signatureData: Data) {
        self.signedParam = param
        self.signedImageData = signatureData
    }
}

extension NewEstimateVC: LTLCProtocol {
    func getSignature() {
        isSubmitCompleted = true
        btnSubmit.isHidden = true
        btnSubmit.setTitle("Paid", for: .normal)
    }
    func getContractDetailData() {
        self.setUI()
        self.tableViewProjetType.reloadData()
    }
    func success() {}
    func getProfileData() {}
    func appleLoginSuccess() {}
    func googleLoginSuccess() {}
    func getContractData() {}
    func failed(error: String) { }
}

