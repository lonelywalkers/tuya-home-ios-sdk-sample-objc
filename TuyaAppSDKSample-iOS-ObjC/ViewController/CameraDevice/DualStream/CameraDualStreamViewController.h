//
//  CameraDualStreamViewController.h
//  TuyaAppSDKSample-iOS-ObjC
//
//  Copyright (c) 2014-2024 Tuya Inc. (https://developer.tuya.com/)
//
//  演示同时拉取一台 IPC 设备的两路视频流（主码流 HD / 子码流 SD），
//  并支持一次点击各自截取一张时间戳最接近的图片，分别保存到本地。
//  不复用 CameraNewViewController/CameraDevice 的单流预览逻辑，
//  两者互不影响，不破坏原有单流预览/截图功能。

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface CameraDualStreamViewController : UIViewController

- (instancetype)initWithDeviceId:(NSString *)devId;

@end

NS_ASSUME_NONNULL_END
