//
//  UIImageView+ProfileImage.swift
//  ContractWriterUser
//

import UIKit
import SDWebImage

extension UIImageView {

    /// Loads a remote profile image only when it actually changed.
    ///
    /// - Skips the request when the image already on screen is the exact cached image for this URL,
    ///   so repeated profile API calls (e.g. on every `viewWillAppear`) don't reset/flicker the image.
    /// - When a reload is needed, the current image is used as the placeholder so the old photo
    ///   stays visible until the new one is ready instead of flashing the placeholder.
    func setProfileImage(from urlString: String?, placeholder: UIImage? = UIImage(named: "placeholder")) {
        guard let encoded = urlString?.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              !encoded.isEmpty,
              let url = URL(string: encoded) else {
            if image == nil { image = placeholder }
            return
        }

        let cacheKey = SDWebImageManager.shared.cacheKey(for: url)
        if let current = image,
           let cached = SDImageCache.shared.imageFromMemoryCache(forKey: cacheKey),
           current === cached {
            return
        }
        sd_setImage(with: url, placeholderImage: image ?? placeholder)
    }

    /// Puts a freshly uploaded image into SDWebImage's cache for its server URL, so every screen
    /// shows the new photo immediately (no re-download) — even if the backend reuses the same URL.
    static func cacheUploadedProfileImage(_ image: UIImage, for urlString: String?) {
        guard let encoded = urlString?.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: encoded) else { return }
        let cacheKey = SDWebImageManager.shared.cacheKey(for: url)
        SDImageCache.shared.store(image, forKey: cacheKey, completion: nil)
    }
}
