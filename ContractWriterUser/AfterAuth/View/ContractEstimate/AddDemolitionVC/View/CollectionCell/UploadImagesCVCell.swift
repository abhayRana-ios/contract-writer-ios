//
//  UploadImagesCVCell.swift
//  Bored
//
//  Created by Dr.mac on 01/11/23.
//

import UIKit

class UploadImagesCVCell: UICollectionViewCell {

    @IBOutlet weak var addPhotoImage: UIImageView!
    
    var deleteButtonAction: (() -> Void)?
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Configure the cell
      
    }
    
}
