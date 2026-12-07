//
//  HomeCellTableViewCell.swift
//  LTLC
//
//  Created by Dr.mac on 17/10/25.
//

import UIKit

class HomeCellTableViewCell: UITableViewCell {

    @IBOutlet weak var TextLabel: UILabel!
    @IBOutlet weak var imgVw: UIImageView!
    override func awakeFromNib() {
        super.awakeFromNib()
      
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }
    
}
