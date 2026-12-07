//
//  InvoicesAnswerVC.swift
//  ContractWriterUser
//
//  Created by Dev Dharmaniapps on 18/12/25.
//

import UIKit

enum InvoiceSource {
    case invoice(id: String)
    case order(id: String)
}

class InvoicesAnswerVC: UIViewController {

    @IBOutlet weak var btnPay: UIButton!
    @IBOutlet weak var titlelabel: UILabel!
    @IBOutlet weak var invoiceCV: UICollectionView!
    @IBOutlet weak var changeOrderView: UIView!
    @IBOutlet weak var inRelationView: UIView!
    @IBOutlet weak var amountView: UIView!
    @IBOutlet weak var signatureOutsideView: UIView!
    @IBOutlet weak var iUnderstandLabelView: UIView!
    @IBOutlet weak var shareView: UIView!
    @IBOutlet weak var totalCostView: UIView!
    @IBOutlet weak var signatureTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var invoiceCollectionHeightConstraint: NSLayoutConstraint!
    @IBOutlet weak var fieldsStackView: UIStackView!
    @IBOutlet weak var jobDetailsHeaderView: UIView!
    @IBOutlet weak var billingSectionView: UIView!
    @IBOutlet weak var summaryNotesHeaderView: UIView!
    @IBOutlet weak var billingTableView: UITableView!
    @IBOutlet weak var billingTableHeightConstraint: NSLayoutConstraint!

    @IBOutlet weak var nameTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var phoneTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var companyTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var addressTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var jobNameTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var inrelationshipContractTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var amountTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var chnageOrderTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var notesTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var totalNewCostTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var sendCopyTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var signatureBtn: UIButton!
    
    var source: InvoiceSource?
    var invoiceOrg:LTLCVM?
    var billingItems:[BillingItem] = []

    private var billingContentSizeObservation: NSKeyValueObservation?

    override func viewDidLoad() {
        super.viewDidLoad()
        invoiceOrg = LTLCVM(observer: self)
        self.registerCell()
        self.setupBillingTable()
        self.InvoiceUIchanges()
        signatureTF.textField.isUserInteractionEnabled = false
        switch source {
        case .invoice(let id):
            invoiceOrg?.getInvoiceDetail(invoiceID: id)
        case .order(let id):
            invoiceOrg?.getOrderDetail(orderId: id)
        case .none:
            break
        }
    }

    func registerCell() {
        self.invoiceCV.delegate = self
        self.invoiceCV.dataSource = self
        self.invoiceCV.register(UINib(nibName: "UploadImagesCVCell", bundle: nil),forCellWithReuseIdentifier:"UploadImagesCVCell")
    }

    func setupBillingTable() {
        self.billingTableView.delegate = self
        self.billingTableView.dataSource = self
        self.billingTableView.rowHeight = UITableView.automaticDimension
        self.billingTableView.estimatedRowHeight = 120
        self.billingTableView.register(UINib(nibName: "BillingItemTVC", bundle: nil), forCellReuseIdentifier: "BillingItemTVC")
        // Grows the table with its content so the whole page scrolls as one.
        billingContentSizeObservation = billingTableView.observe(
            \.contentSize,
            options: [.new]
        ) { [weak self] _, change in
            guard let self, let newSize = change.newValue else { return }
            DispatchQueue.main.async {
                self.billingTableHeightConstraint.constant = newSize.height
            }
        }
    }

    /// The Billing section only makes sense once there are line items to list.
    func reloadBilling() {
        self.billingTableView.reloadData()
        self.billingSectionView.isHidden = billingItems.isEmpty
    }

    func InvoiceUIchanges(){
        switch source {
        case .invoice:
            self.titlelabel.text = "Invoice"
            self.iUnderstandLabelView.isHidden = true
            self.signatureOutsideView.isHidden = true
            self.changeOrderView.isHidden = true
            self.totalCostView.isHidden = true
            self.shareView.isHidden = true
            self.amountView.isHidden = false
            self.jobDetailsHeaderView.isHidden = false
            self.billingSectionView.isHidden = billingItems.isEmpty
            self.summaryNotesHeaderView.isHidden = false
        default:
            self.titlelabel.text = "Change Orders"
            self.iUnderstandLabelView.isHidden = false
            self.signatureOutsideView.isHidden = false
            self.inRelationView.isHidden = true
            self.shareView.isHidden = true
            self.amountView.isHidden = true
            self.jobDetailsHeaderView.isHidden = false
            self.billingSectionView.isHidden = billingItems.isEmpty
            self.summaryNotesHeaderView.isHidden = false
        }
        self.setSectionSpacing()
    }

    /// Tightens the gap between a section heading and the first field below it,
    /// the stack's default 20pt spacing stays between the fields themselves.
    func setSectionSpacing(){
        fieldsStackView.setCustomSpacing(10, after: jobDetailsHeaderView)
        fieldsStackView.setCustomSpacing(10, after: summaryNotesHeaderView)
    }
    
