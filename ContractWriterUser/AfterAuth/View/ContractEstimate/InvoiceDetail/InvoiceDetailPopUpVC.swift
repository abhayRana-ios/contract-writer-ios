//
//  InvoiceDetailPopUpVC.swift
//  LTLC
//
//  Created by Dharmani Apps on 11/12/25.
//

import UIKit
protocol InvoiceDetailDelegate: AnyObject {
    func didTapPay(amount: String,id:String)
}
class InvoiceDetailPopUpVC: UIViewController {
    
    @IBOutlet var mainView: UIView!
    @IBOutlet weak var listTableView: UITableView!
    @IBOutlet weak var tblHeight: NSLayoutConstraint!
    @IBOutlet weak var uniqueCodeLbl: UILabel!
    @IBOutlet weak var nameLbl: UILabel!
    @IBOutlet weak var dateLbl: UILabel!
    @IBOutlet weak var phoneNumberLbl: UILabel!
    @IBOutlet weak var enduserLbl: UILabel!
    @IBOutlet weak var totalAmountLbl: UILabel!
    
    var contractOrEstimateId: Int?
    var viewModel: LTLCVM?
    weak var delegate: InvoiceDetailDelegate?

    override func viewDidLoad() {
        super.viewDidLoad()
        self.setTabelViewDelegates()
        self.panGesture()
        self.setViewModel()
        self.listTableView.addObserver(self, forKeyPath: "contentSize", options: .new, context: nil)
    }
    
    func panGesture(){
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        self.mainView.addGestureRecognizer(panGesture)
    }
    
    func setTabelViewDelegates(){
        self.listTableView.delegate = self
        self.listTableView.dataSource = self
        self.listTableView.register(UINib(nibName: "InvoicesTVCell", bundle: nil), forCellReuseIdentifier: "InvoicesTVCell")
    }
    
    func setViewModel(){
        self.viewModel = LTLCVM(observer: self)
        self.viewModel?.getAllUserContractInvoiceDetailAPI(id: self.contractOrEstimateId ?? 0)
    }
    
    func setUI(){
        let data = self.viewModel?.contractInvoiceDetailData
        self.uniqueCodeLbl.text = "#\(data?.unique_code ?? "")"
        self.nameLbl.text = data?.company_name
        self.dateLbl.text = data?.invoice_date
        self.enduserLbl.text = data?.estimate_type
        self.totalAmountLbl.text = "$\(data?.total_amount ?? "")"
        self.phoneNumberLbl.text = data?.phone_number
    }
    
    @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: self.view)
        if translation.y > 100 {
            self.dismiss(animated: true, completion: nil)
        }
    }
    
    //MARK: - Set Table height according to content -
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        if(keyPath == "contentSize"){
            if let newsize = change?[.newKey] as? CGSize {
                self.tblHeight.constant = newsize.height
            }
        }
    }
    
    deinit {
        listTableView?.removeObserver(self, forKeyPath: "contentSize")
    }

    //MARK: -ACTIONS-
    @IBAction func dismissViewAction(_ sender: UIButton) {
        self.dismiss(animated: true)
    }
    
}

extension InvoiceDetailPopUpVC : UITableViewDelegate, UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return self.viewModel?.contractInvoiceDetailData?.invoices?.count ?? 0
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "InvoicesTVCell", for: indexPath) as! InvoicesTVCell
        guard let invoice = viewModel?.contractInvoiceDetailData?.invoices?[indexPath.row] else {return cell}
        cell.serialNumberLbl.text = "\(invoice.invoice_no ?? indexPath.row + 1)"
        cell.totalAmountLbl.text = "$\(invoice.amount ?? "0")"
        let status = invoice.payment_status?.lowercased() ?? ""
        if status == "paid" {
            cell.statusLbl.text = "Paid"
            cell.statusLbl.textColor = #colorLiteral(red: 0, green: 0.5098039216, blue: 0.2117647059, alpha: 1)
        }else{
            cell.statusLbl.isHidden = true
        }
        // Mark as Paid functionality disabled
//        if status == "paid" {
//            cell.payBtn.isHidden = true
//        }else{
//            cell.payBtn.isHidden = !(invoice.is_pay_button ?? false)
//        }
//        cell.payBtn.tag = indexPath.row
//        cell.payBtn.addTarget(self, action: #selector(payyBtn(_:)), for: .touchUpInside)
        return cell
    }

    // Mark as Paid functionality disabled
//    @objc func payyBtn(_ sender: UIButton) {
//        let invoice = viewModel?.contractInvoiceDetailData?.invoices?[sender.tag]
////        delegate?.didTapPay(amount: invoice?.amount ?? "", id: String(invoice?.invoice_id ?? Int()))
//        let param = ChargeCustomerParam(amount: invoice?.amount, object_type: "invoice", object_id: Int(invoice?.invoice_id ?? 0))
//        print(param)
//        viewModel?.proceedDelePay(param: param)
//    }

}

extension InvoiceDetailPopUpVC: LTLCProtocol {
    func getSignature() {
        dismiss(animated: true)
    }
    
    func getContractDetailData() { }
    func success() {
        self.setUI()
        self.listTableView.reloadData()
    }
    func getProfileData() {}
    func appleLoginSuccess() {}
    func googleLoginSuccess() {}
    func getContractData() {}
    func failed(error: String) { }
}
