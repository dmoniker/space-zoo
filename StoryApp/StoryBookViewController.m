//
//  StoryBookViewController.m
//  Story Book App project www.CodeStore.co.uk
//
//  Created by Chris Mayer on 23/08/2010.
//

#import "StoryBookViewController.h"
#import <AudioToolbox/AudioToolbox.h>

#define SYSTEM_VERSION_EQUAL_TO(v) ([[[UIDevice currentDevice] systemVersion] compare:v options:NSNumericSearch] == NSOrderedSame)
#define SYSTEM_VERSION_GREATER_THAN(v) ([[[UIDevice currentDevice] systemVersion] compare:v options:NSNumericSearch] == NSOrderedDescending)
#define SYSTEM_VERSION_GREATER_THAN_OR_EQUAL_TO(v)  ([[[UIDevice currentDevice] systemVersion] compare:v options:NSNumericSearch] != NSOrderedAscending)
#define SYSTEM_VERSION_LESS_THAN(v) ([[[UIDevice currentDevice] systemVersion] compare:v options:NSNumericSearch] == NSOrderedAscending)
#define SYSTEM_VERSION_LESS_THAN_OR_EQUAL_TO(v) ([[[UIDevice currentDevice] systemVersion] compare:v options:NSNumericSearch] != NSOrderedDescending)

static const CGFloat kDesignWidth = 568.0;
static const CGFloat kDesignHeight = 320.0;
static const CGFloat kTextLayerDesignHeight = 300.0;
static const CGFloat kMenuDesignWidth = 240.0;
static const CGFloat kMenuDesignHeight = 264.0;
// Set to NO to restore the previous stretch-to-fill page layout.
static const BOOL kUseAspectFillStageLayout = YES;

@interface StoryBookViewController ()

- (void)configureScreenLayout;
- (void)configureAudioSession;
- (void)applySavedSettings;
- (void)startPageAudio;
- (CGRect)landscapeBounds;
- (CGRect)pageFrameWithXOffset:(CGFloat)xOffset includeXShift:(BOOL)includeXShift;
- (CGRect)pageFrameWithXOffset:(CGFloat)xOffset designY:(CGFloat)designY designHeight:(CGFloat)designHeight includeXShift:(BOOL)includeXShift;
- (CGFloat)textLayerDesignYForPage:(int)page;
- (CGRect)textLayerFrameForPage:(int)page;
- (CGRect)starfieldFrame;
- (UIImage *)imageFromBundleResource:(NSString *)resource ofType:(NSString *)type;
- (CGImageRef)starfieldCGImage CF_RETURNS_RETAINED;
- (void)configureImageViewsForMemory;
- (BOOL)loadAudioPlayer:(AVAudioPlayer * __strong *)player fromResource:(NSString *)resource;

@end

static CGImageRef StarfieldCGImage;
static CGFloat stageOriginX = 0.0;
static CGFloat stageOriginY = 0.0;
static CGFloat stageWidth = 0.0;
static CGFloat stageHeight = 0.0;
static CGFloat stageUniformScale = 1.0;

@implementation StoryBookViewController

CALayer* layer;
CALayer* layer2;
CALayer* textLayer;
BOOL blinkOn = NO;
BOOL openClosed = NO;
BOOL pageForward = YES;
BOOL playNarr = YES;
bool chimeOn = NO;
BOOL hasLaidOutPages = NO;
BOOL hasStartedAudio = NO;
int cachedLayoutWidth = 0;
int cachedLayoutHeight = 0;
UIImageView* thisView;
UIImageView* thatView;
float screenBounds;
NSString *iPhone4 = @"";
int bookedPage;

@ synthesize pageNum, chimeOn, playNarr, playSound;

- (CGRect)landscapeBounds {
    CGRect bounds = self.view.bounds;
    if (bounds.size.width < bounds.size.height) {
        bounds = CGRectMake(0, 0, bounds.size.height, bounds.size.width);
    }
    return bounds;
}

- (CGRect)pageFrameWithXOffset:(CGFloat)xOffset includeXShift:(BOOL)includeXShift {
    return [self pageFrameWithXOffset:xOffset designY:0 designHeight:kDesignHeight includeXShift:includeXShift];
}

- (CGRect)pageFrameWithXOffset:(CGFloat)xOffset designY:(CGFloat)designY designHeight:(CGFloat)designHeight includeXShift:(BOOL)includeXShift {
    CGFloat xShift = includeXShift ? xshift : 0.0;
    if (!kUseAspectFillStageLayout) {
        CGFloat frameHeight = designHeight;
        if (designHeight == kDesignHeight) {
            frameHeight = screenheight;
        } else if (designHeight == (kDesignHeight - 20.0)) {
            frameHeight = screenheight - 20;
        }
        return CGRectMake(xOffset + xShift, designY - crop, screenwidth, frameHeight);
    }
    return CGRectMake(stageOriginX + xOffset + xShift,
                      stageOriginY + designY * stageUniformScale,
                      stageWidth,
                      designHeight * stageUniformScale);
}

- (CGFloat)textLayerDesignYForPage:(int)page {
    if (page == 1 || page == 6 || page == 9 || page == 10 || page == 14 || page == 15 || page == 17 || page == 18 || page == 19 || page == 24 || page == 25 || page == 26 || page == 27 || page == 28 || page == 30 || page == 31 || page == 33 || page == 35 || page == 38 || page == 40 || page == 46 || page >= 55) {
        return 0.0;
    }
    return 20.0;
}

- (CGRect)textLayerFrameForPage:(int)page {
    CGFloat designY = [self textLayerDesignYForPage:page];
    if (!kUseAspectFillStageLayout) {
        return [self pageFrameWithXOffset:0 designY:designY designHeight:kTextLayerDesignHeight includeXShift:NO];
    }

    CGRect bounds = [self landscapeBounds];
    CGFloat fitScale = MIN(bounds.size.width / kDesignWidth, bounds.size.height / kDesignHeight);
    CGFloat fitWidth = kDesignWidth * fitScale;
    CGFloat fitHeight = kDesignHeight * fitScale;
    CGFloat fitOriginX = (bounds.size.width - fitWidth) / 2.0;
    CGFloat fitOriginY = (bounds.size.height - fitHeight) / 2.0;

    return CGRectMake(fitOriginX,
                      fitOriginY + designY * fitScale,
                      fitWidth,
                      kTextLayerDesignHeight * fitScale);
}

