//
//  AboutAppVC.swift
//  LTLC
//
//  Created by Janvi on 26/11/25.
//

import UIKit

class AboutAppVC: UIViewController {

    @IBOutlet weak var appNameLbl: UILabel!
    @IBOutlet weak var versionLbl: UILabel!
    @IBOutlet weak var updateDateLbl: UILabel!
    @IBOutlet weak var storageLbl: UILabel!
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.navigationController?.navigationBar.isHidden = true
        loadAppInfo()
    }
    
    /// Shows Info.plist values immediately, then refreshes once App Store / on-device data resolves.
    private func loadAppInfo() {
        apply(AppInfoProvider.localInfo)
        Task { [weak self] in
            let info = await AppInfoProvider.fetchInfo()
            self?.apply(info)
        }
    }

    private func apply(_ info: AppInfo) {
        appNameLbl.text = info.name
        versionLbl.text = info.displayVersion
        updateDateLbl.text = info.updatedDate.map {
            DateFormatter.localizedString(from: $0, dateStyle: .medium, timeStyle: .none)
        } ?? "—"
        storageLbl.text = info.sizeInBytes.map {
            ByteCountFormatter.string(fromByteCount: $0, countStyle: .file)
        } ?? "—"
    }

    //MARK: -ACTIONS-
    @IBAction func btnBackAction(_ sender: Any) {
        self.navigationController?.popViewController(animated: true)
    }
    
}
