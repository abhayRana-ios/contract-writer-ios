//
//  ContractEstimateVC.swift
//  LTLC
//
//  Created by Dharmani Apps on 08/12/25.
//

import UIKit
import IQKeyboardManagerSwift

class ContractEstimateVC: UIViewController{
    
    
    
    @IBOutlet weak var tableViewContract: UITableView!
    @IBOutlet weak var searchView: UIView!
    @IBOutlet weak var searchTF: UITextField!
    @IBOutlet weak var btnCross: UIButton!
    @IBOutlet weak var searchViewBottom: NSLayoutConstraint!
    @IBOutlet weak var headerView: UIView!
    @IBOutlet weak var headerHeightConstraint: NSLayoutConstraint!
    @IBOutlet weak var noDataLbl: UILabel!
    
    var keyboard: KeyboardVM?
    var defaultBottomConstant: CGFloat = 0
    var viewModel: LTLCVM?
    var param = LTLCParam()
    var searchTimer: Timer?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.registerCell()
        self.configureUI()
        self.viewModel = LTLCVM(observer: self)
        self.searchTF.delegate = self
        searchTF.returnKeyType = .search
    }
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel?.getAllUserContractOrEstimateAPI(search: searchTF.text ?? "", showLoader: true)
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
        self.tableViewContract.delegate = self
        self.tableViewContract.dataSource = self
        self.tableViewContract.register(UINib(nibName: "ContractTVC", bundle: nil), forCellReuseIdentifier: "ContractTVC")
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
    
    //MARK: -ACTIONS-
    @IBAction func btnCrossAction(_ sender: Any) {
        searchTF.text = ""
        view.endEditing(true)
        searchViewBottom.constant = defaultBottomConstant
        updateUI(isSearch: false)
        view.layoutIfNeeded()
    }
    
    @IBAction func btnSearchAction(_ sender: Any) {
        updateUI(isSearch: true)
        searchTF.becomeFirstResponder()
    }
    
    @IBAction func btnBackAction(_ sender: Any) {
        self.navigationController?.popViewController(animated: true)
    }
    
}

extension ContractEstimateVC: UITableViewDelegate, UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel?.contractOrEstimateList.count ?? 0
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "ContractTVC", for: indexPath) as! ContractTVC
        cell.delegate = self
        let data = viewModel?.contractOrEstimateList[indexPath.row]
        cell.contractDataUpdate(data: data, index: indexPath)
        // Mark as Paid functionality disabled
//        cell.btnPay.tag = indexPath.row
//        cell.btnPay.addTarget(self, action: #selector(payyBtn(_:)), for: .touchUpInside)
        return cell
    }

    // Mark as Paid functionality disabled
//    @objc func payyBtn(_ sender: UIButton) {
//        let index = sender.tag
//        let invoice = viewModel?.contractOrEstimateList[index]
//        #if DEBUG
//        print("Pay tapped:", invoice?.id ?? 0)
//        #endif
//
////        let vc = PaymentMethodVC()
////        vc.paymentId = String(invoice?.id ?? Int())
////        vc.payAmount = invoice?.total_amount ?? ""
////        vc.paymentType = "estimate"
////        self.navigationController?.pushViewController(vc, animated: true)
//        let param = ChargeCustomerParam(amount: invoice?.total_amount ?? "", object_type: "estimate", object_id: invoice?.id)
//        viewModel?.proceedPay(param: param)
//
//    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let Id = viewModel?.contractOrEstimateList[indexPath.row].id else { return }
        let vc = NewEstimateVC()
        vc.contractOrEstimateId = Id
        self.navigationController?.pushViewController(vc, animated: true)
    }
}

extension ContractEstimateVC: ContractTVCDelegate {
    func didTapInvoiceDetail(id: Int) {
        let vc = InvoiceDetailPopUpVC()
        vc.contractOrEstimateId = id
        vc.delegate = self
        self.presentPopup(vc)
    }
}

//MARK: - Keyboard Handling-
extension ContractEstimateVC: KeyboardVMObserver {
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

extension ContractEstimateVC: UITextFieldDelegate {
    func textField(_ textField: UITextField,shouldChangeCharactersIn range: NSRange,replacementString string: String) -> Bool {
        let currentText = textField.text ?? ""
        guard let range = Range(range, in: currentText) else { return true }
        let updatedText = currentText.replacingCharacters(in: range, with: string)
        searchTimer?.invalidate()
        searchTimer = Timer.scheduledTimer(withTimeInterval: 0.6, repeats: false) { [weak self] _ in
            self?.viewModel?.getAllUserContractOrEstimateAPI(search: updatedText, showLoader: false)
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
    
    func textFieldDidEndEditing(_ textField: UITextField) {
        textField.resignFirstResponder()
    }
    func callSearchAPI() {
        let searchText = searchTF.text ?? ""
        self.viewModel?.getAllUserContractOrEstimateAPI(search: searchText, showLoader: false)
    }
}

extension ContractEstimateVC: LTLCProtocol {
    func getSignature() {
        viewModel?.getAllUserContractOrEstimateAPI(search: searchTF.text ?? "", showLoader: false)
    }
    func getContractDetailData() {}
    func success() {
        dismiss(animated: true)
    }
    func getProfileData() {}
    func appleLoginSuccess() {}
    func googleLoginSuccess() {}
    func getContractData() {
        let count = viewModel?.contractOrEstimateList.count ?? 0
        if count == 0 {
            noDataLbl.isHidden = false
            tableViewContract.isHidden = true
            noDataLbl.text = "No data found"
        } else {
            noDataLbl.isHidden = true
            tableViewContract.isHidden = false
        }
        self.tableViewContract.reloadData()
    }
    func failed(error: String) { }
}

extension ContractEstimateVC:InvoiceDetailDelegate{
    
    func didTapPay(amount: String, id: String) {
//        let vc = PaymentMethodVC()
//        vc.payAmount = amount
//        vc.paymentId = id
//        vc.paymentType = "invoice"
//        navigationController?.pushViewController(vc, animated: true)
    }
}