- (CGRect)starfieldFrame {
    if (!kUseAspectFillStageLayout) {
        return CGRectMake(-740.0, -897.0, 1920.0, 1200.0);
    }
    return CGRectMake(stageOriginX + (-740.0) * stageUniformScale,
                      stageOriginY + (-897.0) * stageUniformScale,
                      1920.0 * stageUniformScale,
                      1200.0 * stageUniformScale);
}

- (void)configureScreenLayout {
    CGRect bounds = [self landscapeBounds];
    screenBounds = bounds.size.width;
    screenwidth = (int)bounds.size.width;
    screenheight = (int)bounds.size.height;
    crop = 0;

    if (kUseAspectFillStageLayout) {
        CGFloat fitScaleX = bounds.size.width / kDesignWidth;
        CGFloat fitScaleY = bounds.size.height / kDesignHeight;
        stageUniformScale = MAX(fitScaleX, fitScaleY);
        stageWidth = kDesignWidth * stageUniformScale;
        stageHeight = kDesignHeight * stageUniformScale;
        stageOriginX = (bounds.size.width - stageWidth) / 2.0;
        stageOriginY = (bounds.size.height - stageHeight) / 2.0;
        self.view.clipsToBounds = YES;
    } else {
        stageUniformScale = 1.0;
        stageWidth = bounds.size.width;
        stageHeight = bounds.size.height;
        stageOriginX = 0.0;
        stageOriginY = 0.0;
    }

    CGFloat scaleX = bounds.size.width / kDesignWidth;
    CGFloat scaleY = bounds.size.height / kDesignHeight;

    if (bounds.size.width <= 480.0f) {
        iPhone4 = @"_4_";
    } else {
        iPhone4 = @"";
    }

    buttonMenu.frame = CGRectMake(489.0f * scaleX, 281.0f * scaleY, 82.0f * scaleX, 30.0f * scaleY);
    scrollviewMenu.frame = CGRectMake(335.0f * scaleX, 25.0f * scaleY, kMenuDesignWidth * scaleX, kMenuDesignHeight * scaleY);

    CGFloat menuScaleX = scrollviewMenu.bounds.size.width / kMenuDesignWidth;
    CGFloat menuScaleY = scrollviewMenu.bounds.size.height / kMenuDesignHeight;
    labelPageNumber.frame = CGRectMake(25.0f * menuScaleX, 13.0f * menuScaleY, 188.0f * menuScaleX, 31.0f * menuScaleY);
    sliderPage.frame = CGRectMake(18.0f * menuScaleX, 44.0f * menuScaleY, 204.0f * menuScaleX, 29.0f * menuScaleY);
    sharePrintShowHide.frame = CGRectMake(20.0f * menuScaleX, 81.0f * menuScaleY, 200.0f * menuScaleX, 42.0f * menuScaleY);
    buttonAppLink.frame = CGRectMake(20.0f * menuScaleX, 130.0f * menuScaleY, 200.0f * menuScaleX, 42.0f * menuScaleY);
    buttonSoundOn.frame = CGRectMake(19.0f * menuScaleX, 180.0f * menuScaleY, 200.0f * menuScaleX, 42.0f * menuScaleY);
    scrollviewMenu.contentSize = scrollviewMenu.bounds.size;

    imageLayer.frame = [self pageFrameWithXOffset:0 includeXShift:YES];
    if (layer) {
        layer.frame = [self starfieldFrame];
    }
    if (textLayer) {
        textLayer.frame = [self textLayerFrameForPage:pageNum];
    }
}

- (void)configureImageViewsForMemory {
    imageCurrent.backgroundColor = [UIColor clearColor];
    imageNext.backgroundColor = [UIColor clearColor];
    imageLayer.backgroundColor = [UIColor clearColor];
    imageLayer4.backgroundColor = [UIColor clearColor];
    layerRotateCurrent.backgroundColor = [UIColor clearColor];
    layerRotateNext.backgroundColor = [UIColor clearColor];
    layerAnimation2Current.backgroundColor = [UIColor clearColor];
    layerAnimation2Next.backgroundColor = [UIColor clearColor];
}

- (UIImage *)imageFromBundleResource:(NSString *)resource ofType:(NSString *)type {
    if (resource.length == 0) {
        return nil;
    }
    NSString *path = [[NSBundle mainBundle] pathForResource:resource ofType:type];
    if (!path) {
        return nil;
    }
    return [UIImage imageWithContentsOfFile:path];
}

- (CGImageRef)starfieldCGImage {
    if (StarfieldCGImage) {
        return (CGImageRef)CFRetain(StarfieldCGImage);
    }
    UIImage *image = [self imageFromBundleResource:@"starfieldLarge" ofType:@"png"];
    if (!image) {
        return NULL;
    }
    StarfieldCGImage = CGImageRetain(image.CGImage);
    return (CGImageRef)CFRetain(StarfieldCGImage);
}

- (BOOL)loadAudioPlayer:(AVAudioPlayer * __strong *)player fromResource:(NSString *)resource {
    *player = nil;
    if (resource.length == 0) {
        return NO;
    }
    NSString *audioPath = [[NSBundle mainBundle] pathForResource:resource ofType:@"mp3"];
    if (!audioPath) {
        return NO;
    }
    // Files use a .mp3 extension but are AAC in an M4A container; initWithData
    // sniffs the format while initWithContentsOfURL rejects the extension mismatch.
    NSData *audioData = [NSData dataWithContentsOfFile:audioPath options:NSDataReadingMappedIfSafe error:nil];
    if (!audioData) {
        return NO;
    }
    NSError *audioError = nil;
    AVAudioPlayer *loadedPlayer = [[AVAudioPlayer alloc] initWithData:audioData error:&audioError];
    if (!loadedPlayer) {
        return NO;
    }
    *player = loadedPlayer;
    return YES;
}

