//
//  Textfield.swift
//  LTLC
//
//  Created by Dev Dharmaniapps on 27/11/25.
//

import Foundation
import UIKit
import MaterialComponents


@IBDesignable
class CustomOutlinedFloatingTextField: UIView {
    
     let textField = MDCOutlinedTextField()
    var onTap: (() -> Void)?
    
    @IBInspectable
    var isDropdownField: Bool = false
    
    @IBInspectable
    var dropdownTriggerMode: String = "full"   // "full" or "icon"
    
    
    @IBInspectable
    var isPasswordField: Bool = false {
        didSet { updateRightView() }
    }
    
    @IBInspectable
    var hasRightIcon: Bool = false {
        didSet { updateRightView() }
    }
    
    @IBInspectable
    var isCardNumberField: Bool = false
    
    @IBInspectable
    var isZipCodeField: Bool = false

    @IBInspectable
    var isCVVField: Bool = false
    
    @IBInspectable
    var allowLeadingSpace: Bool = false

    /// When true, spaces cannot be typed or pasted anywhere in the field (e.g. username).
    @IBInspectable
    var disallowSpaces: Bool = false

    @IBInspectable
    var rightIconImageName: String? {
        didSet { updateRightView() }
    }
    
    var onRightIconTap: (() -> Void)?
    private let rightIconButton = UIButton(type: .custom)
    
    
    
    // MARK: - Title Label (Floating Label)
    @IBInspectable
    var titleText: String? {
        didSet { textField.label.text = titleText }
    }
    
    // MARK: - Outline Colors
    @IBInspectable
    var outlineColorEditing: UIColor = .gray {
        didSet { textField.setOutlineColor(outlineColorEditing, for: .editing) }
    }
    
    @IBInspectable
    var outlineColorNormal: UIColor = .gray {
        didSet { textField.setOutlineColor(outlineColorNormal, for: .normal) }
    }
    
    @IBInspectable
    var outlineColorRequired: UIColor = .red
    
    // MARK: - Corner Radius
    @IBInspectable
    override var cornerRadius: CGFloat{
        didSet {
            textField.layer.cornerRadius = cornerRadius
            textField.layer.masksToBounds = true
        }
    }
    
    // MARK: - Required Field
    @IBInspectable
    var isRequired: Bool = false {
        didSet {
            if !isRequired {
                textField.setOutlineColor(outlineColorNormal, for: .normal)
            }
        }
    }
    
    // MARK: - Text Field Accessors
    var text: String? {
        get { textField.text }
        set { textField.text = newValue }
    }
    
    var isSecureTextEntry: Bool {
        get { textField.isSecureTextEntry }
        set { textField.isSecureTextEntry = newValue }
    }
    
    var placeholder: String? {
        get { textField.placeholder }
        set { textField.placeholder = newValue }
    }
    
    var font: UIFont? {
        get { textField.font }
        set { textField.font = newValue }
    }
    
    var textColor: UIColor? {
        get { textField.textColor }
        set { textField.textColor = newValue }
    }
    
    var textAlignment: NSTextAlignment {
        get { textField.textAlignment }
        set { textField.textAlignment = newValue }
    }
    
    var delegate: UITextFieldDelegate? {
        get { textField.delegate }
        set { textField.delegate = newValue }
    }
    
    // MARK: - Keyboard
    var returnKeyType: UIReturnKeyType {
        get { textField.returnKeyType }
        set { textField.returnKeyType = newValue }
    }
    
    var keyboardType: UIKeyboardType {
        get { textField.keyboardType }
        set { textField.keyboardType = newValue }
    }
    
