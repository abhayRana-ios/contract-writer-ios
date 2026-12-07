//
//  NoteVC.swift
//  ContractWriterUser
//
//  Created by Dharmani Apps on 28/05/26.
//

import UIKit

class NoteVC: UIViewController {
    
    @IBOutlet weak var doneBtn: UIButton!
    @IBOutlet weak var noteTxtVw: UITextView!
    @IBOutlet weak var titleLbl: UILabel!
    
    var note:String?
    var titleTxt:String?
    var noteTextField:((String)->())?

    override func viewDidLoad() {
        super.viewDidLoad()
        noteTxtVw.isUserInteractionEnabled = false
        titleLbl.text = titleTxt
        noteTxtVw.text = note
    }
    
    @IBAction func doneBtnAction(_ sender: UIButton) {
        dismiss(animated: true){ [self] in
            noteTextField?(noteTxtVw.text ?? "")
        }
    }
    
}
