//
//  KeyboardVM.swift
//  fit
//
//  Created by Abhishek Jaiswal on 15/05/21.
//

import UIKit

protocol KeyboardVMObserver: NSObjectProtocol {
    func keyboard(didChange height: CGFloat,
                  duration: Double,
                  animation: UIView.AnimationOptions)
}

class KeyboardVM {
    
    weak var keyboardObserver: KeyboardVMObserver?
    
    // ⭐ IMPORTANT: Store actual keyboard frame for iPad floating keyboard fix
    var lastKeyboardFrame: CGRect = .zero

    public func setKeyboardNotification(_ keyboardObserver: KeyboardVMObserver?) {
        self.keyboardObserver = keyboardObserver
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillShow(_:)),
            name: UIResponder.keyboardWillShowNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillHide(_:)),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardDidChangeFrame(_:)),
            name: UIResponder.keyboardDidChangeFrameNotification,
            object: nil
        )
    }
    
    public func removeKeyboardNotification() {
        NotificationCenter.default.removeObserver(self)
        keyboardObserver = nil
    }
    
    // MARK: - Keyboard Show
    @objc func keyboardWillShow(_ notification: Notification) {
        handleKeyboard(notification)
    }
    
    // MARK: - Keyboard Frame Changed (iPad floating / split)
    @objc func keyboardDidChangeFrame(_ notification: Notification) {
        handleKeyboard(notification)
    }
    
    // MARK: - Keyboard Hide
    @objc func keyboardWillHide(_ notification: Notification) {
        DispatchQueue.main.async {
            let duration = (notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double) ?? 0.3
            let curve = (notification.userInfo?[UIResponder.keyboardAnimationCurveUserInfoKey] as? UInt) ?? 0
            let animation = UIView.AnimationOptions(rawValue: curve)
            
            self.lastKeyboardFrame = .zero
            self.keyboardObserver?.keyboard(didChange: 0,
                                            duration: duration,
                                            animation: animation)
        }
    }
    
    // MARK: - Unified handler
    private func handleKeyboard(_ notification: Notification) {
        DispatchQueue.main.async {
            
            let userInfo = notification.userInfo
            
            let duration = (userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double) ?? 0.3
            let curve = (userInfo?[UIResponder.keyboardAnimationCurveUserInfoKey] as? UInt) ?? 0
            let animation = UIView.AnimationOptions(rawValue: curve)
            
            // Read exact keyboard frame (WORKS FOR ALL iPad MODES: floating, split, docked)
            if let value = userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect {
                self.lastKeyboardFrame = value
            }
            
            let height = self.lastKeyboardFrame.height
            
            self.keyboardObserver?.keyboard(didChange: height,
                                            duration: duration,
                                            animation: animation)
        }
    }
}