    func textActionField(){
        notesTF.configureDropdown(full: true) {
            let vc = NoteVC()
            vc.note = self.notesTF.text
            vc.titleTxt = "Note"
            vc.noteTextField = { text in
                self.notesTF.text = text
            }
            self.presentSheet(vc)
        }
    }
    
    
    //MARK: -ACTIONS-
    @IBAction func backBtnAction(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func payBtnAction(_ sender: UIButton) {
        // Mark as Paid functionality disabled
//        let vc = PaymentMethodVC()
//        switch source {
//        case .invoice:
//            let param = ChargeCustomerParam(amount: invoiceOrg?.invoiceDetail?.amount ?? "", object_type: "invoice", object_id: invoiceOrg?.invoiceDetail?.id ?? 0)
//            invoiceOrg?.proceedPay(param: param)
//        case .order:
////            vc.paymentType = "order"
////            vc.payAmount = invoiceOrg?.orderDetail?.total_price ?? ""
////            vc.paymentId = String(invoiceOrg?.orderDetail?.id ?? Int())
//            let param = ChargeCustomerParam(amount: invoiceOrg?.orderDetail?.total_price ?? "", object_type: "order", object_id: invoiceOrg?.orderDetail?.id ?? 0)
//            invoiceOrg?.proceedPay(param: param)
//        case .none:
//            break
//        }
    }
    
    @IBAction func signatureBtnAction(_ sender: UIButton) {
        let vc = SignaturePopUpVC()
        vc.modalTransitionStyle = .crossDissolve
        vc.modalPresentationStyle = .overFullScreen
        vc.onSignatureDone = { [self] image in
            self.signatureTF.setRightImage(image: image)
        }
        vc.delegate = self
        if case .order(let id) = source { vc.orderID = id }
        self.present(vc, animated: true)
    }
    
}
extension InvoicesAnswerVC: SignatureDataDelegate {
    func getIDData(data: String) {
        guard case .order(let id) = source else { return }
        invoiceOrg?.getOrderDetail(orderId: id)
    }
    
    func getSignatureData(signatureData: AuthData?) {
        
    }
}

extension InvoicesAnswerVC:LTLCProtocol{
    func success() {
        nameTF.text = "\(invoiceOrg?.invoiceDetail?.contact?.first_name ?? "") \(invoiceOrg?.invoiceDetail?.contact?.last_name ?? "")"
        phoneTF.text = "\(invoiceOrg?.invoiceDetail?.contact?.country_code ?? "")\(invoiceOrg?.invoiceDetail?.contact?.contact_number ?? "")"
        companyTF.text = invoiceOrg?.invoiceDetail?.company_name ?? ""
        addressTF.text = invoiceOrg?.invoiceDetail?.address ?? ""
        jobNameTF.text = invoiceOrg?.invoiceDetail?.job_name ?? ""
        inrelationshipContractTF.text = invoiceOrg?.invoiceDetail?.contract_id ?? ""
        amountTF.text = invoiceOrg?.invoiceDetail?.amount ?? ""
        notesTF.text = invoiceOrg?.invoiceDetail?.notes ?? ""
        let signature = invoiceOrg?.invoiceDetail?.signature
        if signature != nil {
            signatureBtn.isUserInteractionEnabled = false
            signatureTF.isUserInteractionEnabled = false
            if let urlString = invoiceOrg?.invoiceDetail?.signature?.file_url,
               let url = URL(string: urlString) {
                signatureTF.setRightImage( from: url,placeholder: UIImage(named: "signatureIcon") )
            }
        }else{
            signatureBtn.isUserInteractionEnabled = true
            signatureTF.isUserInteractionEnabled = true
        }
        if invoiceOrg?.invoiceDetail?.files?.count ?? 0 > 0{
            self.invoiceCollectionHeightConstraint.constant = 160
            self.invoiceCV.isHidden = false
        }else{
            self.invoiceCollectionHeightConstraint.constant = 0
            self.invoiceCV.isHidden = true
        }
        // Mark as Paid functionality disabled
//        if invoiceOrg?.invoiceDetail?.is_paid ?? Int() == 0 {
//            self.btnPay.isHidden = false
//        }else{
//            self.btnPay.isHidden = true
//        }
        invoiceCV.reloadData()
        billingItems = invoiceOrg?.invoiceDetail?.billings ?? []
        reloadBilling()
        textActionField()
    }

