//
//  PaymentMethodTableCell.swift
//  ContractWriterUser
//
//  Created by Dharmani Apps on 03/02/26.
//

import UIKit

class PaymentMethodTableCell: UITableViewCell {

    @IBOutlet weak var cardImg: UIImageView!
    @IBOutlet weak var expireLbl: UILabel!
    @IBOutlet weak var cardNumberLbl: UILabel!
    @IBOutlet weak var chkUnchk: UIImageView!
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }
    
    func invoiceData(data:cardArrData?){
        let lastFour = data?.card_last_four ?? ""
        let displayText = "XXXX XXXX XXXX \(lastFour)"
        self.cardNumberLbl.text = displayText
        self.expireLbl.text = formatCardExpiry(data?.card_exp ?? "")


    }
    
    func formatCardExpiry(_ exp: String) -> String {
        guard exp.count == 6 else { return "Expires --/--" }

        let month = exp.prefix(2)        // "04"
        let year = exp.suffix(2)         // "28"

        return "Expires \(month)/\(year)"
    }

    
}
