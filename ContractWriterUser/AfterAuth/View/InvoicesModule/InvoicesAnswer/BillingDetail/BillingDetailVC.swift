//
//  BillingDetailVC.swift
//  ContractWriterUser
//
//  Created by Dev Dharmaniapps on 04/11/26.
//

import UIKit
import MaterialComponents

class BillingDetailVC: UIViewController {

    @IBOutlet weak var dimView: UIView!
    @IBOutlet weak var sheetView: UIView!
    @IBOutlet weak var titleLbl: UILabel!
    @IBOutlet weak var contentStack: UIStackView!
    @IBOutlet weak var unitTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var quantityTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var unitPriceTF: CustomOutlinedFloatingTextField!
    @IBOutlet weak var totalTF: CustomOutlinedFloatingTextField!

    /// Description needs the same outlined look as the other fields but over
    /// several lines, so it uses MDC's text area rather than its text field.
    private let descriptionTV = MDCOutlinedTextArea()

    var billing: BillingItem?
    var isInvoice: Bool = false
    private var hasAnimatedIn = false

    override func viewDidLoad() {
        super.viewDidLoad()
        self.setupDescriptionField()
        self.setData()
        self.styleFields()
        self.setupDismissGestures()
    }

    /// Offset before the first frame is shown, so the panel is never seen at
    /// rest ahead of its slide up.
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        guard !hasAnimatedIn else { return }
        view.layoutIfNeeded()
        sheetView.transform = CGAffineTransform(translationX: 0, y: sheetView.frame.height)
        dimView.alpha = 0
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        self.slideUp()
    }

    func setupDescriptionField() {
        descriptionTV.label.text = "Description"
        descriptionTV.label.font = UIFont(name: "Poppins-Regular", size: 13) ?? UIFont.systemFont(ofSize: 13)
        descriptionTV.textView.isEditable = false
        // Stands taller than the single line fields below it, and scrolls in
        // place rather than clipping when a description runs past 8 rows.
        descriptionTV.textView.isScrollEnabled = true
        descriptionTV.minimumNumberOfVisibleRows = 4
        descriptionTV.maximumNumberOfVisibleRows = 8

        let border = UIColor(named: "textFieldBorderColor") ?? .lightGray
        let label = UIColor(named: "labelColor") ?? .darkGray
        for state in [MDCTextControlState.normal, .editing, .disabled] {
            descriptionTV.setOutlineColor(border, for: state)
            descriptionTV.setNormalLabel(label, for: state)
            descriptionTV.setFloatingLabel(label, for: state)
            // Dark like the values in the fields below, only the heading is grey.
            descriptionTV.setTextColor(.black, for: state)
        }
        descriptionTV.translatesAutoresizingMaskIntoConstraints = false
        // Invoice detail only shows Title, Description, Total: Title (unitTF, repurposed)
        // goes ahead of the description there; Change Orders keep description first.
        contentStack.insertArrangedSubview(descriptionTV, at: isInvoice ? 1 : 0)
    }

    func setData() {
        descriptionTV.textView.text = billing?.description ?? ""
        if isInvoice {
            unitTF.titleText = "Title"
            unitTF.text = billing?.title ?? billing?.description ?? ""
            quantityTF.isHidden = true
            unitPriceTF.isHidden = true
        } else {
            unitTF.text = billing?.unit ?? ""
            quantityTF.text = billing?.quantityText ?? ""
            unitPriceTF.text = billing?.unitPriceText ?? ""
        }
        totalTF.text = billing?.totalText ?? ""
        // Read only, this app lists billing items but never edits them.
        [unitTF, quantityTF, unitPriceTF, totalTF].forEach {
            $0?.textField.isUserInteractionEnabled = false
        }
    }

    /// Rounds the corners on this sheet alone, the shared
    /// CustomOutlinedFloatingTextField is left as every other screen expects it.
    func styleFields() {
        let radius: CGFloat = 10
        let valueFont = UIFont(name: "Poppins-Medium", size: 13) ?? UIFont.systemFont(ofSize: 13)
        descriptionTV.containerRadius = radius
        descriptionTV.textView.font = valueFont
        [unitTF, quantityTF, unitPriceTF, totalTF].forEach {
            $0?.textField.containerRadius = radius
            $0?.textField.font = valueFont
            $0?.textField.textColor = .black
        }
    }

    func setupDismissGestures() {
        let tap = UITapGestureRecognizer(target: self, action: #selector(dimTapped))
        dimView.addGestureRecognizer(tap)
        let pan = UIPanGestureRecognizer(target: self, action: #selector(sheetPanned(_:)))
        sheetView.addGestureRecognizer(pan)
    }

    /// Runs once, viewDidAppear fires again whenever something presented on top
    /// of this panel goes away and the entrance must not replay.
    func slideUp() {
        guard !hasAnimatedIn else { return }
        hasAnimatedIn = true
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseOut) {
            self.sheetView.transform = .identity
            self.dimView.alpha = 1
        }
    }

    @objc func dimTapped() {
        self.dismissSheet()
    }

    @objc func sheetPanned(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: view).y
        switch gesture.state {
        case .changed:
            sheetView.transform = CGAffineTransform(translationX: 0, y: max(0, translation))
        case .ended, .cancelled:
            let velocity = gesture.velocity(in: view).y
            if translation > sheetView.frame.height / 3 || velocity > 800 {
                self.dismissSheet()
            } else {
                UIView.animate(withDuration: 0.25) { self.sheetView.transform = .identity }
            }
        default:
            break
        }
    }

    func dismissSheet() {
        UIView.animate(withDuration: 0.25, animations: {
            self.sheetView.transform = CGAffineTransform(translationX: 0, y: self.sheetView.frame.height)
            self.dimView.alpha = 0
        }, completion: { _ in
            self.dismiss(animated: false)
        })
    }
}