- (void)configureAudioSession {
    AVAudioSession *audioSession = [AVAudioSession sharedInstance];
    NSError *audioError = nil;
    [audioSession setCategory:AVAudioSessionCategoryPlayback
                         mode:AVAudioSessionModeDefault
                      options:AVAudioSessionCategoryOptionMixWithOthers
                        error:&audioError];
    [audioSession setActive:YES error:&audioError];
}

- (void)applySavedSettings {
    if (playNarr) {
        appButtonText = @"Voices Off";
        [buttonAppLink setTitle:@"Voices Off" forState:UIControlStateNormal];
    } else {
        appButtonText = @"Voices On";
        [buttonAppLink setTitle:@"Voices On" forState:UIControlStateNormal];
    }

    if (playSound) {
        [sharePrintShowHide setTitle:@"Sound Off" forState:UIControlStateNormal];
    } else {
        [sharePrintShowHide setTitle:@"Sound On" forState:UIControlStateNormal];
    }

    if (chimeOn) {
        [buttonSoundOn setTitle:@"Page Turn Off" forState:UIControlStateNormal];
    } else {
        [buttonSoundOn setTitle:@"Page Turn On" forState:UIControlStateNormal];
    }
}

- (void)startPageAudio {
    [self loadAudio];
    if (!playSound) {
        return;
    }
    if (Audio1) {
        [Audio1 play];
    }
    if (playNarr && Audio2) {
        Audio2.currentTime = 0;
        if (pageNum == 6 || pageNum == 23 || pageNum == 54) {
            [Audio2 playAtTime:Audio2.deviceCurrentTime];
        } else {
            [Audio2 playAtTime:Audio2.deviceCurrentTime + 1.6];
        }
    }
}

- (BOOL)prefersStatusBarHidden
{
    return YES;
}

- (void)viewDidLoad {
    NSDictionary *dictionary = [NSDictionary dictionaryWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"DefaultUserDefaults" ofType:@"plist"]];
    
    NSNumber *myNum1 = [NSNumber numberWithInt:1];
    NSNumber *myNum2 = [NSNumber numberWithInt:1];
    NSNumber *myNum3 = [NSNumber numberWithInt:0];
    
    NSArray *keys = [NSArray arrayWithObjects:@"savedSound",@"savedNarr",@"savedChime", nil];
    NSArray *objects = [NSArray arrayWithObjects:myNum1, myNum2, myNum3, nil];
    dictionary = [NSDictionary dictionaryWithObjects:objects forKeys:keys];
    
    
    NSUserDefaults  *userDefaults = [NSUserDefaults standardUserDefaults];
    [userDefaults registerDefaults:dictionary];

    pageCount = 57;
    pageNum = 1;
    bookedPage = pageNum;
    chimeOn = [userDefaults integerForKey:@"savedChime"] != 0;
    playNarr = [userDefaults integerForKey:@"savedNarr"] != 0;
    playSound = [userDefaults integerForKey:@"savedSound"] != 0;
    [self applySavedSettings];

    transitiontype=2; //slide
    
    [self configureAudioSession];
    [self configureImageViewsForMemory];
    
	//load a page
	[self loadPage];
    
	pageturn=YES;
    
    //Setup slider in menu for correct page values
	[sliderPage setMinimumValue:1];
	[sliderPage setMaximumValue:pageCount];
	sliderPage.value=pageNum;
    
    //Put images into place for animated startup
    
    [self performSelector:@selector(loadRotation) withObject:nil afterDelay:0.0];
    pageForward = YES;
    
    [super viewDidLoad];
	
}


-(IBAction)sliderInput{
    //Respond to input from page selection slider
    jumppage = (int)lround(sliderPage.value);
    
    NSString *sliderString = [[NSString alloc] initWithFormat:@"Page %d of %d",jumppage,pageCount];
    labelPageNumber.text=sliderString;
    //if (jumppage==1) labelPageNumber.text=@"Start";
    //if (jumppage==pageCount) labelPageNumber.text=@"End";
}

