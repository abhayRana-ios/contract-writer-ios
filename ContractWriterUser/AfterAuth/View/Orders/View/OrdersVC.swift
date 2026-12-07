//
//  OrdersVC.swift
//  ContractWriterUser
//
//  Created by Dev Dharmaniapps on 18/12/25.
//

import UIKit
import IQKeyboardManagerSwift

class OrdersVC: UIViewController {

    @IBOutlet weak var ordersTV: UITableView!
    @IBOutlet weak var headersView: UIView!
    @IBOutlet weak var headerHeightConstraint: NSLayoutConstraint!
    @IBOutlet weak var searchView: UIView!
    @IBOutlet weak var searchTF: UITextField!
    @IBOutlet weak var searchViewBottom: NSLayoutConstraint!
    @IBOutlet weak var nodatafound: UILabel!
    
    var keyboard: KeyboardVM?
    var defaultBottomConstant: CGFloat = 0
    var orderOrg:LTLCVM?
    var searchTimer: Timer?

    override func viewDidLoad() {
        super.viewDidLoad()
        nodatafound.isHidden = true
        searchTF.delegate = self
        searchTF.returnKeyType = .search
        orderOrg = LTLCVM(observer: self)
        orderOrg?.getOrderListing(search: searchTF.text ?? "")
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
        ordersTV.delegate = self
        ordersTV.dataSource = self
        ordersTV.register(UINib(nibName: "OrdersTVC", bundle: nil), forCellReuseIdentifier: "OrdersTVC")
    }
    
    func configureUI() {
        keyboard = KeyboardVM()
        keyboard?.setKeyboardNotification(self)
        defaultBottomConstant = searchViewBottom.constant
        updateUI(isSearch: false)
    }

    func updateUI(isSearch: Bool) {
        searchView.isHidden = !isSearch
        headersView.isHidden = isSearch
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
extension OrdersVC:LTLCProtocol{
    func success() {
        if orderOrg?.orderList?.count ?? 0 > 0{
            nodatafound.isHidden = true
            ordersTV.isHidden = false
        }else{
            nodatafound.isHidden = false
            ordersTV.isHidden = true
        }
        ordersTV.reloadData()
    }
    func getProfileData() {}
    func appleLoginSuccess() {}
    func googleLoginSuccess() {}
    func getContractData() {}
    func getSignature() {
        orderOrg?.getOrderListing(search: searchTF.text ?? "")
    }
    func getContractDetailData() {}
    func failed(error: String) {}
}

extension OrdersVC: UITableViewDelegate, UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return orderOrg?.orderList?.count ?? 0
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "OrdersTVC", for: indexPath) as! OrdersTVC
        cell.orderData(data: orderOrg?.orderList?[indexPath.row])
        // Mark as Paid functionality disabled
//        cell.payBtn.tag = indexPath.row
//        cell.payBtn.addTarget(self, action: #selector(payyBtn(_:)), for: .touchUpInside)
        return cell
    }

    // Mark as Paid functionality disabled
//    @objc func payyBtn(_ sender: UIButton) {
//        let index = sender.tag
//        let invoice = orderOrg?.orderList?[index]
//        #if DEBUG
//        print("Pay tapped for Order:", invoice?.id ?? 0)
//        #endif
//
////        let vc = PaymentMethodVC()
////        vc.payAmount = invoice?.total_amount ?? ""
////        vc.paymentId = String(invoice?.id ?? Int())
////        vc.paymentType = "order"
////        self.navigationController?.pushViewController(vc, animated: true)
//
//        let param = ChargeCustomerParam(amount: invoice?.total_amount ?? "", object_type: "order", object_id: invoice?.id)
//        orderOrg?.proceedPay(param: param)
//
//    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let vc = InvoicesAnswerVC()
        vc.source = .order(id: "\(orderOrg?.orderList?[indexPath.row].id ?? 0)")
        self.navigationController?.pushViewController(vc, animated: true)
    }
}

//MARK: - Keyboard Handling-
extension OrdersVC: KeyboardVMObserver {
    func keyboard(didChange height: CGFloat,duration: Double,animation: UIView.AnimationOptions) {
        if height == 0 {
            searchView.isHidden = true
            headersView.isHidden = false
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
extension OrdersVC:UITextFieldDelegate{
    
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        let currentText = textField.text ?? ""
        guard let stringRange = Range(range, in: currentText) else { return true }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: string)
        searchTimer?.invalidate()
        searchTimer = Timer.scheduledTimer(withTimeInterval: 0.6, repeats: false) { [weak self] _ in
            self?.orderOrg?.getOrderListing(search: updatedText)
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
        self.orderOrg?.getOrderListing(search: searchText)
    }
}
