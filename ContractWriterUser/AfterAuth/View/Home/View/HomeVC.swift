//
//  HomeVC.swift
//  LTLC
//
//  Created by Dr.mac on 17/10/25.
//

import UIKit

class HomeVC: UIViewController {
    
    //MARK: - @IBOutlets -
    @IBOutlet weak var optionsTablvw: UITableView!
    @IBOutlet weak var goodMorningLabel: UILabel!
    @IBOutlet weak var GreetingLabel: UILabel!
    @IBOutlet weak var profileImage: UIImageView!
    
    var menuImages = ["contractEstimate","Invoices","orders"]
    var menuLabels = ["Contract & Estimate","Invoices","Change Orders"]
    var registerData:AuthData?
    var profileVM:LTLCVM?

    //MARK: - LifeCycle -
    override func viewDidLoad() {
        super.viewDidLoad()
        self.navigationController?.navigationBar.isHidden = true
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(tapProfileView))
        self.profileImage.addGestureRecognizer(tapGesture)
        regcell()
        fontsize()
        // ViewModel created once here — not on every viewWillAppear — so that
        // returning from Profile does not allocate a new object or fire a duplicate request.
        profileVM = LTLCVM(observer: self)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        profileVM?.getProfile()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // Disable the pop gesture only after the transition finishes. Doing this in
        // viewWillAppear cancels an in-progress swipe-back from a pushed screen (e.g. Profile),
        // because viewWillAppear fires at the start of the interactive pop.
        self.navigationController?.interactivePopGestureRecognizer?.isEnabled = false
        self.navigationController?.interactivePopGestureRecognizer?.delegate = nil
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        self.navigationController?.interactivePopGestureRecognizer?.isEnabled = true
    }
    
    @objc func tapProfileView(){
        let vc = ProfileVC()
        self.navigationController?.pushViewController(vc, animated: true)
    }
    
    func fontsize(){
        FontManager.shared.setLabelFont([GreetingLabel], font: .Poppins_SemiBold, size: 20)
        FontManager.shared.setLabelFont([goodMorningLabel], font: .Poppins_Light, size: 16)
    }
    
    func regcell(){
        optionsTablvw.delegate = self
        optionsTablvw.dataSource = self
        let nib = UINib(nibName: "HomeCellTableViewCell", bundle: nil)
        optionsTablvw.register(nib, forCellReuseIdentifier: "HomeCellTableViewCell")
    }
    
    func updateGreeting() {
        let hour = Calendar.current.component(.hour, from: Date())
        let greeting: String
        switch hour {
        case 5..<12:
            greeting = "Good Morning"
        case 12..<17:
            greeting = "Good Afternoon"
        case 17..<22:
            greeting = "Good Evening"
        default:
            greeting = "Good Night"
        }
        goodMorningLabel.text = "\(greeting) Welcome Back!"
    }
}

//MARK: - UITableViewDelegate, UITableViewDataSource -
extension HomeVC: UITableViewDelegate, UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return menuImages.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "HomeCellTableViewCell") as! HomeCellTableViewCell
        cell.imgVw.image = UIImage(named: menuImages[indexPath.row])
        cell.TextLabel.text = menuLabels[indexPath.row]
        cell.selectionStyle = .none
        //cellFont
        FontManager.shared.setLabelFont([cell.TextLabel], font: .Poppins_Regular, size: 17)
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return UITableView.automaticDimension
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        switch indexPath.row{
        case 0:
            let vc = ContractEstimateVC()
            self.navigationController?.pushViewController(vc, animated: true)
        case 1:
            let vc = InvoicesVC()
            self.navigationController?.pushViewController(vc, animated: true)
        case 2:
            let vc = OrdersVC()
            self.navigationController?.pushViewController(vc, animated: true)
        default:
            break
        }
    }
}

extension HomeVC: LTLCProtocol{
    func getSignature() {
        
    }
    
    func getContractDetailData() {
        
    }
    
    func getContractData() {
        
    }
    
    func success() {
        profileImage.setProfileImage(from: profileVM?.profileData?.profile_photo_url)
        profileImage.layer.cornerRadius = profileImage.frame.height/2
        profileImage.clipsToBounds = true
        GreetingLabel.text = "Hi, \(profileVM?.profileData?.username ?? "User") 👋🏻"
        updateGreeting()
    }
    
    func getProfileData() {
    }
    
    func appleLoginSuccess() {
    }
    
    func googleLoginSuccess() {
    }
    
    func failed(error: String) {
    }
}