-(IBAction)sliderDone{
    pageForward = YES;
   
    //Respond to selection on page selection slider
	pageNum=jumppage;
    NSLog(@"PAgeJump %d",jumppage);
    
    if(playSound){
        playSound = NO;
        [self loadAudio];
        [Audio1 play];
        playSound = YES;
        
    }
    
    if (playNarr && playSound)//
    {
        Audio2.currentTime=0;
        if(pageNum==6 || pageNum==23 || pageNum==54)[Audio2 playAtTime: Audio2.deviceCurrentTime];
        else [Audio2 playAtTime: Audio2.deviceCurrentTime + 1.6];
    }
    
    [self performSelector:@selector(instantTurn)];

    
//    [self performSelector:@selector(pageFW)];
//    
//    [layerAnimation2Next.layer removeAllAnimations];
//    [layerAnimation2Current.layer removeAllAnimations];
//    
//    
//	//first load the current page into the current on-screen imageview
//	pageFilename = [NSString stringWithFormat:@"page%d",pageNum-1];
//     if(screenBounds==480.00) pageFilename = [NSString stringWithFormat:@"page%d_4_",pageNum-1];
//	pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"jpg"];
//	imageCurrent.image = [UIImage imageWithContentsOfFile:pathFilename];
//	//then load the next page into the off-screen imageview
//	[self loadPage];
//    
//    //then load overlay foreground image still
//    pageFilename = [NSString stringWithFormat:@"page%d_layer_3%@",pageNum-1,iPhone4];
//    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
//    layerRotateCurrent.image = [UIImage imageWithContentsOfFile:pathFilename];
//    pageFilename = [NSString stringWithFormat:@"page%d_layer_3%@",pageNum,iPhone4];
//    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
//    layerRotateNext.image = [UIImage imageWithContentsOfFile:pathFilename];
//    pageFilename = [NSString stringWithFormat:@"page%d_layer_2%@",pageNum,iPhone4];
//    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
//    layerAnimation2Current.image = [UIImage imageWithContentsOfFile:pathFilename];
//    pageFilename = [NSString stringWithFormat:@"page%d_layer_2%@",pageNum,iPhone4];
//    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
//    layerAnimation2Next.image = [UIImage imageWithContentsOfFile:pathFilename];
//    
//	
//    imageNext.frame=CGRectMake(screenwidth+xshift,0-crop,screenwidth,screenheight);//+(crop*2));
//    imageCurrent.frame=CGRectMake(0+xshift,0-crop,screenwidth,screenheight);//+(crop*2));
//    layerRotateNext.frame=CGRectMake(screenwidth+xshift,0-crop,screenwidth,screenheight);
//    layerAnimation2Next.frame=CGRectMake(screenwidth+xshift,0-crop,screenwidth,screenheight);
//    layerRotateCurrent.frame=CGRectMake(0,0-crop,screenwidth,screenheight);
//    layerAnimation2Current.frame=CGRectMake(0,0-crop,screenwidth,screenheight);
//    
//    pageturn=NO;
//	//animate the transition between photos
//	[self performSelector:@selector(turnComplete) withObject:nil afterDelay:0.6];
//	[UIView beginAnimations:nil context:NULL];
//	[UIView setAnimationDuration:0.0];
//	
//    imageNext.frame=CGRectMake(0+xshift,0-crop,screenwidth,screenheight);//+(crop*2));
//    imageCurrent.frame=CGRectMake(0+xshift-screenwidth,0-crop,screenwidth,screenheight);//+(crop*2));
//    layerRotateNext.frame=CGRectMake(0,0-crop,screenwidth,screenheight);
//    layerAnimation2Next.frame=CGRectMake(0,0-crop,screenwidth,screenheight);
//    layerRotateCurrent.frame=CGRectMake(-screenwidth,0-crop,screenwidth,screenheight);
//    layerAnimation2Current.frame=CGRectMake(-screenwidth,0-crop,screenwidth,screenheight);
//    
//    textLayer.contents = nil;
//    
//	[UIView commitAnimations];
//	//[self performSelector:@selector(loadLayer) withObject:nil afterDelay:0.6];
//    //NSLog(@"page: %d",pageNum);
//    
//    //elevator up
//    if(pageNum==5){
//        [self performSelector:@selector(elevatorUp) withObject:nil afterDelay:1.6];
//    }
//    
//    //credits
//    if(pageNum==57){
//        layerAnimation2Next.frame=CGRectMake(0,100,screenwidth,1664);
//        [self performSelector:@selector(credits) withObject:nil];
//    }
//    
//    //rotating space station
//    if(pageNum==13 || pageNum==20 || pageNum==54){
//        [self performSelector:@selector(rotatingStation) withObject:nil afterDelay:.6];
//    }
//	
//    //rotating pod eject
//    if(pageNum==35){
//        [self performSelector:@selector(podEject) withObject:nil afterDelay:.1];
//    }
    
}


-(void)loadPage{
    imageLayer4.image = nil;
    layer.hidden = YES;
    layer2.hidden = YES; //tapLayer
    
    //show starfield rotating
    if (pageNum==1 || (pageNum > 10 && pageNum < 13) ||  pageNum==14  ||  pageNum==15  ||  pageNum==21 || pageNum==22 || pageNum==24  || pageNum>54 ) {
        layer.hidden = NO;
    }
    //show still starfield
    else if ( pageNum==9 || pageNum==10 ||  pageNum==13 || (pageNum > 33 && pageNum < 55) ||  pageNum==20  ||  pageNum==25 || pageNum==27 ||  pageNum==28  ||  pageNum==29  ||  pageNum==31 || pageNum==32 ) {
        CGImageRef starfieldImage = [self starfieldCGImage];
        if (starfieldImage) {
            imageLayer4.image = [UIImage imageWithCGImage:starfieldImage];
            CGImageRelease(starfieldImage);
        } else {
            imageLayer4.image = nil;
        }
        imageLayer4.hidden = (imageLayer4.image == nil);
        
        [imageLayer4 setFrame:[self starfieldFrame]];
    }
    
	//Generate a filename and path to load the page image file
	pageFilename = [NSString stringWithFormat:@"page%d",pageNum];
    if (iPhone4.length > 0) pageFilename = [NSString stringWithFormat:@"page%d_4_",pageNum];
	//load the file into an imageview, ready to display
	imageNext.image = [self imageFromBundleResource:pageFilename ofType:@"jpg"];
    sliderPage.value=pageNum;
    
    NSString *sliderString = [[NSString alloc] initWithFormat:@"Page %d of %d",pageNum,pageCount];
    labelPageNumber.text=sliderString;
    
    //if (pageNum==1) labelPageNumber.text=@"Start";
    // if (pageNum==pageCount) labelPageNumber.text=@"End";
    if (scrollviewMenu.hidden==NO) [self menuShowHide];
    
}

-(void)loadLayer{
    pageFilename = [NSString stringWithFormat:@"page%d_layer",pageNum];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
    if (!pathFilename) {
        return;
    }

    if (textLayer) {
        [textLayer removeFromSuperlayer];
        textLayer = nil;
    }

    textLayer = [CALayer layer];

    [textLayer setFrame:[self textLayerFrameForPage:pageNum]];
    UIImage *layerImage = [self imageFromBundleResource:pageFilename ofType:@"png"];
    textLayer.contents = (id)layerImage.CGImage;
        
    [self.view.layer insertSublayer:textLayer atIndex:100];
        
    CABasicAnimation* animation = [CABasicAnimation animationWithKeyPath:@"opacity"];
    [animation setDuration:0.3];
    [animation setFromValue:[NSNumber numberWithFloat:0.3]];
    [animation setToValue:[NSNumber numberWithFloat:1]];
    [textLayer addAnimation:animation forKey:nil];
}

