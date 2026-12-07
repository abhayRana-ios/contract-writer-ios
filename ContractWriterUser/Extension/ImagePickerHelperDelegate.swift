//
//  ImagePickerHelperDelegate.swift
//  LTLC
//
//  Created by Dharmani Apps on 04/12/25.
//


import UIKit

protocol ImagePickerHelperDelegate: AnyObject {
    func imagePicker(didSelect image: UIImage?)
}

class ImagePickerHelper: NSObject {
    
    private weak var presenter: UIViewController?
    weak var delegate: ImagePickerHelperDelegate?
    
    init(presenter: UIViewController) {
        self.presenter = presenter
    }
    
    func showPicker() {
        let picker = UIImagePickerController()
        picker.delegate = self
        picker.allowsEditing = false
        
        let alert = UIAlertController(title: "Add Photo",
                                      message: nil,
                                      preferredStyle: .actionSheet)
        
        alert.addAction(UIAlertAction(title: "Camera", style: .default, handler: { _ in
            picker.sourceType = .camera
            self.presenter?.present(picker, animated: true)
        }))
        
        alert.addAction(UIAlertAction(title: "Gallery", style: .default, handler: { _ in
            picker.sourceType = .photoLibrary
            self.presenter?.present(picker, animated: true)
        }))
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        presenter?.present(alert, animated: true)
    }
}


// MARK: - UIImagePicker Delegate
extension ImagePickerHelper: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    
    func imagePickerController(_ picker: UIImagePickerController,
                               didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        
        let image = info[.originalImage] as? UIImage
        delegate?.imagePicker(didSelect: image)
        
        picker.dismiss(animated: true)
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}
