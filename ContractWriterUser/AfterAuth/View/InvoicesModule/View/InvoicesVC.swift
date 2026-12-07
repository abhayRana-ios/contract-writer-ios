//
//  InvoicesVC.swift
//  ContractWriterUser
//
//  Created by Dev Dharmaniapps on 18/12/25.
//

import UIKit
import IQKeyboardManagerSwift

class InvoicesVC: UIViewController {

    //MARK: -OUTLETS-
    @IBOutlet weak var invoicesTV: UITableView!
    @IBOutlet weak var searchTF: UITextField!
    @IBOutlet weak var searchView: UIView!
    @IBOutlet weak var searchViewBottom: NSLayoutConstraint!
    @IBOutlet weak var headerView: UIView!
    @IBOutlet weak var headerHeightConstraint: NSLayoutConstraint!
    @IBOutlet weak var nodatafound: UILabel!
    
    var keyboard: KeyboardVM?
    var defaultBottomConstant: CGFloat = 0
    var invoiceOrg:LTLCVM?
    var searchTimer: Timer?

    override func viewDidLoad() {
        super.viewDidLoad()
        nodatafound.isHidden = true
        searchTF.delegate = self
        searchTF.returnKeyType = .search
        invoiceOrg = LTLCVM(observer: self)
        invoiceOrg?.getInvoiceListing(search: searchTF.text ?? "")
        self.registerCell()
        self.configureUI()
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        IQKeyboardManager.shared.isEnabled = false
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        searchTimer?.invalidate()
        searchTimer = nil
        IQKeyboardManager.shared.isEnabled = true
    }

    func registerCell(){
        self.invoicesTV.delegate = self
        self.invoicesTV.dataSource = self
        self.invoicesTV.register(UINib(nibName: "ContractTVC", bundle: nil), forCellReuseIdentifier: "ContractTVC")
    }
    
    func configureUI() {
        keyboard = KeyboardVM()
        keyboard?.setKeyboardNotification(self)
        defaultBottomConstant = searchViewBottom.constant
        updateUI(isSearch: false)
    }

    func updateUI(isSearch: Bool) {
        searchView.isHidden = !isSearch
        headerView.isHidden = isSearch
        headerHeightConstraint.constant = isSearch ? 0 : 50
    }

    @IBAction func backBtnAction(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func searchBtnAction(_ sender: UIButton) {
        updateUI(isSearch: true)
        searchTF.becomeFirstResponder()
    }
    
    @IBAction func crossBtnAction(_ sender: UIButton) {
        self.searchTF.text = ""
        view.endEditing(true)
        searchViewBottom.constant = defaultBottomConstant
        updateUI(isSearch: false)
        view.layoutIfNeeded()
    }
    
}

extension InvoicesVC:LTLCProtocol{
    func success() {
        if invoiceOrg?.invoiceList?.count ?? 0 > 0{
            nodatafound.isHidden = true
            invoicesTV.isHidden = false
        }else{
            nodatafound.isHidden = false
            invoicesTV.isHidden = true
        }
        invoicesTV.reloadData()
    }
    func getProfileData() {}
    func appleLoginSuccess() {}
    func googleLoginSuccess() {}
    func getContractData() {}
    func getSignature() {
        invoiceOrg?.getInvoiceListing(search: searchTF.text ?? "")
    }
    func getContractDetailData() {}
    func failed(error: String) {}
}

extension InvoicesVC: UITableViewDelegate, UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return invoiceOrg?.invoiceList?.count ?? 0
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "ContractTVC", for: indexPath) as! ContractTVC
        cell.invoicesStackView.isHidden = false
        cell.invoiceData(data: invoiceOrg?.invoiceList?[indexPath.row])
        // Mark as Paid functionality disabled
//        cell.btnPay.tag = indexPath.row
//        cell.btnPay.addTarget(self, action: #selector(payyBtn(_:)), for: .touchUpInside)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let vc = InvoicesAnswerVC()
        vc.source = .invoice(id: "\(invoiceOrg?.invoiceList?[indexPath.row].id ?? 0)")
        self.navigationController?.pushViewController(vc, animated: true)
    }

    // Mark as Paid functionality disabled
//    @objc func payyBtn(_ sender: UIButton) {
//        let index = sender.tag
//        let invoice = invoiceOrg?.invoiceList?[index]
//        #if DEBUG
//        print("Pay tapped for invoice:", invoice?.id ?? 0)
//        #endif
//
////        let vc = PaymentMethodVC()
////        vc.paymentId = String(invoice?.id ?? Int())
////        vc.payAmount = invoice?.total_amount ?? ""
////        vc.paymentType = "invoice"
////        self.navigationController?.pushViewController(vc, animated: true)
//        let param = ChargeCustomerParam(amount: invoice?.total_amount ?? "", object_type: "invoice", object_id: invoice?.id)
//        invoiceOrg?.proceedPay(param: param)
//    }

}


//MARK: - Keyboard Handling
extension InvoicesVC: KeyboardVMObserver {
    func keyboard(didChange height: CGFloat,duration: Double,animation: UIView.AnimationOptions) {
        if height == 0 {
            searchView.isHidden = true
            headerView.isHidden = false
            searchTF.text = ""
            headerHeightConstraint.constant = 50
            searchViewBottom.constant = defaultBottomConstant
            UIView.animate(withDuration: duration) {
                self.view.layoutIfNeeded()
            }
            return
        }
        guard searchTF.isFirstResponder else { return }
        let keyboardFrame = view.convert(keyboard?.lastKeyboardFrame ?? .zero, from: nil)
        searchViewBottom.constant = max(view.bounds.maxY - keyboardFrame.minY + 10, 10)
        UIView.animate(withDuration: duration) {
            self.view.layoutIfNeeded()
        }
    }

}
extension InvoicesVC:UITextFieldDelegate{
    
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        let currentText = textField.text ?? ""
        guard let stringRange = Range(range, in: currentText) else { return true }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: string)
        searchTimer?.invalidate()
        searchTimer = Timer.scheduledTimer(withTimeInterval: 0.6, repeats: false) { [weak self] _ in
            self?.invoiceOrg?.getInvoiceListing(search: updatedText)
        }
        return true
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        searchTimer?.invalidate()
        callSearchAPI()
        textField.returnKeyType = .search
        textField.resignFirstResponder() // Dismiss keyboard
        return true
    }
    func callSearchAPI() {
        let searchText = searchTF.text ?? ""
        self.invoiceOrg?.getInvoiceListing(search: searchText)
    }
}
