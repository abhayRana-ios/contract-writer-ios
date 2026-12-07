//
//  InvoicesTVCell.swift
//  LTLC
//
//  Created by Dharmani Apps on 11/12/25.
//

import UIKit

class InvoicesTVCell: UITableViewCell {
    
    @IBOutlet weak var serialNumberLbl: UILabel!
    @IBOutlet weak var totalAmountLbl: UILabel!
    @IBOutlet weak var statusLbl: UILabel!
    @IBOutlet weak var payBtn: UIButton!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        
    }
    
    @IBAction func payBtnAction(_ sender: UIButton) {
        
    }
    
}
