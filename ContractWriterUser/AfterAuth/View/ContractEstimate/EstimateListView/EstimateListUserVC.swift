//
//  EstimateListUserVC.swift
//  ContractWriterUser
//
//  Created by Dharmani Apps on 08/01/26.
//

import UIKit

class EstimateListUserVC: UIViewController {

//    MARK: OUTLETS
    @IBOutlet weak var backBtn: UIButton!
    @IBOutlet weak var headlBl: UILabel!
    @IBOutlet weak var estimateListTabelView: UITableView!
    
    var viewModel = DraftEstimateDataModel()
    var uniqueID:String?
    var serviceID:String?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.getEstimateListing()
        self.estimateListTabelView.dataSource = self
        self.estimateListTabelView.delegate = self
        self.estimateListTabelView.register(UINib(nibName: "EstimateListUserTVC", bundle: nil), forCellReuseIdentifier: "EstimateListUserTVC")
    }
    
    func getEstimateListing(){
        self.viewModel.getEstimateListApi(unique_code: uniqueID ?? "", service_id: serviceID ?? "", param: [:]) { [weak self] in
            guard let self else { return }
            self.headlBl.text = viewModel.estimateList?.first?.name ?? ""
            self.estimateListTabelView.reloadData()
        }
    }
    
    
    @IBAction func backBtnAction(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
}

//MARK: - UITableViewDelegate, UITableViewDataSource
extension EstimateListUserVC: UITableViewDelegate, UITableViewDataSource{
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.estimateList?.first?.rooms?.count ?? 0
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "EstimateListUserTVC", for: indexPath) as! EstimateListUserTVC
        let room = viewModel.estimateList?.first?.rooms?[indexPath.row]
        cell.headLbl.text = room?.room_name
        cell.priceLbl.text = room?.amount
        cell.descriptionLbl.text = "Description: \(room?.description ?? "N/A")"
        cell.otheLbl.text = room?.other
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let vc = CombineDataVC()
        vc.roomID = viewModel.estimateList?[indexPath.section].rooms?[indexPath.row].id
        self.navigationController?.pushViewController(vc, animated: true)
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
       return UITableView.automaticDimension
    }
}
