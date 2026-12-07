//
//  NotificationAdapterAlert.swift
//  ContractWriterUser
//
//  Created by Dharmani Apps on 06/01/26.
//

import Foundation
import UIKit
import BRYXBanner

class NotificationAlert {
    static var banner: Banner?

    static func NotificationAlert(titles: String) {
        banner?.dismiss()

        // BRYXBanner insets its content using the deprecated UIApplication.statusBarFrame,
        // which doesn't reflect the real safe area on Dynamic Island devices and often
        // returns 0, so the title ends up clipped under the notch/island. SafeAreaBanner
        // (see SafeAreaBanner.swift) fixes this once, on attach, by replacing Banner's
        // broken top constraint with one anchored to the real safe area.
        banner = SafeAreaBanner(title: "LTLC",subtitle: titles,image: UIImage(named: "logo"),backgroundColor: .white)
        banner?.dismissesOnTap = true
        banner?.tintColor = #colorLiteral(red: 0.1607843137, green: 0, blue: 0.4941176471, alpha: 1)
        banner?.titleLabel.textColor = .black
        banner?.textColor = .black
        if let imageView = banner?.imageView {
            imageView.backgroundColor = .clear
            imageView.layer.cornerRadius = 6
            imageView.clipsToBounds = true
            imageView.contentMode = .scaleAspectFit
            imageView.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                imageView.widthAnchor.constraint(equalToConstant: 40),
                imageView.heightAnchor.constraint(equalToConstant: 40)
            ])
        }
        banner?.show(duration: 2.0)
    }
}
