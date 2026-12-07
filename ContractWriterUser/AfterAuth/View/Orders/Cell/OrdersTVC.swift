//
//  OrdersTVC.swift
//  ContractWriterUser
//
//  Created by Dev Dharmaniapps on 18/12/25.
//

import UIKit

class OrdersTVC: UITableViewCell {

    @IBOutlet weak var payBtn: UIButton!
    @IBOutlet weak var paidLbl: UILabel!
    @IBOutlet weak var totalAmountLbl: UILabel!
    @IBOutlet weak var codeLbl: UILabel!
    @IBOutlet weak var nameLbl: UILabel!
    @IBOutlet weak var dateLBl: UILabel!
    @IBOutlet weak var companyNamelbl: UILabel!
    @IBOutlet weak var phoneNumberLbl: UILabel!
    @IBOutlet weak var lastView: UIView!
    
    override func awakeFromNib() {
        super.awakeFromNib()
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }
    
    func orderData(data:InvoiceListData?){
       
        let status = data?.payment_status?.lowercased() ?? ""
        switch status {
        case "pending":
            paidLbl.textColor = #colorLiteral(red: 0.9882352948, green: 0.5254902244, blue: 0.0941176489, alpha: 1)
        case "paid":
            paidLbl.textColor = #colorLiteral(red: 0.09803921569, green: 0.4274509804, blue: 0.2431372549, alpha: 1)
        default:
            paidLbl.textColor = .darkGray
        }
        codeLbl.text = "#\(data?.order_id ?? "")"
        nameLbl.text =  data?.client_name ?? ""
        paidLbl.text = data?.payment_status ?? ""
        companyNamelbl.text =  data?.organization_company_name ?? ""
        dateLBl.text = data?.order_date ?? ""
        if data?.client_contact_number?.count ?? 0 > 0{
            phoneNumberLbl.text = "Phone Number: \(data?.client_contact_number ?? "")"
        }else{
            phoneNumberLbl.text = ""
        }
        totalAmountLbl.text = "$ " + (data?.total_amount ?? "")
        // Mark as Paid functionality disabled
//        if data?.is_pay_button == true{
//            payBtn.isHidden = false
//        }else{
//            payBtn.isHidden = true
//        }
    }
    
}
