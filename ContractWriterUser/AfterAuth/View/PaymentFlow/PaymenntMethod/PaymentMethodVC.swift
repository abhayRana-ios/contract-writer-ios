//
//  PaymentMethodVC.swift
//  ContractWriterUser
//
//  Created by Dharmani Apps on 03/02/26.
//

import UIKit

class PaymentMethodVC: UIViewController {
   

    @IBOutlet weak var proceedToPayBtn: UIButton!
    @IBOutlet weak var cardTableView: UITableView!
    @IBOutlet weak var addCard: UIButton!
    @IBOutlet weak var listView: UIView!
    @IBOutlet weak var addCardView: UIView!
    var selectedIndex: IndexPath?
    var cardListOrg:LTLCVM?
    var payAmount:String?
    var paymentId:String?
    var paymentType:String?
    var cardId:String?
    override func viewDidLoad() {
        super.viewDidLoad()
        cardListOrg = LTLCVM(observer: self)
        uiConfigure()
        self.listView.isHidden = true
    }
    
    func uiConfigure(){
        self.cardTableView.delegate = self
        self.cardTableView.dataSource = self
        cardTableView.register(UINib(nibName: "PaymentMethodTableCell", bundle: nil), forCellReuseIdentifier: "PaymentMethodTableCell")
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        cardListOrg?.cardListing()
        let tittle = "Proceed to Pay $\(payAmount ?? "")"
        self.proceedToPayBtn.setTitle(tittle, for: .normal)
    }

    @IBAction func btnBAck(_ sender: Any) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func btnAddCardView(_ sender: Any) {
        cardListOrg?.customerRegister()

    }
    
    @IBAction func btnAddCard(_ sender: Any) {
        let vc = AddNewCardVC()
        self.navigationController?.pushViewController(vc, animated: true)
    }
    
    @IBAction func btnSave(_ sender: Any) {
        guard let cardIDd = cardId, !cardIDd.isEmpty else {
            NotificationAlert.NotificationAlert(titles: "Please select card")
            return
        }
        guard let paymentIdStr = paymentId, let objectId = Int(paymentIdStr) else {
            NotificationAlert.NotificationAlert(titles: "Invalid payment reference. Please go back and try again.")
            return
        }
        let param = ChargeCustomerParam(card_id: cardId ?? "", amount: payAmount ?? "", object_type: paymentType ?? "", object_id: objectId)
        cardListOrg?.proceedPay(param: param)
    }
    

}

extension PaymentMethodVC:UITableViewDelegate,UITableViewDataSource{
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return cardListOrg?.cardList?.count ?? 0
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "PaymentMethodTableCell", for: indexPath) as! PaymentMethodTableCell
        cell.invoiceData(data: cardListOrg?.cardList?[indexPath.row])
        cell.selectionStyle = .none
        if cardListOrg?.cardList?[indexPath.row].card_type ?? "" == "amex"{
            cell.cardImg.image = UIImage(named: "amex")
        }else if cardListOrg?.cardList?[indexPath.row].card_type ?? "" == "visa"{
            cell.cardImg.image = UIImage(named: "visa")
        }else if cardListOrg?.cardList?[indexPath.row].card_type ?? "" == "mastercard"{
            cell.cardImg.image = UIImage(named: "mastercard")
        }else{
            cell.cardImg.image = UIImage(named: "discover")
        }
        if indexPath == selectedIndex {
            cell.chkUnchk.image = UIImage(named: "ic_checked")
            } else {
                cell.chkUnchk.image = UIImage(named: "blnk") // unselected image
            }
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 80
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: false)

        let previousIndex = selectedIndex
        selectedIndex = indexPath
        cardId = cardListOrg?.cardList?[indexPath.row].card_id
        var indexPathsToReload = [indexPath]
        if let previous = previousIndex {
            indexPathsToReload.append(previous)
        }

        tableView.reloadRows(at: indexPathsToReload, with: .none)
    }

    
    func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        return true
    }
    
    func tableView(_ tableView: UITableView,
                   trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath)
    -> UISwipeActionsConfiguration? {

        let deleteAction = UIContextualAction(style: .destructive, title: "Delete") { [weak self] _, _, completion in
            guard let self = self else { return }

            let cardId = self.cardListOrg?.cardList?[indexPath.row].card_id ?? ""
            cardListOrg?.deleteCard(id: cardId)

            // self.cardListModel?.cardDeleteApi(cardId: String(cardId))

            completion(true)
        }

        let configuration = UISwipeActionsConfiguration(actions: [deleteAction])
        configuration.performsFirstActionWithFullSwipe = false

        return configuration
    }

    
}
extension PaymentMethodVC:LTLCProtocol{
    func success() {
        if cardListOrg?.cardList?.count ?? 0 > 0{
            self.addCardView.isHidden = true
            self.listView.isHidden = false
            addCard.isHidden = false
        }else{
            addCard.isHidden = true
            self.addCardView.isHidden = false
            self.listView.isHidden = true
        }
        self.cardTableView.reloadData()
    }
    func getProfileData() {}
    func appleLoginSuccess() {}
    func googleLoginSuccess() {}
    func getContractData() {
        let vc = AddNewCardVC()
        self.navigationController?.pushViewController(vc, animated: true)
    }
    func getSignature() {
        navigationController?.popViewController(animated: true)
    }
    func getContractDetailData() {
        cardListOrg?.cardListing()
    }
    func failed(error: String) {}
}
