platform :ios, '15.0'

target 'ContractWriterUser' do
  # Comment the next line if you don't want to use dynamic frameworks
  use_frameworks!

  # Pods for ContractWriterUser
  pod 'SkyFloatingLabelTextField', '~> 3.0'
  pod 'MaterialComponents'
  pod 'IQKeyboardManagerSwift'
  pod 'SKCountryPicker', '2.0.2'
  pod 'Alamofire'
  pod 'SVProgressHUD'
  pod 'CCValidator'
  pod 'GoogleSignIn'
  pod 'Firebase'
  pod 'Firebase/Auth'
  pod 'Firebase/Firestore'
  # Crash & error reporting. Analytics is kept explicit because Crashlytics uses it
  # for crash-free-user metrics and breadcrumb logs in the Firebase console.
  pod 'Firebase/Crashlytics'
  pod 'Firebase/Analytics'

  target 'ContractWriterUserTests' do
    inherit! :search_paths
    # Pods for testing
  end

  target 'ContractWriterUserUITests' do
    # Pods for testing
  end

end
post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '15.0'
    end
  end
end

