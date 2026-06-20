//
//  StoryBookViewController.h
//  Story Book App project www.CodeStore.co.uk
//
//  Created by Chris Mayer on 23/08/2010.
//

#import <UIKit/UIKit.h>
#import <CoreAudio/CoreAudioTypes.h>
#import <QuartzCore/QuartzCore.h>
#import <AVFoundation/AVFoundation.h>
#import <MessageUI/MessageUI.h>
#import <MessageUI/MFMailComposeViewController.h>

@interface StoryBookViewController : UIViewController<UIPrintInteractionControllerDelegate, MFMailComposeViewControllerDelegate>{
	
	IBOutlet UIImageView *imageCurrent; //imageview used for loading a page
	IBOutlet UIImageView *imageNext; //imageview used for loading the next page to display
	IBOutlet UIImageView *imageLayer; //imageview used for loading the PNG layer, which displays above the JPEG page
    IBOutlet UIImageView *layerRotateCurrent; //imageview used for loading the PNG layer, which displays above the JPEG page
    IBOutlet UIImageView *layerAnimation2Next; //imageview used for loading the PNG layer, which displays above the JPEG page
    IBOutlet UIImageView *layerAnimation2Current; //imageview used for loading the PNG layer, which displays above the JPEG page
    IBOutlet UIImageView *layerRotateNext; //imageview used for loading the PNG layer, which displays above the JPEG page
    IBOutlet UIImageView *imageLayer4; //imageview used for loading the PNG layer, which displays above the JPEG page
    IBOutlet UIButton *buttonAppLink;
    IBOutlet UIButton *sharePrintShowHide;
	IBOutlet UIButton *buttonMenu;
	IBOutlet UISlider *sliderPage;
	IBOutlet UILabel *labelPageNumber;
	IBOutlet UIScrollView *scrollviewMenu;
	
    //Audio selection buttons
    IBOutlet UIButton *buttonSoundOn;
	
	int pageCount;
    
    int transitiontype;
    
	int screenwidth;
	int screenheight;
	
	int jumppage;
	
	int crop;
    int xshift;
	
	bool pageturn;
	bool menu;
    bool touchended;
    
	NSString* pageFilename; //used for generating a filename to load pages
	NSString* pathFilename; //used for generating a filepath to load pages
	
	CGPoint swipestartpoint; //gesture recognition - the x,y of the swipe gesture start point
	CGPoint lastPoint;
    
	bool appButton;
	
	NSString* appButtonText;
	NSString* appButtonURL;
	
	AVAudioPlayer *Audio1; //for playback of the narration audio file
	AVAudioPlayer *Audio2; //for playback of the page tap audio file
	AVAudioPlayer *Audio3; //for playback of the background music audio file
	NSError *error; //error reporting for audio session
	
	NSString* audioFilename;
    
    CALayer* layer;
    CALayer* layer2;
    CALayer* textLayer;
	
}

-(IBAction)menuShowHide;
- (BOOL)prefersStatusBarHidden;
- (void)pageFW;
- (void)pageBW;

- (void)loadPage;
- (void)loadLayer;
- (void)loadRotation;
- (void)loadTapAnimation;
- (void)fireMethod:(id)sender;

- (void)loadAudio;
- (void)blink;
- (void)elevatorUp;
-(void)podEject;

- (void)audioPlayerDidFinishPlaying:(AVAudioPlayer *)player successfully:(BOOL)flag;

- (void)turnComplete;

-(IBAction)sliderInput;
-(IBAction)sliderDone;

-(IBAction)toggleVox;

-(IBAction)toggleSound;

-(IBAction)playChime;

@property int pageNum;
@property bool chimeOn;
@property bool playSound;
@property bool playNarr;


@end