    // MARK: - Init
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupTextField()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupTextField()
    }
    
    private let toggleButton = UIButton(type: .custom)
    
    private func updateRightView() {
        if isPasswordField {
            configurePasswordToggle()
            return
        }
        if let iconName = rightIconImageName,
           let icon = UIImage(named: iconName) {
            configureCustomRightIcon(icon: icon)
            return
        }
        
        textField.trailingView = nil
        textField.trailingViewMode = .never
    }
    
    private func configureCustomRightIcon(icon: UIImage) {
        rightIconButton.setImage(icon, for: .normal)
        rightIconButton.frame = CGRect(x: 0, y: 0, width: 28, height: 28)
        rightIconButton.addTarget(self, action: #selector(rightIconTapped), for: .touchUpInside)
        textField.trailingView = rightIconButton
        textField.trailingViewMode = .always
    }
    
    
    private func configurePasswordToggle() {
        textField.isSecureTextEntry = true
        
        let image = UIImage(named: "closeEye")
        toggleButton.setImage(image, for: .normal)
        toggleButton.tintColor = .darkGray
        toggleButton.frame = CGRect(x: 0, y: 0, width: 28, height: 28)
        toggleButton.addTarget(self, action: #selector(togglePasswordVisibility), for: .touchUpInside)
        
        textField.trailingView = toggleButton
        textField.trailingViewMode = .always
    }
    
    private func configureRightDropdownIcon() {
        guard let dropdownImage = UIImage(named: "dropdown_icon") else { return }
        
        rightIconButton.setImage(dropdownImage, for: .normal)
        rightIconButton.frame = CGRect(x: 0, y: 0, width: 28, height: 28)
        rightIconButton.addTarget(self, action: #selector(rightIconTapped), for: .touchUpInside)
        
        textField.trailingView = rightIconButton
        textField.trailingViewMode = .always
    }
    
    @objc private func togglePasswordVisibility() {
        textField.isSecureTextEntry.toggle()
        
        let imageName = textField.isSecureTextEntry ? "closeEye" : "openEye"
        toggleButton.setImage(UIImage(named: imageName), for: .normal)
    }
    
    @objc private func rightIconTapped() {
        if isDropdownField && dropdownTriggerMode.lowercased() == "icon" {
            onTap?() // Open dropdown only when icon tapped
            return
        }
        
        // For right icon normal case
        onRightIconTap?()
    }
    
    private func setupTextField() {
        addSubview(textField)
        textField.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            textField.leadingAnchor.constraint(equalTo: leadingAnchor),
            textField.trailingAnchor.constraint(equalTo: trailingAnchor),
            textField.topAnchor.constraint(equalTo: topAnchor),
            textField.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        textField.delegate = self
        
        textField.addTarget(self, action: #selector(editingBegan), for: .editingDidBegin)
        textField.addTarget(self, action: #selector(editingEnded), for: .editingDidEnd)
        
        let tap = UITapGestureRecognizer(target: self, action: #selector(fieldTapped))
        tap.cancelsTouchesInView = false
        self.addGestureRecognizer(tap)
        
        applyFonts()
        applyColors()
        updateRightView()
    }
    
    @objc private func fieldTapped() {
        // Fire dropdown only if dropdown + full mode
        if isDropdownField && dropdownTriggerMode.lowercased() == "full" {
            onTap?()
        }
    }
    
    
    
    @objc private func editingBegan() {
        textField.attributedPlaceholder = nil
    }
    
    @objc private func editingEnded() {
        if (textField.text?.isEmpty ?? true) {
            applyFonts()
        }
    }
    
    
    // MARK: - Required Field Validation
    @objc private func textFieldDidEndEditing() {
        if isRequired && (textField.text?.isEmpty ?? true) {
            textField.setOutlineColor(outlineColorNormal, for: .normal)
        } else {
            textField.setOutlineColor(outlineColorNormal, for: .normal)
        }
    }
    
    // MARK: - Fonts
    @IBInspectable
    var textFieldFontSize: CGFloat = 13 {
        didSet { applyFonts() }
    }
    
    @IBInspectable
    var floatingLabelFontSize: CGFloat = 13 {
        didSet { applyFonts() }
    }
    
    @IBInspectable
    var placeholderFontSize: CGFloat = 13 {
        didSet { applyFonts() }
    }
    
    // MARK: - Colors
    @IBInspectable
    var placeholderColor: UIColor = .lightGray {
        didSet { applyColors() }
    }
    
    @IBInspectable
    var floatingLabelColor: UIColor = .darkGray {
        didSet { applyColors() }
    }
    
    @IBInspectable
    var inputTextColor: UIColor = .black {
        didSet { applyColors() }
    }
    
    @IBInspectable
    var placeholderText: String? {
        didSet { applyFonts() }
    }
    
    private func applyColors() {
        textField.textColor = inputTextColor
        textField.setNormalLabelColor(floatingLabelColor, for: .normal)
        textField.setNormalLabelColor(floatingLabelColor, for: .editing)
        textField.setFloatingLabelColor(floatingLabelColor, for: .normal)
        textField.setFloatingLabelColor(floatingLabelColor, for: .editing)
        
        textField.label.textColor = floatingLabelColor
        textField.setOutlineColor(outlineColorNormal, for: MDCTextControlState.normal)
        textField.setOutlineColor(outlineColorNormal, for: MDCTextControlState.editing)
        textField.setOutlineColor(outlineColorNormal, for: MDCTextControlState.disabled)
    }
    
    private func applyFonts() {
        textField.font = UIFont(name: "Poppins-Medium", size: textFieldFontSize)
        ?? UIFont.systemFont(ofSize: textFieldFontSize)
        textField.label.font =
        UIFont(name: "Poppins-Regular", size: floatingLabelFontSize)
        ?? UIFont.systemFont(ofSize: floatingLabelFontSize)
        let placeholderFont = UIFont(name: "Poppins-Regular", size: 13) ?? UIFont.systemFont(ofSize: 13)
        
        textField.attributedPlaceholder = NSAttributedString(
            string: placeholderText ?? "",
            attributes: [
                .font: placeholderFont,
                .foregroundColor: UIColor.systemGray
            ]
        )
    }
}

extension CustomOutlinedFloatingTextField: UITextFieldDelegate {
    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        if isDropdownField {
            
            if dropdownTriggerMode.lowercased() == "full" {
                // Tap anywhere → dropdown
                onTap?()
                return false
            }
            
            if dropdownTriggerMode.lowercased() == "icon" {
                // Tap on textfield area → allow typing
                // Tap on icon → dropdown
                return true
            }
        }
        
        return true
    }
    
    func textField(_ textField: UITextField,
                   shouldChangeCharactersIn range: NSRange,
                   replacementString string: String) -> Bool {

        // Allow backspace
        if string.isEmpty { return true }

        let currentText = textField.text ?? ""

        //  No spaces allowed at all (typed or pasted)
        if disallowSpaces && string.rangeOfCharacter(from: .whitespacesAndNewlines) != nil {
            return false
        }

           if !allowLeadingSpace && currentText.isEmpty && string == " " {
               return false
           }

           if allowLeadingSpace && currentText.last == " " && string == " " {
               return false
           }

        
        //  Password field
        if isPasswordField {
            return !string.contains(" ")
        }
        if isCardNumberField {

            //  User ko manually space type karne mat do
            if string == " " {
                return false
            }

            //  Only digits allowed
            if string.rangeOfCharacter(from: CharacterSet.decimalDigits.inverted) != nil {
                return false
            }

            let currentText = textField.text ?? ""
            let updatedText = (currentText as NSString)
                .replacingCharacters(in: range, with: string)

            // Remove spaces → raw digits
            let digitsOnly = updatedText.replacingOccurrences(of: " ", with: "")

            //  Max 16 digits
            if digitsOnly.count > 16 {
                return false
            }

            //  Format as XXXX XXXX XXXX XXXX
            var formattedText = ""
            for (index, char) in digitsOnly.enumerated() {
                if index != 0 && index % 4 == 0 {
                    formattedText.append(" ")
                }
                formattedText.append(char)
            }

            //  Manually set text
            textField.text = formattedText

            //  Stop default behavior
            return false
        }
        //  ZIP CODE (max 6 digits)
          if isZipCodeField {

              if string.rangeOfCharacter(from: CharacterSet.decimalDigits.inverted) != nil {
                  return false
              }

              let currentText = textField.text ?? ""
              let newText = (currentText as NSString)
                  .replacingCharacters(in: range, with: string)

              return newText.count <= 6
          }

          //  CVV (max 4 digits)
          if isCVVField {

              if string.rangeOfCharacter(from: CharacterSet.decimalDigits.inverted) != nil {
                  return false
              }

              let currentText = textField.text ?? ""
              let newText = (currentText as NSString)
                  .replacingCharacters(in: range, with: string)

              return newText.count <= 4
          }

        return true
    }


}

extension CustomOutlinedFloatingTextField {
    
    func setRightImage(from url: URL, placeholder: UIImage? = nil) {
        let imageView = UIImageView(frame: CGRect(x: 0, y: 0, width: 40, height: 40))
        imageView.contentMode = .scaleAspectFit
        imageView.layer.cornerRadius = 4
        imageView.clipsToBounds = true
        imageView.sd_setImage(with: url, placeholderImage: placeholder)
        
        textField.trailingView = imageView
        textField.trailingViewMode = .always
    }
    
    func setRightImage(image: UIImage?) {
        let containerView = UIView(frame: CGRect(x: 0, y: 0, width: 40, height: 38)) // Extra width for padding
        let imageView = UIImageView(frame: CGRect(x: 0, y: 0, width: 40, height: 38))
        
        imageView.contentMode = .scaleAspectFit
        imageView.layer.cornerRadius = 4
        imageView.clipsToBounds = true
        imageView.image = image
        
        containerView.addSubview(imageView)
        
        textField.trailingView = containerView
        textField.trailingViewMode = .always
    }
}