-(void)loadRotation{
    //starfield rotation
    layer = [CALayer layer];
    
	[layer setFrame:[self starfieldFrame]];
    CGImageRef starfieldImage = [self starfieldCGImage];
    layer.contents = (__bridge id)starfieldImage;
    CGImageRelease(starfieldImage);
    
	[self.view.layer insertSublayer:layer atIndex:3];
    
    CABasicAnimation* animation = [CABasicAnimation animationWithKeyPath:@"transform.rotation"];
    [animation setDuration:300.0];
    [animation setRepeatCount:INT_MAX];
    [animation setFromValue:[NSNumber numberWithFloat:0.0]];
    [animation setToValue:[NSNumber numberWithFloat:-M_PI * 2.0]];
    [layer addAnimation:animation forKey:nil];
    
}

-(void)loadTapAnimation{
    
    //do something here
    
}

-(IBAction)menuShowHide{
    //Show or hide the menu when user taps the menu button
    if (menu==YES){
        menu=NO;
        scrollviewMenu.hidden=YES;
        //[buttonMenu setTitle:@"Menu" forState:UIControlStateNormal];
        
    }else{
        menu=YES;
        scrollviewMenu.hidden=NO;
        //[buttonMenu setTitle:@"Hide" forState:UIControlStateNormal];
    }
}

- (void)loadAudio{
    //clear currently loaded audio files
    if (playSound==NO || pageNum==1 || pageNum==2 || pageNum==6 || pageNum==7 || pageNum==8 || pageNum==11 || pageNum==14 || pageNum==24 || pageNum==28 || pageNum==36 || pageNum==47 || pageNum==52 || pageNum==54 || pageNum==57 ){
        Audio1 = nil;
        
        //Load background music MP3 (confusingly called narrate!)
        audioFilename = [NSString stringWithFormat:@"page%d_narrate", pageNum];
        if (pageNum>2 && pageNum < 6) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 2];
        } else if (pageNum >8 && pageNum < 11) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 8];
        } else if (pageNum >10 && pageNum < 14) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 1];
        } else if (pageNum >14 && pageNum < 24) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 14];
        } else if (pageNum >24 && pageNum < 28) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 24];
        } else if (pageNum >28 && pageNum < 36) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 28];
        } else if (pageNum > 36 && pageNum < 47) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 36];
        } else if (pageNum > 47 && pageNum < 52) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 47];
        } else if (pageNum > 52 && pageNum < 54) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 52];
        } else if (pageNum > 54 && pageNum < 57) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 54];
        } else if (pageNum == 57) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 57];
        }
        
        if ([self loadAudioPlayer:&Audio1 fromResource:audioFilename]) {
            if(pageNum < 57) Audio1.numberOfLoops = -1;
            else Audio1.numberOfLoops = 0;
            
            if (pageNum == 57) Audio1.volume = 1.0;
            else if (pageNum == 52 || pageNum == 53) Audio1.volume = 0.25;
            else Audio1.volume = 0.4;
        }
    }
    Audio2 = nil;
    
    //Load narration MP3 (confusingly called tap!)
    audioFilename = [NSString stringWithFormat:@"page%d_tap", pageNum];
    if ([self loadAudioPlayer:&Audio2 fromResource:audioFilename]) {
        Audio2.numberOfLoops = 0;
        Audio2.volume = 1.0;
    }
    
    if (Audio1) [Audio1 prepareToPlay];
    if (Audio2) {
        if (chimeOn) [Audio2 setDelegate:(id)self];
        [Audio2 prepareToPlay];
    }

}

- (void)audioPlayerDidFinishPlaying:(AVAudioPlayer *)player successfully:(BOOL)flag {
    //Load narration MP3 (confusingly called tap!)
    if ([self loadAudioPlayer:&Audio3 fromResource:@"bambooChimeNew"]) {
        Audio3.numberOfLoops = 0;
        Audio3.volume = 0.3;
        [Audio3 prepareToPlay];
        if (pageNum==23 || pageNum==24) {
            [Audio3 playAtTime: Audio3.deviceCurrentTime];
        } else {
            [Audio3 playAtTime: Audio3.deviceCurrentTime + 1];
        }
    }
}

//RANDOM BLINKING ALGORITHM
- (void)fireMethod:(id)sender{
    int randNum;
    randNum = rand() % 15 + 1;//arc4random();  //set the random no acc. to your requirement
    //if(blinkOn)[self blink];
    if(blinkOn)[self  performSelector:@selector(blink) withObject:nil afterDelay:2];
    if(blinkOn)[self  performSelector:@selector(blink) withObject:nil afterDelay:2.2];
    if(blinkOn)[self  performSelector:@selector(fireMethod:) withObject:nil afterDelay:randNum];
}

-(void)blink{
    if (!openClosed){
        [layerAnimation2Current setHidden:YES];
        [layerAnimation2Next setHidden:YES];
        openClosed = YES;
    }
    else{
        [layerAnimation2Current setHidden:NO];
        [layerAnimation2Next setHidden:NO];
        openClosed = NO;
    }
}

-(void)elevatorUp{
    if(pageForward)thisView = layerAnimation2Next;
    else thisView = layerAnimation2Current;
    [UIView animateWithDuration:0.05 animations:^{
        //Move the image view up (elevator)
        thisView.frame = [self pageFrameWithXOffset:0 designY:-600 designHeight:kDesignHeight includeXShift:NO];
    }];
}

-(void)credits{
    if(pageForward)thisView = layerAnimation2Next;
    else thisView = layerAnimation2Current;

    [UIView animateWithDuration:100.0
                          delay:1.0
                        options:UIViewAnimationOptionCurveLinear
                     animations:^{
        thisView.frame = [self pageFrameWithXOffset:0 designY:-1484 designHeight:1664 includeXShift:NO];
    } completion:nil];
}

-(void)rotatingStation{
    if(pageForward)thisView = layerAnimation2Next;
    else thisView = layerAnimation2Current;
    CABasicAnimation* animation = [CABasicAnimation animationWithKeyPath:@"transform.rotation"];
    [animation setDuration:100.0];
    [animation setRepeatCount:INT_MAX];
    [animation setFromValue:[NSNumber numberWithFloat:0.0]];
    [animation setToValue:[NSNumber numberWithFloat:-M_PI * 2.0]];
    [thisView.layer addAnimation:animation forKey:nil];
}

