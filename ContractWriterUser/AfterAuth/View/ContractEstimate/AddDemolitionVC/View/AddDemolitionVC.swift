//
//  AddDemolitionVC.swift
//  LTLC
//
//  Created by Dharmani Apps on 02/12/25.
//

import UIKit
import PhotosUI

enum DemolitionFieldType {
    case demolition
    case price
    case quantity
    case total
    case note
    case comment
}

class AddDemolitionVC: UIViewController, UIImagePickerControllerDelegate & UINavigationControllerDelegate {
    
    //MARK: - @IBOutlets-
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var collectionViewPhoto: UICollectionView!
    @IBOutlet weak var demolitionField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var priceField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var quantityField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var totalField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var noteField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var commentField: CustomOutlinedFloatingTextField!
    @IBOutlet weak var commentView: UIView!
    @IBOutlet weak var notesView: UIView!
    @IBOutlet weak var hasMoreFieldView: UIView!
    @IBOutlet weak var hasMoreFieldTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var optionsTV: UITableView!
    @IBOutlet weak var tableViewHeightConstraint: NSLayoutConstraint!
    @IBOutlet weak var tableVwMainView: UIView!
    @IBOutlet weak var mainContainerView: UIView!
    @IBOutlet weak var collectionViewPhotoheightConstraint: NSLayoutConstraint!
    @IBOutlet weak var priceMainview: UIView!
    @IBOutlet weak var quantityView: UIView!
    @IBOutlet weak var totalFieldview: UIView!
    @IBOutlet weak var demolationNeeded: CustomOutlinedFloatingTextField!
    @IBOutlet weak var demolationNeededMainView: UIView!
    
    var imageArray = [UIImage]()
    var fileItems: [Files] = []
    let maxImageLimit = 4
    var imagePicker: ImagePickerHelper?
    var formData: FormData?
    var viewModel = ServiceCategoryTypeModel()
    var serviceID: Int?
    var roomTitle: String?
    var categoryData: RoomServiceDetail?
    var roomserviceCategoryData:RoomServiceCategoryDetails?

    override func viewDidLoad() {
        super.viewDidLoad()
        self.setFormField()
        self.registerCell()
        self.categoryListApi()
        self.registerTableViewCell()
        self.setupUI()
        self.optionsTV.addObserver(self, forKeyPath: "contentSize", options: .new, context: nil)
    }
    
    func setFormField(){
        guard let category = categoryData
        else { return }
        optionsTV.isHidden = true
        self.titleLabel.text = self.roomTitle
        demolitionField.titleText = category.formFields?.mainTitle
        priceField.titleText = category.formFields?.mainPrice
        quantityField.titleText = category.formFields?.mainQuantity
        totalField.titleText = category.formFields?.mainTotalPrice
        noteField.titleText = category.formFields?.mainNotes
        demolationNeeded.titleText = category.formFields?.mainDropdown

        if category.formFields?.isDropdown == true {
            demolationNeededMainView.isHidden = false
        }else{
            demolationNeededMainView.isHidden = true
        }
        if category.formFields?.hasMultiple == true{
            mainContainerView.isHidden = true
            hasMoreFieldView.isHidden = true
            commentView.isHidden = true
            optionsTV.isHidden = false
        }
        let hasDependent = category.formFields?.hasDependent ?? false
        if hasDependent == true{
            hasMoreFieldView.isHidden = false
            hasMoreFieldTF.titleText = category.formFields?.hasDependentTitle
            hasMoreFieldTF.text = roomserviceCategoryData?.has_dependent_title
        }else{
            hasMoreFieldView.isHidden = true
            hasMoreFieldTF.titleText = ""
        }
        if let extraFields = category.formFields?.extraFields, !extraFields.isEmpty {
            commentField.titleText = extraFields.first?.fieldName ?? "Comment"
            commentView.isHidden = false
        } else {
            commentView.isHidden = true
        }
        self.loadImagesFromAPI()
    }
    
    func setupUI() {
        guard let details = roomserviceCategoryData
        else { return }
        demolitionField.text = "\(details.category_type ?? "")"
        if details.unit_of_measure?.count ?? 0 > 0{
            quantityField.text = " \(details.quantity ?? 0) (\(details.unit_of_measure ?? ""))"
        }else{
            quantityField.text = " \(details.quantity ?? 0)"
        }
        priceField.text = "$\(details.base_price ?? "")"
        totalField.text = "$\(details.total_price ?? "")"
        noteField.text = details.notes
        if details.dropdown_value == "no"{
            demolationNeeded.text = "No"
            notesView.isHidden = true
            mainContainerView.isHidden = true
            priceMainview.isHidden = true
            quantityView.isHidden = true
            totalFieldview.isHidden = true
            tableVwMainView.isHidden = true
        }else{
            demolationNeeded.text = "Yes"
            notesView.isHidden = false
            if details.has_multiple == true{
                mainContainerView.isHidden = true
            }else{
                mainContainerView.isHidden = false
            }
            priceMainview.isHidden = false
            quantityView.isHidden = false
            totalFieldview.isHidden = false
            tableVwMainView.isHidden = false
        }
    }
    
    func registerTableViewCell(){
        optionsTV.register(UINib(nibName: "OptionsTVC", bundle: nil), forCellReuseIdentifier: "OptionsTVC")
        self.optionsTV.delegate = self
        self.optionsTV.dataSource = self
    }
    
