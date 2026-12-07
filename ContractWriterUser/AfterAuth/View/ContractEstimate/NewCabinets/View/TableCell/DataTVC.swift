//
//  DataTVC.swift
//  LTLC
//
//  Created by Dharmani Apps on 02/12/25.
//

import UIKit

protocol DataTVCDelegate: AnyObject {
    func didSelectInnerCell(categoryData: RoomServiceDetail?,roomserviceCategoryData:RoomServiceCategoryDetails?)
}

class DataTVC: UITableViewCell {

    @IBOutlet weak var lblTitle: UILabel!
    @IBOutlet weak var tableViewDetails: UITableView!
    @IBOutlet weak var tableViewHeight: NSLayoutConstraint!
    @IBOutlet weak var lblHeight: NSLayoutConstraint!
    @IBOutlet weak var lblBottom: NSLayoutConstraint!
    
    var onInnerTableHeightChange: (() -> Void)?
    weak var delegate: DataTVCDelegate?
    
    var categoryData: RoomServiceDetail? {
        didSet{
            let detailsCount = categoryData?.room_service_category_details?.count ?? 0
            if detailsCount != 0{
                lblTitle.isHidden = false
                lblHeight.constant = 21
                lblBottom.constant = 20
                tableViewDetails.reloadData()
            }else{
                lblTitle.isHidden = true
                lblHeight.constant = 0
                lblBottom.constant = 0
                tableViewHeight.constant = 0
                tableViewDetails.reloadData()
            }
        }
    }
    
    override func awakeFromNib() {
        super.awakeFromNib()
        self.registerCell()
    }
    
    
    override func layoutSubviews() {
        super.layoutSubviews()
        let detailsCount = categoryData?.room_service_category_details?.count ?? 0
        guard detailsCount > 0 else { return }
        tableViewDetails.layoutIfNeeded()
        let height = tableViewDetails.contentSize.height
        if tableViewHeight.constant != height {
            tableViewHeight.constant = height
            onInnerTableHeightChange?()
        }
    }
     
//    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
//        if(keyPath == "contentSize"){
//            if let newvalue = change?[.newKey]
//            {
//                let newsize  = newvalue as! CGSize
//                self.tableViewHeight.constant = newsize.height
//                
//            }
//        }
//    }
    
    func registerCell(){
        tableViewDetails.delegate = self
        tableViewDetails.dataSource = self
        tableViewDetails.register(UINib(nibName: "DataDetailsTVC", bundle: nil), forCellReuseIdentifier: "DataDetailsTVC")
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }
    
    @IBAction func btnAddAction(_ sender: Any) {
    }
}

extension DataTVC: UITableViewDelegate, UITableViewDataSource{
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return categoryData?.room_service_category_details?.count ?? 0
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "DataDetailsTVC",for: indexPath) as! DataDetailsTVC
        guard let form = categoryData?.formFields, let details = categoryData?.room_service_category_details?[indexPath.row]
        else {
            return cell
        }
        
        if details.dropdown_value == "no"{
            cell.quantityLabel.isHidden = true
            cell.totalPriceLabel.isHidden = true
            cell.priceLabel.isHidden = true
            cell.titleLabel.text = "\(details.category_name ?? "") : No"
        }else{
            cell.quantityLabel.isHidden = false
            cell.totalPriceLabel.isHidden = false
            cell.priceLabel.isHidden = false
            cell.titleLabel.text = "\(details.category_name ?? "") : \(details.category_type ?? "")"
            cell.quantityLabel.text = "\(form.mainQuantity ?? "") : \(details.quantity ?? 0) (\(details.unit_of_measure ?? ""))"
            cell.priceLabel.text = "\(form.mainPrice ?? "") : $\(details.base_price ?? "")"
            cell.totalPriceLabel.text = "\(form.mainTotalPrice ?? "") : $\(details.total_price ?? "")"
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        self.delegate?.didSelectInnerCell(categoryData: categoryData, roomserviceCategoryData: categoryData?.room_service_category_details?[indexPath.row])
        
    }

    
}
