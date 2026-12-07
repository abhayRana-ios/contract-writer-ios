//
//  BillingItemTVC.swift
//  ContractWriterUser
//
//  Created by Dev Dharmaniapps on 04/11/26.
//

import UIKit

class BillingItemTVC: UITableViewCell {

    @IBOutlet weak var cardView: UIView!
    @IBOutlet weak var titleLbl: UILabel!
    @IBOutlet weak var qtyLbl: UILabel!
    @IBOutlet weak var totalLbl: UILabel!

    func setData(data: BillingItem?, isInvoice: Bool = false) {
        if isInvoice {
            // Invoice billing rows only need Title, Description, Total.
            titleLbl.text = data?.title ?? data?.description ?? ""
            qtyLbl.text = data?.description ?? ""
            totalLbl.text = "Total: \(data?.totalText ?? "$0")"
        } else {
            titleLbl.text = data?.title ?? data?.description ?? ""
            qtyLbl.text = "QTY: \(data?.quantityText ?? "0") X Unit: \(data?.unitPriceText ?? "$0")"
            let unit = data?.unit ?? ""
            if unit.isEmpty {
                totalLbl.text = "Total: \(data?.totalText ?? "$0")"
            } else {
                totalLbl.text = "Total: \(data?.totalText ?? "$0") (\(unit))"
            }
        }
    }
}