    func getProfileData() {}
    func appleLoginSuccess() {}
    func googleLoginSuccess() {}
    func getContractData() {}
    func getSignature() {
        switch source {
        case .invoice(let id):
            invoiceOrg?.getInvoiceDetail(invoiceID: id)
        case .order(let id):
            invoiceOrg?.getOrderDetail(orderId: id)
        case .none:
            break
        }
    }
    func getContractDetailData(){
        nameTF.text = "\(invoiceOrg?.orderDetail?.contact?.first_name ?? "") \(invoiceOrg?.orderDetail?.contact?.last_name ?? "")"
        phoneTF.text = "\(invoiceOrg?.orderDetail?.contact?.country_code ?? "")\(invoiceOrg?.orderDetail?.contact?.contact_number ?? "")" 
        companyTF.text = invoiceOrg?.orderDetail?.company_name ?? ""
        addressTF.text = invoiceOrg?.orderDetail?.address ?? ""
        jobNameTF.text = invoiceOrg?.orderDetail?.job_name ?? ""
        chnageOrderTF.text = invoiceOrg?.orderDetail?.order_id ?? ""
        totalNewCostTF.text = invoiceOrg?.orderDetail?.total_price ?? ""
        notesTF.text = invoiceOrg?.orderDetail?.notes ?? ""
      
        let signature = invoiceOrg?.orderDetail?.signature
        if signature != nil {
            signatureBtn.isUserInteractionEnabled = false
            signatureTF.isUserInteractionEnabled = false
            if let urlString = invoiceOrg?.orderDetail?.signature?.file_url,
               let url = URL(string: urlString) {
                signatureTF.setRightImage( from: url,placeholder: UIImage(named: "signatureIcon") )
            }
        } else {
            signatureBtn.isUserInteractionEnabled = true
            signatureTF.isUserInteractionEnabled = true
        }
        if invoiceOrg?.orderDetail?.files?.count ?? 0 > 0{
            self.invoiceCollectionHeightConstraint.constant = 160
            self.invoiceCV.isHidden = false
        }else{
            self.invoiceCollectionHeightConstraint.constant = 0
            self.invoiceCV.isHidden = true
        }
        invoiceCV.reloadData()
        // Mark as Paid functionality disabled
//        if invoiceOrg?.orderDetail?.payment_status ?? Int() != 1 {
//            self.btnPay.isHidden = false
//        }else{
//            self.btnPay.isHidden = true
//        }
        billingItems = invoiceOrg?.orderDetail?.billings ?? []
        reloadBilling()
        textActionField()
    }
    func failed(error: String){}
}

//MARK: - UITableViewDelegate, UITableViewDataSource
extension InvoicesAnswerVC:UITableViewDelegate, UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return billingItems.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "BillingItemTVC", for: indexPath) as! BillingItemTVC
        let isInvoice: Bool
        switch source {
        case .invoice: isInvoice = true
        default: isInvoice = false
        }
        cell.setData(data: billingItems[indexPath.row], isInvoice: isInvoice)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let vc = BillingDetailVC()
        vc.billing = billingItems[indexPath.row]
        if case .invoice = source { vc.isInvoice = true }
        // Own panel rather than a system sheet, which floats inset on newer iOS.
        // Presented unanimated, the panel runs its own slide up on appear.
        vc.modalPresentationStyle = .overFullScreen
        self.present(vc, animated: false)
    }
}

//MARK: - UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout
extension InvoicesAnswerVC:UICollectionViewDelegate, UICollectionViewDelegateFlowLayout, UICollectionViewDataSource {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        switch source {
        case .invoice:
            return invoiceOrg?.invoiceDetail?.files?.count ?? 0
        case .order:
            return invoiceOrg?.orderDetail?.files?.count ?? 0
        case .none:
            return 0
        }
    }
 
    func collectionView(_ collectionView: UICollectionView,cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "UploadImagesCVCell",for: indexPath) as!UploadImagesCVCell
        switch source {
        case .invoice:
            cell.addPhotoImage.contentMode = .scaleAspectFill
            let fileData = invoiceOrg?.invoiceDetail?.files?[indexPath.item]
            let fileUrl = fileData?.file_url ?? ""
            if fileUrl.lowercased().hasSuffix(".pdf") {
                cell.addPhotoImage.image = UIImage(named: "pdf")
                cell.addPhotoImage.contentMode = .scaleAspectFit
            } else {
                let profileStr = fileUrl.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                let url = URL(string: profileStr)
                cell.addPhotoImage.sd_setImage(with: url, placeholderImage: UIImage(named: "placeholder"))
                cell.addPhotoImage.contentMode = .scaleAspectFill
            }
        case .order:
            cell.addPhotoImage.contentMode = .scaleAspectFill
            let fileData = invoiceOrg?.orderDetail?.files?[indexPath.item]
            let fileUrl = fileData?.file_url ?? ""
            if fileUrl.lowercased().hasSuffix(".pdf") {
                cell.addPhotoImage.image = UIImage(named: "pdf")
                cell.addPhotoImage.contentMode = .scaleAspectFit
            } else {
                let profileStr = fileUrl.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                let url = URL(string: profileStr)
                cell.addPhotoImage.sd_setImage(with: url, placeholderImage: UIImage(named: "placeholder"))
                cell.addPhotoImage.contentMode = .scaleAspectFill
            }
        case .none:
            break
        }

        
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView,layout collectionViewLayout: UICollectionViewLayout,sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: 110, height: 160)
    }
}
