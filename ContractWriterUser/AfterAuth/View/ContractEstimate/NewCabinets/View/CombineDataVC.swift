//
//  CombineDataVC.swift
//  LTLC
//
//  Created by Dharmani Apps on 02/12/25.
//

import UIKit
import IQKeyboardManagerSwift

class CombineDataVC: UIViewController {
    
    //MARK: - @IBOutlets-
    @IBOutlet weak var lblTitle: UILabel!
    @IBOutlet weak var codeField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var roomField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var descriptionField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var otherField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var tableViewData: UITableView!
    @IBOutlet weak var tableViewHeight: NSLayoutConstraint!
    @IBOutlet weak var couponCodeField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var grandTotalField: CustomOutlinedFloatingTextField!
    
    //MARK: - Variables -
    var viewModel = RoomDetailViewModel()
    var roomID: Int?
    //MARK: - LifeCycle -
    override func viewDidLoad() {
        super.viewDidLoad()
        self.setupTable()
        self.callRoomDetailApi()
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        IQKeyboardManager.shared.isEnabled = true
    }

    
    func setupTable() {
        self.tableViewData.dataSource = self
        self.tableViewData.delegate = self
        self.tableViewData.register(UINib(nibName: "DataTVC", bundle: nil), forCellReuseIdentifier: "DataTVC")
    }
    
    func setUI(){
        let data = self.viewModel.userContractOrEstimateRoomDetailData
        self.codeField.text = data?.code
        self.roomField.text = data?.room_name
        self.descriptionField.text = data?.description
        self.otherField.text = data?.other
        self.couponCodeField.text = data?.coupon_code
        self.grandTotalField.text = "$\(data?.grand_total ?? "")"
        
        descriptionField.configureDropdown(full: true) {
            let vc = NoteVC()
            vc.note = self.descriptionField.text
            vc.titleTxt = "Description"
            self.presentSheet(vc)
        }
        
        otherField.configureDropdown(full: true) {
            let vc = NoteVC()
            vc.note = self.otherField.text
            vc.titleTxt = "Other"
            self.presentSheet(vc)
        }
    }
    
    func updateOuterTableHeight() {
        self.tableViewData.layoutIfNeeded()
        self.tableViewHeight.constant = self.tableViewData.contentSize.height
        self.view.layoutIfNeeded()
    }
    
    func callRoomDetailApi(){
        self.viewModel.getUserContractOrEstimateRoomDetail(id: roomID, controller: self, param: [:]) { [weak self] in
            guard let self else { return }
            self.lblTitle.text = self.viewModel.userContractOrEstimateRoomDetailData?.service_name
            self.setUI()
            self.tableViewData.reloadData()
            self.updateOuterTableHeight()
        }
    }
    //MARK: - @IBActions -
    @IBAction func btnBackAction(_ sender: Any) {
        self.navigationController?.popViewController(animated: true)
    }
    
}

//MARK: - UITableViewDelegate, UITableViewDataSource -
extension CombineDataVC: UITableViewDelegate, UITableViewDataSource{
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.userContractOrEstimateRoomDetailData?.room_service_categories?.count ?? 0
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "DataTVC", for: indexPath) as! DataTVC
        let data = viewModel.userContractOrEstimateRoomDetailData?.room_service_categories?[indexPath.row]
//        let detailsCount = data?.room_service_category_details?.count ?? 0
//        cell.isHidden = detailsCount == 0
        cell.lblTitle.text = data?.category_name
        cell.categoryData = data
        cell.delegate = self
        cell.onInnerTableHeightChange = { [weak self] in
            DispatchQueue.main.async {
                self?.tableViewData.beginUpdates()
                self?.tableViewData.endUpdates()
                self?.updateOuterTableHeight()
            }
        }
        return cell
    }
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        let data = viewModel.userContractOrEstimateRoomDetailData?.room_service_categories?[indexPath.row]
        let detailsCount = data?.room_service_category_details?.count ?? 0
        if detailsCount == 0 {
            return 0
        }
        return UITableView.automaticDimension
    }

}

extension CombineDataVC: DataTVCDelegate{
    func didSelectInnerCell(categoryData: RoomServiceDetail?, roomserviceCategoryData: RoomServiceCategoryDetails?) {
        let vc = AddDemolitionVC()
        vc.categoryData = categoryData
//        vc.formData = categoryData?.formFields
        vc.roomTitle = categoryData?.category_name
        vc.roomserviceCategoryData = roomserviceCategoryData
        vc.serviceID = categoryData?.service_category_id
        presentSheet(vc)

    }

}
