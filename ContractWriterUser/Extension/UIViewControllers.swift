//
//  ExtensionViewControllers.swift
//  LTLC
//
//  Created by Dharmani Apps on 04/12/25.
//

import Foundation
import UIKit

// MARK: - Present Bottom Sheet
extension UIViewController {
    func presentSheet(_ vc: UIViewController) {
        if #available(iOS 15.0, *) {
            if let sheet = vc.sheetPresentationController {
                sheet.detents = [.large()]
                sheet.preferredCornerRadius = 32
            }
        }
        present(vc, animated: true)
    }
}

// MARK: - Open fullscreen popup
extension UIViewController {
    func presentPopup(_ vc: UIViewController) {
        vc.modalPresentationStyle = .overFullScreen
        vc.modalTransitionStyle = .crossDissolve
        present(vc, animated: true)
    }
}


// MARK: - CustomOutlinedFloatingTextField Helpers
extension CustomOutlinedFloatingTextField {
    func configureDropdown(full: Bool = false, onTap: @escaping (() -> Void)) {
        self.isDropdownField = true
        self.dropdownTriggerMode = full ? "full" : "icon"
        self.onTap = onTap
    }
    
    func configureRightIcon(onTap: @escaping (() -> Void)) {
        self.hasRightIcon = true
        self.dropdownTriggerMode = "icon"
        self.onRightIconTap = onTap
    }
}