    func categoryListApi(){
        self.viewModel.getServiceListApi(id: serviceID, param: [:], completion: {
        })
    }
    
    func registerCell() {
        collectionViewPhoto.delegate = self
        collectionViewPhoto.dataSource = self
        collectionViewPhoto.register(UINib(nibName: "UploadImagesCVCell", bundle: nil),forCellWithReuseIdentifier:"UploadImagesCVCell"
        )
    }
    
    func loadImagesFromAPI() {
        imageArray.removeAll()
        fileItems.removeAll()
        guard
            let details = roomserviceCategoryData,
            let files = details.files,
            !files.isEmpty
        else {
            collectionViewPhotoheightConstraint.constant = 0
            collectionViewPhoto.reloadData()
            return
        }
        // Preserve file order by index
        Task {
            var results: [(index: Int, image: UIImage)] = []
            await withTaskGroup(of: (Int, UIImage)?.self) { group in
                for (index, file) in files.enumerated() {
                    guard let urlString = file.file_url else { continue }
                    let isPDF = urlString.lowercased().hasSuffix(".pdf")
                    if isPDF {
                        // Use a PDF placeholder immediately without downloading
                        group.addTask {
                            let placeholder = UIImage(named:"pdf") ?? UIImage()
                            return (index, placeholder)
                        }
                    } else {
                        guard let url = URL(string: urlString) else { continue }
                        group.addTask {
                            do {
                                let (data, _) = try await URLSession.shared.data(from: url)
                                if let image = UIImage(data: data) {
                                    return (index, image)
                                }
                            } catch {
                                #if DEBUG
                                print("Image download error: \(error.localizedDescription)")
                                #endif
                            }
                            return nil
                        }
                    }
                }
                for await result in group {
                    if let result = result {
                        results.append(result)
                    }
                }
            }
            // Sort by original index to maintain order
            results.sort { $0.index < $1.index }
            await MainActor.run {
                self.fileItems = files
                self.imageArray = results.map { $0.image }
                if self.imageArray.isEmpty {
                    self.collectionViewPhotoheightConstraint.constant = 0
                } else {
                    self.collectionViewPhotoheightConstraint.constant = 160
                }
                self.collectionViewPhoto.reloadData()
            }
        }
    }
    //MARK: - Set Table height according to content -
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        if(keyPath == "contentSize"){
            if let newsize = change?[.newKey] as? CGSize {
                self.tableViewHeightConstraint.constant = newsize.height
            }
        }
    }
    
    deinit {
        optionsTV?.removeObserver(self, forKeyPath: "contentSize")
    }

    //MARK: - @IBAction-
    @IBAction func btnSubmitAction(_ sender: Any) {
        dismiss(animated: true)
    }
}

//MARK: - UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout-
extension AddDemolitionVC:UICollectionViewDelegate, UICollectionViewDelegateFlowLayout, UICollectionViewDataSource {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return imageArray.count
    }
 
    func collectionView(_ collectionView: UICollectionView,cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "UploadImagesCVCell",for: indexPath) as!UploadImagesCVCell
        let file = fileItems.indices.contains(indexPath.item) ? fileItems[indexPath.item] : nil
        let isPDF = file?.file_url?.lowercased().hasSuffix(".pdf") == true
        cell.addPhotoImage.image = imageArray[indexPath.item]
        if isPDF {
            cell.addPhotoImage.contentMode = .scaleAspectFit
            cell.addPhotoImage.tintColor = .systemRed
        } else {
            cell.addPhotoImage.contentMode = .scaleAspectFill
            cell.addPhotoImage.tintColor = .clear
        }
        cell.addPhotoImage.clipsToBounds = true
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView,layout collectionViewLayout: UICollectionViewLayout,sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: 110, height: 160)
    }
    
}
//MARK: - SAFE PRESENTATION (Fix for iPad crash)-
extension AddDemolitionVC {
    func presentSafe(_ vc: UIViewController) {
        if let pop = vc.popoverPresentationController {
            pop.sourceView = self.view
            pop.sourceRect = CGRect(x: self.view.bounds.midX,y: self.view.bounds.midY,width: 0,height: 0)
            pop.permittedArrowDirections = []
        }
        self.present(vc, animated: true)
    }

    func presentPopupSafe(_ vc: UIViewController) {
        vc.modalPresentationStyle = .popover
        if let pop = vc.popoverPresentationController {
            pop.sourceView = self.view
            pop.sourceRect = CGRect(x: self.view.bounds.midX,y: self.view.bounds.midY,width: 0, height: 0)
            pop.permittedArrowDirections = []
        }
        self.present(vc, animated: true)
    }

    func presentSheetSafe(_ vc: UIViewController) {
        vc.modalPresentationStyle = .pageSheet
        presentSafe(vc)
    }
}

extension AddDemolitionVC: UITableViewDelegate, UITableViewDataSource{
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return roomserviceCategoryData?.multiple_fields?.count ?? 0
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "OptionsTVC", for: indexPath)as! OptionsTVC
        cell.fieldText.titleText = roomserviceCategoryData?.multiple_fields?[indexPath.row].field_name ?? ""
        cell.fieldText.text = roomserviceCategoryData?.multiple_fields?[indexPath.row].field_value ?? ""
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 75.0
    }
}