-(void)podEject{
    if(pageForward)thisView = layerAnimation2Next;
    else thisView = layerAnimation2Current;
    CABasicAnimation* animation2 = [CABasicAnimation animationWithKeyPath:@"transform.scale.x"];
    [animation2 setDuration:60.0];
    [animation2 setRepeatCount:0];
    [animation2 setFromValue:[NSNumber numberWithFloat:1]];
    [animation2 setToValue:[NSNumber numberWithFloat:0]];
    animation2.removedOnCompletion = NO;
    animation2.fillMode = kCAFillModeForwards;
    animation2.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
    [thisView.layer addAnimation:animation2 forKey:nil];
    CABasicAnimation* animation3 = [CABasicAnimation animationWithKeyPath:@"transform.scale.y"];
    [animation3 setDuration:60.0];
    [animation3 setRepeatCount:0];
    [animation3 setFromValue:[NSNumber numberWithFloat:1]];
    [animation3 setToValue:[NSNumber numberWithFloat:0]];
    animation3.fillMode = kCAFillModeForwards;
    animation3.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
    animation3.removedOnCompletion = NO;
    [thisView.layer addAnimation:animation3 forKey:nil];
}

-(void)instantTurn{
    pageForward = YES;
    
    [layerAnimation2Next.layer removeAllAnimations];
    [layerAnimation2Current.layer removeAllAnimations];
	
    if (pageNum > 1) {
        pageFilename = [NSString stringWithFormat:@"page%d",pageNum-1];
        if (iPhone4.length > 0) pageFilename = [NSString stringWithFormat:@"page%d_4_",pageNum-1];
        pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"jpg"];
        imageCurrent.image = [UIImage imageWithContentsOfFile:pathFilename];
    } else {
        imageCurrent.image = nil;
    }
	
	[self loadPage];
    
    if (pageNum > 1) {
        pageFilename = [NSString stringWithFormat:@"page%d_layer_3%@",pageNum-1,iPhone4];
        pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
        layerRotateCurrent.image = [UIImage imageWithContentsOfFile:pathFilename];
        pageFilename = [NSString stringWithFormat:@"page%d_layer_2%@",pageNum-1,iPhone4];
        pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
        layerAnimation2Current.image = [UIImage imageWithContentsOfFile:pathFilename];
    } else {
        layerRotateCurrent.image = nil;
        layerAnimation2Current.image = nil;
    }

    pageFilename = [NSString stringWithFormat:@"page%d_layer_3%@",pageNum,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
    layerRotateNext.image = [UIImage imageWithContentsOfFile:pathFilename];
    pageFilename = [NSString stringWithFormat:@"page%d_layer_2%@",pageNum,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
    layerAnimation2Next.image = [UIImage imageWithContentsOfFile:pathFilename];
	
    imageNext.frame = [self pageFrameWithXOffset:0 includeXShift:YES];
    imageCurrent.frame = [self pageFrameWithXOffset:-stageWidth includeXShift:YES];
    layerRotateNext.frame = [self pageFrameWithXOffset:0 includeXShift:NO];
    layerRotateCurrent.frame = [self pageFrameWithXOffset:-stageWidth includeXShift:NO];
    layerAnimation2Next.frame = [self pageFrameWithXOffset:0 includeXShift:NO];
    layerAnimation2Current.frame = [self pageFrameWithXOffset:-stageWidth includeXShift:NO];
    
    if (textLayer) {
        [textLayer removeFromSuperlayer];
        textLayer = nil;
    }
    
    if (pageNum == 6 || pageNum == 36) {
        layerAnimation2Current.image = nil;
    }
    
	[self loadLayer];
    
    
    //elevator
    if(pageNum==5){
        [self performSelector:@selector(elevatorUp) withObject:nil afterDelay:1.6];
    }
    
    //credits
    if(pageNum==57){
        layerAnimation2Next.frame = [self pageFrameWithXOffset:0 designY:150 designHeight:1664 includeXShift:NO];
        //layerAnimation2Current.frame=CGRectMake(-screenwidth,0-crop,screenwidth,1664);
        [self performSelector:@selector(credits) withObject:nil];
    }
    
    //rotating space station
    if(pageNum==13 || pageNum==20 || pageNum==54){
        [self performSelector:@selector(rotatingStation) withObject:nil afterDelay:0];
    }
	
    //rotating pod eject
    if(pageNum==35){
        [self performSelector:@selector(podEject) withObject:nil afterDelay:.6];
    }
}

-(void)pageFW{
    pageForward = YES;
    blinkOn = NO;
    //    [layerAnimation2Next setImage:nil];
    //    [layerAnimation2Current setImage:nil];
    [layerAnimation2Next.layer removeAllAnimations];
    [layerAnimation2Current.layer removeAllAnimations];
	
	//called when the user swipes from right to left on the screen
	//first load the current page into the current on-screen imageview
	pageFilename = [NSString stringWithFormat:@"page%d",pageNum-1];
     if (iPhone4.length > 0) pageFilename = [NSString stringWithFormat:@"page%d_4_",pageNum-1];
	pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"jpg"];
	imageCurrent.image = [UIImage imageWithContentsOfFile:pathFilename];
	
	//then load the next page into the off-screen imageview
	[self loadPage];
    
    //then load rotating image still
    pageFilename = [NSString stringWithFormat:@"page%d_layer_3%@",pageNum-1,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
    layerRotateCurrent.image = [UIImage imageWithContentsOfFile:pathFilename];
    pageFilename = [NSString stringWithFormat:@"page%d_layer_3%@",pageNum,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
    layerRotateNext.image = [UIImage imageWithContentsOfFile:pathFilename];
    
    //nextAnimated Layer
    pageFilename = [NSString stringWithFormat:@"page%d_layer_2%@",pageNum-1,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
    layerAnimation2Current.image = [UIImage imageWithContentsOfFile:pathFilename];
    pageFilename = [NSString stringWithFormat:@"page%d_layer_2%@",pageNum,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
    layerAnimation2Next.image = [UIImage imageWithContentsOfFile:pathFilename];
	
    imageNext.frame = [self pageFrameWithXOffset:stageWidth includeXShift:YES];
    imageCurrent.frame = [self pageFrameWithXOffset:0 includeXShift:YES];
    layerRotateNext.frame = [self pageFrameWithXOffset:stageWidth includeXShift:YES];
    layerRotateCurrent.frame = [self pageFrameWithXOffset:0 includeXShift:NO];
    layerAnimation2Next.frame = [self pageFrameWithXOffset:stageWidth includeXShift:YES];
    layerAnimation2Current.frame = [self pageFrameWithXOffset:0 includeXShift:NO];
    
    pageturn=NO;
	[self performSelector:@selector(turnComplete) withObject:nil afterDelay:0.6];
	[UIView animateWithDuration:0.6 animations:^{
    imageNext.frame = [self pageFrameWithXOffset:0 includeXShift:YES];
    imageCurrent.frame = [self pageFrameWithXOffset:-stageWidth includeXShift:YES];
    layerRotateNext.frame = [self pageFrameWithXOffset:0 includeXShift:NO];
    layerRotateCurrent.frame = [self pageFrameWithXOffset:-stageWidth includeXShift:NO];
    layerAnimation2Next.frame = [self pageFrameWithXOffset:0 includeXShift:NO];
    layerAnimation2Current.frame = [self pageFrameWithXOffset:-stageWidth includeXShift:NO];
    }];
    
    textLayer.contents=nil; //clear out old text
    //clear out ship on page 5
    if (pageNum == 6  || pageNum == 36) {
        layerAnimation2Current.image = nil;
    }
    
	[self performSelector:@selector(loadLayer) withObject:nil afterDelay:0.6];
    
    
    //elevator
    if(pageNum==5){
        [self performSelector:@selector(elevatorUp) withObject:nil afterDelay:1.6];
    }
    
    //credits
    if(pageNum==57){
        layerAnimation2Next.frame = [self pageFrameWithXOffset:0 designY:100 designHeight:1664 includeXShift:NO];
        [self performSelector:@selector(credits) withObject:nil];
    }
    
    //rotating space station
    if(pageNum==13 || pageNum==20 || pageNum==54){
        [self performSelector:@selector(rotatingStation) withObject:nil afterDelay:.6];
    }
	
    //rotating pod eject
    if(pageNum==35){
        [self performSelector:@selector(podEject) withObject:nil afterDelay:.6];
    }
	
	
}
-(void)pageBW{
    pageForward = NO;
    blinkOn = NO;
    //    [layerAnimation2Next release];
    //    [layerAnimation2Current release];
    [layerAnimation2Next.layer removeAllAnimations];
    [layerAnimation2Current.layer removeAllAnimations];
	
	//called when the user swipes from left to right on the screen
	//first load the current page into the current on-screen imageview
	pageFilename = [NSString stringWithFormat:@"page%d",pageNum];
    if (iPhone4.length > 0) pageFilename = [NSString stringWithFormat:@"page%d_4_",pageNum];
	pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"jpg"];
	imageCurrent.image = [UIImage imageWithContentsOfFile:pathFilename];
    
    //then load rotating image still
    pageFilename = [NSString stringWithFormat:@"page%d_layer_3%@",pageNum,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];//@"png"];
    layerRotateCurrent.image = [UIImage imageWithContentsOfFile:pathFilename];
    pageFilename = [NSString stringWithFormat:@"page%d_layer_3%@",pageNum+1,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];//@"png"];
    layerRotateNext.image = [UIImage imageWithContentsOfFile:pathFilename];
    
    //nextAnimated Layer
    pageFilename = [NSString stringWithFormat:@"page%d_layer_2%@",pageNum,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];//@"png"];
    layerAnimation2Current.image = [UIImage imageWithContentsOfFile:pathFilename];
    pageFilename = [NSString stringWithFormat:@"page%d_layer_2%@",pageNum+1,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];//@"png"];
    layerAnimation2Next.image = [UIImage imageWithContentsOfFile:pathFilename];
    
    imageNext.frame = [self pageFrameWithXOffset:0 includeXShift:YES];
    imageCurrent.frame = [self pageFrameWithXOffset:-stageWidth includeXShift:YES];
    layerRotateNext.frame = [self pageFrameWithXOffset:0 includeXShift:NO];
    layerRotateCurrent.frame = [self pageFrameWithXOffset:-stageWidth includeXShift:NO];
    layerAnimation2Next.frame = [self pageFrameWithXOffset:0 includeXShift:NO];
    layerAnimation2Current.frame = [self pageFrameWithXOffset:-stageWidth includeXShift:NO];
	
	pageturn=NO;
	[self performSelector:@selector(loadPage) withObject:nil afterDelay:0.6];
	[self performSelector:@selector(turnComplete) withObject:nil afterDelay:0.6];
	[UIView animateWithDuration:0.6 animations:^{
    imageNext.frame = [self pageFrameWithXOffset:stageWidth includeXShift:YES];
    imageCurrent.frame = [self pageFrameWithXOffset:0 includeXShift:YES];
    layerRotateNext.frame = [self pageFrameWithXOffset:stageWidth includeXShift:NO];
    layerRotateCurrent.frame = [self pageFrameWithXOffset:0 includeXShift:NO];
    layerAnimation2Next.frame = [self pageFrameWithXOffset:stageWidth includeXShift:NO];
    if(pageNum==56){
        layerAnimation2Next.frame = [self pageFrameWithXOffset:stageWidth designY:0 designHeight:1664 includeXShift:NO];
    }
    layerAnimation2Current.frame = [self pageFrameWithXOffset:0 includeXShift:NO];
    }];
    
    
    textLayer.contents=nil; //clear out old text
    
    //clear out ship on page 5
    if (pageNum == 4 || pageNum == 34) {
        layerAnimation2Next.image = nil;
    }
    
	[self performSelector:@selector(loadLayer) withObject:nil afterDelay:0.6];
    
    //elevator Up
    if(pageNum==5){
        [self performSelector:@selector(elevatorUp) withObject:nil afterDelay:1.6];
    }
    
    //rotating space station
    if(pageNum==13 || pageNum==20 || pageNum==54){
        [self performSelector:@selector(rotatingStation) withObject:nil afterDelay:.6];
    }
    
    //rotating pod eject
    if(pageNum==35){
        [self performSelector:@selector(podEject) withObject:nil afterDelay:.6];
    }
	
}

- (void)turnComplete{
	pageturn=YES;
}

// Override to allow orientations other than the default portrait orientation.
- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    return UIInterfaceOrientationMaskLandscape;
}

- (BOOL)shouldAutorotate {
    return YES;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGRect bounds = [self landscapeBounds];
    int layoutWidth = (int)bounds.size.width;
    int layoutHeight = (int)bounds.size.height;
    if (layoutWidth <= 0 || layoutHeight <= 0) {
        return;
    }
    if (layoutWidth == cachedLayoutWidth && layoutHeight == cachedLayoutHeight && hasLaidOutPages) {
        return;
    }
    @autoreleasepool {
        cachedLayoutWidth = layoutWidth;
        cachedLayoutHeight = layoutHeight;
        [self configureScreenLayout];
        [self instantTurn];
        hasLaidOutPages = YES;

        if (!hasStartedAudio) {
            hasStartedAudio = YES;
            [self startPageAudio];
        }
    }
}


- (void)didReceiveMemoryWarning {
    [super didReceiveMemoryWarning];
    if (pageturn) {
        return;
    }
    layerRotateCurrent.image = nil;
    layerRotateNext.image = nil;
    layerAnimation2Current.image = nil;
    layerAnimation2Next.image = nil;
    imageLayer4.image = nil;
}

- (void) touchesBegan:(NSSet *)touches withEvent:(UIEvent *)event
{
	UITouch *touch = [touches anyObject];
	//register the x,y co-ordinates of where the user has touched
	swipestartpoint = [touch locationInView:self.view];
}

- (void)touchesEnded:(NSSet *)touches withEvent:(UIEvent *)event {
	
	UITouch *touch = [touches anyObject];
	CGPoint currentPosition = [touch locationInView:self.view];
	
	//recognise 'previous page' gesture
	if (((currentPosition.x>swipestartpoint.x+100 && pageNum>1 && pageturn==YES && transitiontype<4) || (currentPosition.x<swipestartpoint.x-100 && pageNum>1 && pageturn==YES && transitiontype==4))) {
        
		pageNum=pageNum-1;
        
        if(playSound){
            playSound = NO;
            [self loadAudio];
            [Audio1 play];
            playSound = YES;
            
        }
        
        if (playNarr && playSound)//
        {
            Audio2.currentTime=0;
            if(pageNum==6 || pageNum==23 || pageNum==54)[Audio2 playAtTime: Audio2.deviceCurrentTime];
            else [Audio2 playAtTime: Audio2.deviceCurrentTime + 1.6];
        }
        
        [self performSelector:@selector(pageBW)];
		
	}
	//recognise 'next page' gesture
	if (((currentPosition.x<swipestartpoint.x-100 && pageNum<pageCount && pageturn==YES && transitiontype<4 && pageNum>0) || (currentPosition.x>swipestartpoint.x+100 && pageNum<pageCount && pageturn==YES && transitiontype==4 && pageNum>0))) {
        
		pageNum=pageNum+1;
		if(playSound){
            [self loadAudio];
            [Audio1 play];
        }
        
        if (playNarr && playSound)//
		{
            Audio2.currentTime=0;
            if(pageNum==6 || pageNum==23 || pageNum==54)[Audio2 playAtTime: Audio2.deviceCurrentTime];
            else [Audio2 playAtTime: Audio2.deviceCurrentTime + 1.6];
            
        }
        
		[self performSelector:@selector(pageFW)];
		
	}
    
    //the user has tapped, play page tap sound effect
    if (((currentPosition.x>swipestartpoint.x-40) && (currentPosition.x<swipestartpoint.x+40) && (currentPosition.y>swipestartpoint.y-40) && (currentPosition.y<swipestartpoint.y+40))) {
        scrollviewMenu.hidden=YES;
        
    }
	touchended=YES;
}

- (void)touchesMoved:(NSSet *)touches withEvent:(UIEvent *)event {
    //Drawing & coloring code for the activity pages
}

-(IBAction)toggleVox{
    if(!playNarr){
        playNarr = YES;
        appButtonText = @"Voices Off";
        [buttonAppLink setTitle:@"Voices Off" forState:UIControlStateNormal];
        if (Audio2) {
            [Audio2 play];
        }
    }else{
        playNarr = NO;
        appButtonText = @"Voices On";
        [buttonAppLink setTitle:@"Voices On" forState:UIControlStateNormal];
        if (Audio2) {
            [Audio2 stop];
        }
    }
}

-(IBAction)toggleSound{
    if(!playSound){
        playSound = YES;
        [self startPageAudio];
        [sharePrintShowHide setTitle:@"Sound Off" forState:UIControlStateNormal];
    }
    else{
        playSound = NO;
        if (Audio1) [Audio1 stop];
        if (Audio2) [Audio2 stop];
        [sharePrintShowHide setTitle:@"Sound On" forState:UIControlStateNormal];
    }
}

-(IBAction)playChime{
    chimeOn = !chimeOn;
    if(chimeOn){
        [buttonSoundOn setTitle:@"Page Turn Off" forState:UIControlStateNormal];
        if (Audio2) {
            [Audio2 setDelegate:(id)self];
        }
    }
    else{
        [buttonSoundOn setTitle:@"Page Turn On" forState:UIControlStateNormal];
        if (Audio2) {
            [Audio2 setDelegate:nil];
        }
    }
}



@end
