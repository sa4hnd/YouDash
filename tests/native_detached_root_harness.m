#import "YCPNative.h"

// Reproduces a process that iOS started before any window existed: the native
// root is loaded, the main window appears later, and nothing attaches the two.
@interface YTAppViewControllerImpl : UIViewController
@property(nonatomic, strong) UINavigationController *appNavigationController;
@end
@implementation YTAppViewControllerImpl
- (instancetype)init {
    if ((self = [super init]))
        self.appNavigationController = [[UINavigationController alloc] initWithRootViewController:[UIViewController new]];
    return self;
}
@end

void YCPBootstrapNativeScene(UIWindowScene *scene, UISceneSession *session, UISceneConnectionOptions *options) {}

@interface HarnessDelegate : UIResponder <UIApplicationDelegate>
@property(nonatomic, strong) UIWindow *mainWindow;
@property(nonatomic, strong) UIViewController *appViewController;
@end
@implementation HarnessDelegate
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)options {
    dispatch_async(dispatch_get_main_queue(), ^{
        YCPSurface *surface = YCPSurface.shared;
        NSCAssert(!YCPAttachDetachedNativeRoot(), @"Nothing to attach before a window exists");
        YTAppViewControllerImpl *native = [YTAppViewControllerImpl new];
        self.appViewController = native;
        NSCAssert(!YCPAttachDetachedNativeRoot(), @"A loaded root still needs a main window");

        self.mainWindow = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 600, 360)];
        UIWindow *car = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 600, 360)];
        [surface connectWindow:car];
        NSCAssert([surface ownsNativeController:native], @"Car window must receive the detached root");
        NSCAssert(native.view.window == car, @"Detached root must be visible in the car window");
        NSCAssert(!YCPAttachDetachedNativeRoot(), @"Must not attach a root that is already hosted");

        [surface disconnectWindow:car];
        NSCAssert(self.mainWindow.rootViewController == native, @"Disconnect must return the root to the main window");
        NSCAssert(!YCPAttachDetachedNativeRoot(), @"Must not replace an existing root");
        [surface connectWindow:car];
        NSCAssert([surface ownsNativeController:native], @"Reconnect must reuse the same root");
        NSLog(@"NATIVE_DETACHED_ROOT_TESTS_PASSED");
        exit(0);
    });
    return YES;
}
@end
int main(int argc, char **argv) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(HarnessDelegate.class)); }
}
