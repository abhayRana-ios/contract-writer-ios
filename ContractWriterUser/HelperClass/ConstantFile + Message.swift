//
//  ConstantFile + Message.swift
//  Tektip
//
//  Created by Dharmani Apps on 02/05/25.
//

import Foundation
import UIKit
class Constant:NSObject{
    
//    static let baseUrl = "https://charlesh199.sg-host.com/api/"
    static let baseUrl = "https://ltlc.us/api/"
    
    static let deviceType = "Apple"
}

struct ApiName {
    static let serviceListApi = "serviceList"
    static let getDraftEstimateDataApi = "getDraftEstimateData"
    static let saveSelectedProjectTypeApi = "saveSelectedProjectType"
    static let removeSelectedProjectTypeApi = "removeSelectedProjectType"
    static let getRoomDetailApi = "getRoomDetail"
    static let getUserContractOrEstimateRoomDetailApi = "getUserContractOrEstimateRoomDetail"
    static let serviceCategoryTypeListApi = "serviceCategoryTypeList"
    static let roomListApi = "getRooms"
}

struct RoleType {
    static let Organizer = "organization"
    static let User = "client"
}

class ConstantStringMsg:NSObject{
    static let appName = "LTLC"
    static let wrongMessage = "Something went wrong"
    static let OkTitle = "OK"
    static let networkError = "Please check your internet connection!"
    static let networkBlockedError = "Network error, try changing to other network"
    static let CancelTitle = "Cancel"
    static let DoneTitle = "Done"
    static let appleTitle = "Apple Sign-In"
    static let errorTitle = "ERROR"
    static let firstName = "Please enter your first name" //
    static let username = "Please enter username" //
    static let name = "Please enter name" //

    static let reminder = "Please enter reminder title" //
    static let addtask = "Please enter task title" //
    static let event = "Please enter event title" //
    static let loactions = "Please enter locations name" //

    static let announceTitle = "Please enter announces" //
    static let selectDate = "Please select date" //
    static let selectstartDate = "Please select start date" //
    static let selectendDate = "Please select end date" //
    static let latlong = "Please get user location." //

    static let selectTime = "Please select time" //
    static let selectstartTime = "Please select start time" //
    static let selectendTime = "Please select end time" //

    static let reminderFor = "Please select reminder text" //
    static let taskFor = "Please select task" //

    static let selectRepeat = "Please select repeat content" //

    static let firstNameValid = "First name contains invalid characters like numbers and special characters. Please use only permitted characters."//
    static let userNameValid = "Name can only include letters, numbers, dots (.) or underscores (_), with no spaces or special symbols."//
    static let firstNameCount = "First name should not exceed 25 characters."//
    static let usernameCount = "Username should not exceed 25 characters."//
    static let lastNameCount = "Last name should not exceed 25 characters."//

    static let lastNameValid = "Last name contains invalid characters like numbers and special characters. Please use only permitted characters."//
    static let NameValid = "First name contains invalid characters like numbers and special characters. Please use only permitted characters."//
    static let truckNumber = "Please enter your truck number"
    static let dLNumber = "Please enter DL number"
    static let currentPassword = "Please enter your current password" //
    static let newPassword = "Please enter your new password"//
    static let confirmNewPassword = "Please re-enter your new password."//
    static let reMatchPassword = "Confirm Password must match the Password."//
    static let oldMatchPassword = "The new password cannot be the same as the current password."//
    static let lastName = "Please enter your last name"//
    static let emailAddress = "Please enter your email address."//
    static let validEmailAddress = "Please enter a valid email address."//
    static let password = "Please enter your password" //
    static let confirmpassword = "Please re-enter your password" //
    static let dateofBirth = "Please select your date of birth" //
    static let phone = "Please enter your phone number to continue."
    static let verifyPhone = "Please verify phone number then next to proceed."

    static let phoneValid = "Please enter a valid phone number."//
    static let validpassword = "Password must be at least 8 characters long."//
    static let validCountpassword = "Password must not exceed maximum 20 charcters"
    static let validProperpassword = "Password must contain an uppercase letter, a lowercase letter, a number, and a special character."
    
    static let validSignature = "Please add signature to accept."
    static let termCondition = "Please agree to the terms and conditions."//
    static let internetConnection = "No internet connection. Please check your network and try again."
    static let slowConnection = "Your connection is too slow. Please check your network signal and try again."
    static let success = 200
    static let unauthorized = 401
    static let unlogin = 403
}

