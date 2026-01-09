//
//  BlyncWrapper.m
//  BlyncLightMenuApp
//
//  Created by Craig Carrier on 1/5/25.
//

// BlyncWrapper.mm
#import "BlyncWrapper.h"
#include "blynclightcontrol.h"  // Include the C++ header where FindDevices is declared

@implementation BlyncWrapper

+ (unsigned char)findDevices:(int *)pnNumberOfBlyncDevices {
    return FindDevices(pnNumberOfBlyncDevices);
}

+ (unsigned char)turnonredlight:(unsigned char)byDeviceIndex {
    return TurnOnRedLight(byDeviceIndex);
}

+ (unsigned char)turnofflight:(unsigned char)byDeviceIndex {
    return TurnOffLight(byDeviceIndex);
}

+ (int)turnonrgblights:(unsigned char)byDeviceIndex byRedLevel:(unsigned char)byRedLevel byGreenLevel:(unsigned char)byGreenLevel byBlueLevel:(unsigned char)byBlueLevel{
    return TurnOnRGBLights(byDeviceIndex, byRedLevel, byGreenLevel, byBlueLevel);
}

+ (Byte)getDeviceType:(unsigned char)byDeviceIndex {
    return asDeviceInfo[byDeviceIndex].byDeviceType;
}

+ (int)getDeviceUniqueId:(unsigned char)byDeviceIndex uniqueId:(unsigned int *)punDeviceId {
    return GetDeviceUniqueId(byDeviceIndex, punDeviceId);
}

// Static variables to hold the Swift blocks
static void(^hotPlugBlock)(void) = nil;
static void(^hotUnplugBlock)(void) = nil;

// C callback functions that call the Swift blocks
void OnUsbHidDeviceHotPlugCallback() {
    if (hotPlugBlock) {
        hotPlugBlock();
    }
}

void OnUsbHidDeviceHotUnPlugCallback() {
    if (hotUnplugBlock) {
        hotUnplugBlock();
    }
}

+ (void)registerHotPlugCallback:(void(^)(void))callback {
    hotPlugBlock = [callback copy];
    RegisterForOnUsbHidDeviceHotPlugCallBack(OnUsbHidDeviceHotPlugCallback);
}

+ (void)registerHotUnplugCallback:(void(^)(void))callback {
    hotUnplugBlock = [callback copy];
    RegisterForOnUsbHidDeviceHotUnPlugCallBack(OnUsbHidDeviceHotUnPlugCallback);
}

@end
