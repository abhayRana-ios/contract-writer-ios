//
//  ContractTVC.swift
//  LTLC
//
//  Created by Dharmani Apps on 09/12/25.
//

import UIKit

protocol ContractTVCDelegate: AnyObject {
    func didTapInvoiceDetail(id: Int)
}

class ContractTVC: UITableViewCell {

    @IBOutlet weak var invoiceDetailBtn: UIButton!
    @IBOutlet weak var enduserlbl: UILabel!
    @IBOutlet weak var btnPay: UIButton!
    @IBOutlet weak var threeinvoicesLbl: UILabel!
    @IBOutlet weak var invoicesStackView: UIStackView!
    @IBOutlet weak var uniqueCodeLbl: UILabel!
    @IBOutlet weak var totalAmountLbl: UILabel!
    @IBOutlet weak var includesChangeOrderLbl: UILabel!
    @IBOutlet weak var paymentStatuslbl: UILabel!
    @IBOutlet weak var dateLbl: UILabel!
    @IBOutlet weak var nameLbl: UILabel!
    @IBOutlet weak var phoneNumberLbl: UILabel!
    
    weak var delegate: ContractTVCDelegate?
    var contractOrEstimateId: Int?
    
    override func awakeFromNib() {
        super.awakeFromNib()
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }
    
    func contractDataUpdate(data:getAllUserContractOrEstimateData?,index:IndexPath){
        contractOrEstimateId = data?.id
        enduserlbl.text = data?.client_user_type ?? ""
        uniqueCodeLbl.text = "#\(data?.unique_code ?? "")"
        let baseAmount = Double(data?.total_amount ?? "") ?? 0
        let ordersAmount = Double(data?.orders_total ?? "") ?? 0
        totalAmountLbl.text = "$\(String(format: "%.2f", baseAmount + ordersAmount))"
        paymentStatuslbl.text = data?.payment_status
        if data?.payment_status == "Pending" {
            paymentStatuslbl.textColor = #colorLiteral(red: 0.9882352948, green: 0.5254902244, blue: 0.0941176489, alpha: 1)
        } else if data?.payment_status == "Paid" {
            paymentStatuslbl.textColor = #colorLiteral(red: 0.09803921569, green: 0.4274509804, blue: 0.2431372549, alpha: 1)
        } else {
            paymentStatuslbl.textColor = .darkGray
        }
        // Mark as Paid functionality disabled
//        if data?.payment_status == "Pending"{
//            btnPay.isHidden = false
//        }else if data?.payment_status == "Paid"{
//            btnPay.isHidden = true
//        }else{
//            btnPay.isHidden = false
//        }
        let invoiceCount = data?.invoice_count ?? 0
        threeinvoicesLbl.text = invoiceCount == 1 || invoiceCount == 0  ? "\(invoiceCount) Invoice" : "\(invoiceCount) Invoices"
        
        if data?.invoice_count == 0{
            threeinvoicesLbl.isHidden = true
            invoiceDetailBtn.isHidden = true
        }else{
            threeinvoicesLbl.isHidden = false
            invoiceDetailBtn.isHidden = false
        }
        enduserlbl.text = data?.estimate_type
        dateLbl.text = data?.estimate_date ?? ""
        nameLbl.text = data?.name
        if let phoneNumber = data?.phone_number {
            phoneNumberLbl.text = "Phone Number:\(phoneNumber)"
        } else {
            phoneNumberLbl.text = ""
        }
        if let orderCount = data?.order_count, orderCount > 0 {
            includesChangeOrderLbl.text = "Includes change order"
            includesChangeOrderLbl.isHidden = false
        } else {
            includesChangeOrderLbl.text = nil
            includesChangeOrderLbl.isHidden = true
        }
    }
    
    func invoiceData(data:InvoiceListData?){
        threeinvoicesLbl.isHidden = true
        invoiceDetailBtn.isHidden = true

        if data?.payment_status == "Pending"{
            paymentStatuslbl.textColor = #colorLiteral(red: 0.9882352948, green: 0.5254902244, blue: 0.0941176489, alpha: 1)
        }else if data?.payment_status == "Paid"{
            paymentStatuslbl.textColor = #colorLiteral(red: 0.09803921569, green: 0.4274509804, blue: 0.2431372549, alpha: 1)
        }else{
            paymentStatuslbl.textColor = .darkGray
        }
        // Mark as Paid functionality disabled
//        if data?.payment_status == "Pending"{
//            btnPay.isHidden = false
//        }else if data?.payment_status == "Paid"{
//            btnPay.isHidden = true
//        }else{
//            btnPay.isHidden = false
//        }

        uniqueCodeLbl.text = "#\(data?.contract_id ?? "")"
        paymentStatuslbl.text = data?.payment_status ?? ""
        enduserlbl.text = data?.client_user_type ?? ""
        nameLbl.text =  data?.client_name ?? ""
        dateLbl.text = data?.date ?? ""
        if data?.phone_number?.count ?? 0 > 0{
            phoneNumberLbl.text = "Phone Number: \(data?.phone_number ?? "") "
        }else{
            phoneNumberLbl.text = ""
        }
        totalAmountLbl.text = "$ " + (data?.total_amount ?? "")
    }
    
    
    @IBAction func invoiceDetailBtnAction(_ sender: UIButton) {
        if let id = contractOrEstimateId {
            delegate?.didTapInvoiceDetail(id: id)
        }
    }
    
    
}
