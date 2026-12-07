//
//  DeletePopUpVC.swift
//  AnimalRehab
//
//  Created by Dharmani Apps on 19/08/25.
//

import UIKit

enum DeletePopUpAction {
    case deleteAccount
    case logout
}

class DeletePopUpVC: UIViewController {

    //MARK: - @IBOutlet -
    @IBOutlet weak var lblTitle: UILabel!
    @IBOutlet weak var imgDelete: UIImageView!
    @IBOutlet weak var lblDescription: UILabel!

    var action: DeletePopUpAction = .logout
    var authVM:AuthVM?

    //MARK: - LifeCycle -
    override func viewDidLoad() {
        super.viewDidLoad()
        authVM = AuthVM(observer: self)
        if action == .deleteAccount {
            lblTitle.text = "Delete Account"
            lblDescription.text = "Are you sure you want to delete Account?"
            imgDelete.image = UIImage(named: "deleteIcon")
        } else {
            lblTitle.text = "Logout Account"
            lblDescription.text = "Are you sure you want to logout Account?"
            imgDelete.image = UIImage(named: "logoutIcon")
        }
    }
    
    //MARK: - @IBAction -
    @IBAction func btnYesAction(_ sender: Any) {
        if action == .deleteAccount {
            authVM?.deleteAccount()
        } else {
            authVM?.logoutApi()
        }
    }
    
    @IBAction func btnNoAction(_ sender: Any) {
        self.dismiss(animated: true)
    }
}
extension DeletePopUpVC :AuthProtocol{
    func success() {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let sceneDelegate = scene.delegate as? SceneDelegate else { return }
        let loginVC = LoginVC(nibName: "LoginVC", bundle: nil)
        let navigationController = UINavigationController(rootViewController: loginVC)
        sceneDelegate.window?.rootViewController = navigationController
        sceneDelegate.window?.makeKeyAndVisible()
    }
    
    func getProfileData() {}
    
    func appleLoginSuccess() {}
    
    func googleLoginSuccess() {}
    
    func failed(error: String) {}
    
    
}
