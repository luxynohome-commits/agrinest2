unit Agrinest_Visual_Shell;
{$mode objfpc}{$H+}
{$codepage utf8}
interface
uses Classes, SysUtils, Dialogs, Forms, Controls, StdCtrls, ExtCtrls, ComCtrls,
     Graphics, Grids, Math, IniFiles, TypInfo, agriness_i18n;
const
  AGRINEST_UI_FONT_NAME = 'Tahoma'; // One central Windows UI font; scientific forms unchanged.
  AGRINEST_UI_MIN_FONT_SIZE = 9;
type
  TLayoutAnchor = record
    Widget: TControl;
    Root: TPanel;
    BaseX, BaseY, BaseWidth, BaseHeight, BaseFont: Integer;
  end;
  TVisualShell = class(TComponent)
  private
    FPages: TPageControl;
    FHome, FLaunch, FResults, FSettings: TTabSheet;
    FHomeView, FLaunchView, FResultsView, FSettingsView: TScrollBox;
    FHomeBody, FLaunchBody, FResultsBody, FSettingsBody: TPanel;
    FHeroHome, FHeroLaunch, FHeroResults, FHeroSettings: TImage;
    FHomeCards: array[0..7] of TPanel;
    FHomeCardColors: array[0..7] of TColor;
    FLaunchCards: array[0..8] of TPanel;
    FAction: TNotifyEvent;
    FRawElem, FRawFert: TStringGrid;
    FVisibleElem, FVisibleFert: TStringGrid;
    FResultsNotice: TLabel;
    FLanguageChoice: TComboBox;
    FThemeChoice: TComboBox;
    FSaveSettings: TButton;
    FGeneralButtons: array[0..8] of TButton;
    FTheme: String;
    FOriginalLayout: array of TLayoutAnchor;
    FReflowing: Boolean;
    FNutritionProcess: TComponent;
    procedure CaptureLayout(Parent: TWinControl; Root: TPanel);
    procedure ReflowView(View: TScrollBox; Body: TPanel);
    procedure ActionClick(Sender: TObject);
    procedure OpenNutrition;
    function HomeCardOf(Sender: TObject): TPanel;
    procedure HomeCardMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X,Y: Integer);
    procedure HomeCardMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X,Y: Integer);
    procedure TabResize(Sender: TObject);
    procedure LanguageChanged(Sender: TObject);
    procedure ThemeChanged(Sender: TObject);
    procedure SaveAppearance(Sender: TObject);
    procedure BackupScientificData(Sender: TObject);
    procedure LoadAppearance;
    procedure BuildHome;
    procedure BuildLaunch;
    procedure BuildResults;
    procedure BuildSettings;
    function MakeView(ATab: TTabSheet; out Body: TPanel): TScrollBox;
    function AddPanel(Parent: TWinControl; Left, Top, Width, Height: Integer;
       AColor: TColor): TPanel;
    function AddText(Parent: TWinControl; Left, Top, Width, Height: Integer;
       const Value: String; Size: Integer=13; Bold: Boolean=False;
       AlignText: TAlignment=taCenter): TLabel;
    function AddButton(Parent: TWinControl; Left, Top, Width, Height: Integer;
       const Value: String; TagValue: Integer; EnabledValue: Boolean=True): TButton;
    procedure AddHero(Parent: TWinControl; const AssetName: String; out Image: TImage);
    function AddCard(Parent: TWinControl; L,T,W,H: Integer;
       const Title,Description,IconName: String; TagValue: Integer;
       EnabledValue: Boolean=True): TPanel;
    procedure MakeSection(Parent: TWinControl; X,Y,W,H: Integer; const SectionTitle: String);
    procedure Reflow;
    procedure PopulateTable(Target, Src: TStringGrid);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Build(Pages: TPageControl; RealElementResults,RealFertilizerResults: TStringGrid;
      OnNavigation: TNotifyEvent);
    procedure ApplyLanguage;
    procedure RefreshResults;
    property HomeTab: TTabSheet read FHome;
    property LaunchTab: TTabSheet read FLaunch;
    property ResultTab: TTabSheet read FResults;
    property SettingsTab: TTabSheet read FSettings;
  end;
implementation
uses Process{$IFDEF WINDOWS}, Windows{$ENDIF};
function Asset(const Name: String): String;
begin
  Result:=ExtractFilePath(ParamStr(0))+'assets'+PathDelim+'ui'+PathDelim+Name;
end;
constructor TVisualShell.Create(AOwner: TComponent);
begin inherited Create(AOwner); FTheme:='light'; end;
destructor TVisualShell.Destroy;
begin
  if (FNutritionProcess<>nil) and TProcess(FNutritionProcess).Running then
    TProcess(FNutritionProcess).Terminate(0);
  inherited Destroy;
end;
function TVisualShell.HomeCardOf(Sender:TObject):TPanel;
var I:Integer; Control:TControl;
begin
 Result:=nil;
 if not (Sender is TControl) then Exit;
 Control:=TControl(Sender);
 for I:=0 to High(FHomeCards) do begin
   if Control=FHomeCards[I] then Exit(FHomeCards[I]);
   if (FHomeCards[I]<>nil) and (Control.Parent=FHomeCards[I]) then Exit(FHomeCards[I]);
 end;
end;
procedure TVisualShell.HomeCardMouseDown(Sender:TObject;Button:TMouseButton;
 Shift:TShiftState;X,Y:Integer);
var P:TPanel;
begin
 if Button<>mbLeft then Exit;
 P:=HomeCardOf(Sender);
 if P<>nil then begin
   P.BevelOuter:=bvLowered;
   P.BevelWidth:=3;
   P.Color:=$00DCF2DC;
 end;
end;
procedure TVisualShell.HomeCardMouseUp(Sender:TObject;Button:TMouseButton;
 Shift:TShiftState;X,Y:Integer);
var I:Integer;P:TPanel;
begin
 P:=HomeCardOf(Sender);
 if P=nil then Exit;
 P.BevelOuter:=bvRaised;
 P.BevelWidth:=2;
 for I:=0 to High(FHomeCards) do
   if FHomeCards[I]=P then P.Color:=FHomeCardColors[I];
end;
procedure OpenScienceTool(const Mode: String);
var
  Tool: TProcess;
  ScriptPath, PythonPath, RootDir: String;
begin
  RootDir:=ExtractFilePath(ParamStr(0));
  ScriptPath:=RootDir+'science-tools'+PathDelim+'studio_science.py';
  PythonPath:=RootDir+'science-tools'+PathDelim+'.venv'+PathDelim+'Scripts'+PathDelim+'pythonw.exe';
  if not (FileExists(ScriptPath) and FileExists(PythonPath)) then begin
    ShowMessage(UIText('برای فعال‌سازی ابزار علمی، ابتدا Setup-Science.ps1 را از پوشه AgrinesRO اجرا کنید.', 'To enable scientific tools, first run Setup-Science.ps1 from the AgrinesRO folder.'));
    Exit;
  end;
  Tool:=TProcess.Create(nil);
  try
    Tool.Executable:=PythonPath;
    Tool.Parameters.Add(ScriptPath);
    Tool.Parameters.Add(Mode);
    try
      Tool.Execute;
    except
      on E:Exception do ShowMessage(E.Message);
    end;
  finally
    Tool.Free;
  end;
end;
procedure TVisualShell.OpenNutrition;
var
  Tool: TProcess;
  RootDir, ScienceDir, ScriptPath, PythonPath: String;
begin
  if FNutritionProcess<>nil then begin
    if TProcess(FNutritionProcess).Running then begin
      ShowMessage(UIText('پرونده تغذیه در مرورگر همین دستگاه باز است.', 'The nutrition workspace is open in this device''s browser.'));
      Exit;
    end;
    FreeAndNil(FNutritionProcess);
  end;
  RootDir:=ExtractFilePath(ParamStr(0));
  ScienceDir:=RootDir+'science-tools'+PathDelim;
  ScriptPath:=ScienceDir+'nutrition_desktop.py';
  PythonPath:=ScienceDir+'.api-venv'+PathDelim+'Scripts'+PathDelim+'pythonw.exe';
  if not FileExists(PythonPath) then
    PythonPath:=ScienceDir+'.venv'+PathDelim+'Scripts'+PathDelim+'pythonw.exe';
  if not FileExists(PythonPath) then begin
    ShowMessage(UIText('ابتدا Setup-Science.ps1 را اجرا کنید تا سرویس تغذیه نصب شود.', 'Run Setup-Science.ps1 first to install the nutrition service.'));
    Exit;
  end;
  if not (FileExists(ScriptPath) and FileExists(ScienceDir+'nutrition-web-dist'+PathDelim+'index.html')) then begin
    ShowMessage(UIText('فایل‌های نصب رابط تغذیه پیدا نشدند.', 'The nutrition interface installation files were not found.'));
    Exit;
  end;
  Tool:=TProcess.Create(Self);
  try
    Tool.Executable:=PythonPath;
    Tool.CurrentDirectory:=ScienceDir;
    Tool.Parameters.Add(ScriptPath);
    Tool.Execute;
    FNutritionProcess:=Tool;
  except
    on E: Exception do begin
      Tool.Free;
      ShowMessage(UIText('راه‌اندازی سرویس تغذیه ناموفق بود. ', 'The nutrition service failed to start. ')+E.Message);
    end;
  end;
end;

procedure TVisualShell.ActionClick(Sender: TObject);
var Card:TPanel;
begin
 if not (Sender is TComponent) then Exit;
 Card:=HomeCardOf(Sender);
 if Card<>nil then begin
   {$IFDEF WINDOWS}
   Windows.MessageBeep(0);
   {$ENDIF}
 end;
 case TComponent(Sender).Tag of
   403: begin OpenScienceTool('climate'); Exit end;
   406: begin OpenNutrition; Exit end;
 end;
 if TComponent(Sender).Tag=0 then Exit; // Visual feedback only for future modules.
 if Assigned(FAction) then FAction(Sender);
end;
function TVisualShell.AddPanel(Parent: TWinControl; Left,Top,Width,Height: Integer;
 AColor: TColor): TPanel;
begin
 Result:=TPanel.Create(Self); Result.Parent:=Parent; Result.SetBounds(Left,Top,Width,Height);
 Result.BevelOuter:=bvNone; Result.Color:=AColor; Result.ParentColor:=False;
 Result.ParentBackground:=False;
end;
function TVisualShell.AddText(Parent: TWinControl; Left,Top,Width,Height: Integer;
 const Value:String; Size:Integer; Bold:Boolean; AlignText:TAlignment): TLabel;
begin
 Result:=TLabel.Create(Self); Result.Parent:=Parent;
 Result.SetBounds(Left,Top,Width,Height); Result.Caption:=Value;
 Result.AutoSize:=False; Result.Alignment:=AlignText; Result.Layout:=tlCenter;
 Result.Font.Name:=AGRINEST_UI_FONT_NAME; Result.Font.Size:=Size;
 if Bold then Result.Font.Style:=[fsBold];
 Result.Font.Color:=$00372412; Result.ParentFont:=False;
 Result.Transparent:=True; Result.WordWrap:=True;
end;
function TVisualShell.AddButton(Parent: TWinControl; Left,Top,Width,Height: Integer;
 const Value:String; TagValue:Integer; EnabledValue:Boolean): TButton;
begin
 Result:=TButton.Create(Self); Result.Parent:=Parent; Result.SetBounds(Left,Top,Width,Height);
 Result.Caption:=Value; Result.Tag:=TagValue; Result.OnClick:=@ActionClick;
 Result.Font.Name:=AGRINEST_UI_FONT_NAME; Result.Font.Size:=11;
 Result.Enabled:=EnabledValue; Result.ShowHint:=True;
 if not EnabledValue then Result.Hint:='این قابلیت هنوز در موتور فعلی پیاده‌سازی نشده است';
end;
function TVisualShell.MakeView(ATab:TTabSheet; out Body:TPanel):TScrollBox;
begin
 Result:=TScrollBox.Create(Self); Result.Parent:=ATab;
 Result.Align:=alClient; Result.BorderStyle:=bsNone;
 Result.Color:=$00F7FAF9; Result.ParentColor:=False;
 Result.OnResize:=@TabResize;
 Body:=AddPanel(Result,0,0,1360,900,$00F7FAF9);
end;
procedure TVisualShell.AddHero(Parent:TWinControl;const AssetName:String;out Image:TImage);
begin
 Image:=TImage.Create(Self); Image.Parent:=Parent;
 Image.SetBounds(12,12,1336,213);
 Image.Proportional:=True; Image.Center:=True; Image.Stretch:=True;
 if FileExists(Asset(AssetName)) then Image.Picture.LoadFromFile(Asset(AssetName));
end;
function TVisualShell.AddCard(Parent:TWinControl;L,T,W,H:Integer;
 const Title,Description,IconName:String;TagValue:Integer;EnabledValue:Boolean):TPanel;
var Pic:TImage; Txt:TLabel; Strip:TPanel;
begin
 Result:=AddPanel(Parent,L,T,W,H,clWhite);
 Result.BevelOuter:=bvRaised; Result.BevelWidth:=2; Result.Tag:=TagValue;
 Result.Cursor:=crHandPoint; Result.Enabled:=True;
 Result.OnMouseDown:=@HomeCardMouseDown;
 Result.OnMouseUp:=@HomeCardMouseUp;
 Result.ShowHint:=True;
 if not EnabledValue then Result.Hint:='به‌زودی — هنوز به موتور فعلی متصل نیست'
 else Result.Hint:=Title;
 Result.OnClick:=@ActionClick;
 Pic:=TImage.Create(Self);Pic.Parent:=Result; Pic.SetBounds((W-88) div 2,15,88,89);
 Pic.Proportional:=True;Pic.Center:=True;Pic.Stretch:=True;
 Pic.Tag:=TagValue; Pic.Cursor:=crHandPoint;
 Pic.OnClick:=@ActionClick;
 Pic.OnMouseDown:=@HomeCardMouseDown;
 Pic.OnMouseUp:=@HomeCardMouseUp;
 if FileExists(Asset(IconName)) then Pic.Picture.LoadFromFile(Asset(IconName));
 Txt:=AddText(Result,8,113,W-16,33,Title,14,True);
 Txt.Tag:=TagValue; Txt.Cursor:=crHandPoint;
 Txt.OnClick:=@ActionClick;
 Txt.OnMouseDown:=@HomeCardMouseDown;
 Txt.OnMouseUp:=@HomeCardMouseUp;
 Txt:=AddText(Result,8,151,W-16,H-157,Description,10,False);
 Txt.Tag:=TagValue; Txt.Cursor:=crHandPoint;
 Txt.OnClick:=@ActionClick;
 Txt.OnMouseDown:=@HomeCardMouseDown;
 Txt.OnMouseUp:=@HomeCardMouseUp;
 Strip:=AddPanel(Result,14,H-13,W-28,5,$0082BD30);
 Strip.Tag:=TagValue; Strip.Cursor:=crHandPoint;
 Strip.OnClick:=@ActionClick;
 Strip.OnMouseDown:=@HomeCardMouseDown;
 Strip.OnMouseUp:=@HomeCardMouseUp;
end;
procedure TVisualShell.MakeSection(Parent:TWinControl;X,Y,W,H:Integer;const SectionTitle:String);
var P:TPanel;
begin
 P:=AddPanel(Parent,X,Y,W,H,clWhite); P.BevelOuter:=bvLowered;
 AddPanel(P,3,3,W-6,44,$00EEF6EF);
 AddText(P,14,7,W-28,36,SectionTitle,14,True,taRightJustify);
end;
procedure TVisualShell.BuildHome;
var P:TPanel;
begin
 FHomeView:=MakeView(FHome,FHomeBody);
 // Home page fits the visible client rectangle; other pages keep their own scroll behavior.
 FHomeView.AutoScroll:=False;
 FHomeView.HorzScrollBar.Visible:=False;
 FHomeView.VertScrollBar.Visible:=False;
 FHomeBody.SetBounds(0,0,1360,720);
 AddHero(FHomeBody,'home_hero.jpg',FHeroHome);
 FHeroHome.SetBounds(10,8,1340,205);

 // Left column: actions lead only to existing, real scientific forms.
 P:=AddPanel(FHomeBody,10,222,239,415,$00F0F9F1);
 P.BevelOuter:=bvLowered;
 AddText(P,12,10,214,43,'دسترسی سریع',16,True,taRightJustify);
 AddButton(P,12,57,215,55,'محاسبه جدید',3);
 AddButton(P,12,124,215,55,'باز کردن فرمول',20);
 AddButton(P,12,191,215,55,'مشاهده نتایج',4);
 AddButton(P,12,258,215,55,'آزمایش کیفیت آب',8);
 AddButton(P,12,325,215,55,'راهنمای برنامه',6);

 // Right column: real application information and real navigation.
 P:=AddPanel(FHomeBody,1099,222,251,415,clWhite);
 P.BevelOuter:=bvLowered;
 AddText(P,11,9,229,42,'درباره اگرینست',17,True,taRightJustify);
 AddText(P,16,55,218,246,
   'استودیو تغذیه گیاه AGRINEST'+LineEnding+
   'محاسبه محلول غذایی برای کشت خاکی و هیدروپونیک.'+
   LineEnding+LineEnding+
   'بانک واقعی مواد و فرمول‌ها، محاسبه مقدار کود و امکان کار با محلول‌های مادر A/B.'+
   LineEnding+LineEnding+
   'بخش‌های تکمیل‌نشده در این صفحه به موتور علمی متصل نیستند.',11,False,taRightJustify);
 AddButton(P,16,306,219,44,'راهنمای ۹فصلی',6);
 AddButton(P,16,356,219,44,'وب‌سایت agrinest.ir',15);

 // Every card is a genuine LCL surface, never a baked-on image/button.
 FHomeCards[0]:=AddCard(FHomeBody,261,222,199,199,'پرونده تغذیه',
   'آزمایش آب تا بررسی محلول','card_water.png',406);
 FHomeCards[1]:=AddCard(FHomeBody,470,222,199,199,'محاسبه محلول غذایی',
   'ورود به محاسبه‌گر','card_calculator.png',2);
 FHomeCards[2]:=AddCard(FHomeBody,679,222,199,199,'طراحی محلول A/B',
   'فرم واقعی محاسبه','card_stock.png',3);
 FHomeCards[3]:=AddCard(FHomeBody,888,222,199,199,'بانک فرمول‌های علمی',
   'مشاهده بانک یکپارچه','card_formulas.png',402);
 FHomeCards[4]:=AddCard(FHomeBody,261,432,199,199,'مدیریت اقلیم',
   'VPD هوا و برگ','card_climate.png',403);
 FHomeCards[5]:=AddCard(FHomeBody,470,432,199,199,'مراحل رشد گیاه',
   'در دست توسعه','card_growth.png',0);
 FHomeCards[6]:=AddCard(FHomeBody,679,432,199,199,'کشت‌های گلخانه‌ای',
   'در دست توسعه','card_greenhouse.png',0);
 FHomeCards[7]:=AddCard(FHomeBody,888,432,199,199,'خاک و بستر کشت',
   'در دست توسعه','card_soil.png',0);

 FHomeCardColors[0]:=$00FFF0E2;
 FHomeCardColors[1]:=$00E8F7E6;
 FHomeCardColors[2]:=$00EAF3FF;
 FHomeCardColors[3]:=$00F9ECF5;
 FHomeCardColors[4]:=$00FFF0E2;
 FHomeCardColors[5]:=$00F0F8EC;
 FHomeCardColors[6]:=$00FDF4E9;
 FHomeCardColors[7]:=$00F1F9F6;
 FHomeCards[0].Color:=FHomeCardColors[0];
 FHomeCards[1].Color:=FHomeCardColors[1];
 FHomeCards[2].Color:=FHomeCardColors[2];
 FHomeCards[3].Color:=FHomeCardColors[3];
 FHomeCards[4].Color:=FHomeCardColors[4];
 FHomeCards[5].Color:=FHomeCardColors[5];
 FHomeCards[6].Color:=FHomeCardColors[6];
 FHomeCards[7].Color:=FHomeCardColors[7];
 P:=AddPanel(FHomeBody,10,647,1340,62,$00F3FAF4);
 AddButton(P,530,8,196,47,'درباره برنامه',16);
 AddButton(P,740,8,196,47,'تنظیمات پیشرفته',10);
 AddButton(P,950,8,196,47,'منابع علمی (به‌زودی)',0);
 AddButton(P,1160,8,165,47,'راهنمای کامل',6);
end;
procedure TVisualShell.BuildLaunch;
var P:TPanel;
begin
 FLaunchView:=MakeView(FLaunch,FLaunchBody);
 AddHero(FLaunchBody,'launch_hero.jpg',FHeroLaunch);
 P:=AddPanel(FLaunchBody,12,246,275,538,$00EFF8F0);
 AddText(P,14,10,245,48,'شروع محاسبه',17,True);
 AddText(P,16,61,240,193,
 '۱. انتخاب مواد'+LineEnding+'۲. تعیین هدف تغذیه'+LineEnding+
 '۳. تعیین حجم و نوع تهیه محلول'+LineEnding+'۴. اجرای محاسبه‌گر اصلی',12);
 AddButton(P,17,274,241,54,'ورود به محاسبه‌گر اصلی',3);
 AddButton(P,17,342,241,48,'انتخاب مواد',7);
 AddButton(P,17,399,241,48,'پارامترهای آب',8);
 AddButton(P,17,456,241,48,'راهنمای روش محاسبه',202);
 FLaunchCards[0]:=AddCard(FLaunchBody,299,246,250,252,'محاسبه محلول غذایی','محاسبه‌گر واقعی HydroBuddy','card_calculator.png',3);
 FLaunchCards[1]:=AddCard(FLaunchBody,563,246,250,252,'بانک کود و مواد','بانک یکپارچه سه موتور','card_stock.png',401);
 FLaunchCards[2]:=AddCard(FLaunchBody,827,246,250,252,'آزمایش آب','کیفیت آب موجود','card_water.png',8);
 FLaunchCards[3]:=AddCard(FLaunchBody,1091,246,250,252,'فرمول‌ها','منبع، مرحله و مقادیر','card_formulas.png',402);
 FLaunchCards[4]:=AddCard(FLaunchBody,299,513,250,266,'محلول مادر A/B','محاسبه در فرم اصلی','card_stock.png',3);
 FLaunchCards[5]:=AddCard(FLaunchBody,563,513,250,266,'راهنمای اقلیم','راهنمای تحلیل دستی','card_climate.png',403);
 FLaunchCards[6]:=AddCard(FLaunchBody,827,513,250,266,'اقلیم و VPD','دمای هوا و رطوبت','card_climate.png',403);
 FLaunchCards[7]:=AddCard(FLaunchBody,1091,513,250,266,'اختلاط آب چاه و RO','موازنه عناصر آب','card_water.png',405);
 AddText(FLaunchBody,30,800,1270,45,
  'برای هر محاسبه، ابزار مربوط را از همین صفحه باز کنید.',11);
end;
procedure TVisualShell.BuildResults;
var P:TPanel;
begin
 FResultsView:=MakeView(FResults,FResultsBody);
 AddHero(FResultsBody,'result_hero.jpg',FHeroResults);
 P:=AddPanel(FResultsBody,12,158,1320,94,$00EDF7EF);
 AddText(P,20,10,1250,41,'نتایج واقعی محاسبه — AGRINEST',19,True,taRightJustify);
 FResultsNotice:=AddText(P,20,56,1250,30,
  'اگر هنوز محاسبه‌ای انجام نشده است، ابتدا وارد محاسبه‌گر شوید.',11,False,taRightJustify);
 MakeSection(FResultsBody,12,270,649,520,'غلظت عناصر و خطاها');
 MakeSection(FResultsBody,674,270,658,520,'فهرست کودها، مقادیر و هزینه');
 FVisibleElem:=TStringGrid.Create(Self); FVisibleElem.Parent:=FResultsBody;
 FVisibleElem.SetBounds(27,323,617,427);
 FVisibleElem.Options:=FVisibleElem.Options-[goEditing];
 FVisibleElem.DefaultRowHeight:=27;
 FVisibleFert:=TStringGrid.Create(Self); FVisibleFert.Parent:=FResultsBody;
 FVisibleFert.SetBounds(688,323,626,427);
 FVisibleFert.Options:=FVisibleFert.Options-[goEditing];
 FVisibleFert.DefaultRowHeight:=27;
 AddButton(FResultsBody,20,811,220,45,'باز کردن نتایج اصلی',5);
 AddButton(FResultsBody,249,811,220,45,'تازه‌سازی نتایج واقعی',17);
 AddButton(FResultsBody,478,811,220,45,'باز کردن محاسبه‌گر',3);
end;
procedure TVisualShell.BuildSettings;
var P:TPanel; C:TComboBox;
begin
 FSettingsView:=MakeView(FSettings,FSettingsBody);
 AddHero(FSettingsBody,'settings_hero.jpg',FHeroSettings);
 AddText(FSettingsBody,18,158,1300,64,'تنظیمات عمومی اگرینست',21,True,taRightJustify);
 MakeSection(FSettingsBody,16,238,428,371,'زبان و رابط کاربری');
 MakeSection(FSettingsBody,457,238,428,371,'واحدها و استانداردهای علمی');
 MakeSection(FSettingsBody,898,238,434,371,'قالب اعداد و ظاهر');
 AddText(FSettingsBody,472,290,399,74,'واحدهای واقعی محاسبه در فرم اصلی و بخش تنظیمات خودِ موتور انتخاب می‌شوند.',12);
 AddButton(FSettingsBody,502,389,330,49,'تنظیم دقت ابزار اندازه‌گیری',18);
 AddButton(FSettingsBody,502,451,330,49,'پارامترهای کیفیت آب',8);
 AddText(FSettingsBody,472,517,395,51,'داده‌ها و فرمول‌های علمی با تغییر ظاهر دست‌نخورده باقی می‌مانند.',10);
 AddText(FSettingsBody,32,296,398,35,'زبان نرم‌افزار:',14,True,taRightJustify);
 FLanguageChoice:=TComboBox.Create(Self); FLanguageChoice.Parent:=FSettingsBody;
 FLanguageChoice.SetBounds(54,346,351,39);FLanguageChoice.Style:=csDropDownList;
 FLanguageChoice.Items.Add('فارسی');FLanguageChoice.Items.Add('English');
 FLanguageChoice.OnChange:=@LanguageChanged;
 AddText(FSettingsBody,32,409,398,35,'قالب ظاهری:',14,True,taRightJustify);
 FThemeChoice:=TComboBox.Create(Self); FThemeChoice.Parent:=FSettingsBody;
 FThemeChoice.SetBounds(54,458,351,39); FThemeChoice.Style:=csDropDownList;
 FThemeChoice.Items.Add('روشن');FThemeChoice.Items.Add('تیره');
 FThemeChoice.OnChange:=@ThemeChanged;
 AddText(FSettingsBody,918,302,392,210,
   'اعشار، واحدهای فیزیکی و ارقام استفاده‌شده در محاسبات باید با تنظیمات اصلی نرم‌افزار سازگار بمانند.'+
   LineEnding+'این نسخه تنظیمات علمی را به‌صورت ساختگی شبیه‌سازی نمی‌کند.',12);
 MakeSection(FSettingsBody,16,630,1316,165,'مدیریت داده‌ها و تنظیمات');
 AddText(FSettingsBody,36,685,824,70,
  'گزینه‌های پشتیبان‌گیری و بازیابی داده‌ها در این پوسته فعال نشده‌اند تا داده‌های اصلی آسیب نبینند.',12,False,taRightJustify);
 with AddButton(FSettingsBody,930,693,370,50,'پشتیبان‌گیری از داده‌ها',0,True) do
  OnClick:=@BackupScientificData;
 FSaveSettings:=AddButton(FSettingsBody,910,815,400,48,'ذخیره تنظیمات ظاهری',0);
 FSaveSettings.OnClick:=@SaveAppearance;
 LoadAppearance;
end;
procedure TVisualShell.PopulateTable(Target,Src:TStringGrid);
var c,r,limitR,limitC:Integer;
begin
 if (Target=nil) or (Src=nil) then Exit;
 limitC:=Math.Min(Math.Max(1,Src.ColCount),12);
 limitR:=Math.Min(Math.Max(1,Src.RowCount),150);
 Target.ColCount:=limitC; Target.RowCount:=limitR;
 Target.FixedCols:=0;Target.FixedRows:=Math.Min(1,limitR-1);
 for r:=0 to limitR-1 do for c:=0 to limitC-1 do
    Target.Cells[c,r]:=Src.Cells[c,r];
 for c:=0 to limitC-1 do Target.ColWidths[c]:=Math.Max(105,Target.Width div limitC-3);
end;
procedure TVisualShell.RefreshResults;
begin
 PopulateTable(FVisibleElem,FRawElem);
 PopulateTable(FVisibleFert,FRawFert);
 if FResultsNotice<>nil then begin
  if (FRawElem<>nil) and (FRawElem.RowCount>1) then
    FResultsNotice.Caption:=UIText('جدول‌های زیر مستقیماً از نتایج محاسبه‌گر گرفته شده‌اند.', 'The tables below come directly from the calculator results.')
  else FResultsNotice.Caption:=UIText('هنوز خروجی معتبری ثبت نشده است. ابتدا محاسبه را اجرا کنید.', 'No valid result has been recorded. Run the calculation first.');
 end;
end;
procedure TVisualShell.TabResize(Sender:TObject);
begin Reflow; end;
procedure TVisualShell.CaptureLayout(Parent: TWinControl; Root: TPanel);
var I, Count: Integer; Control: TControl;
begin
 for I:=0 to Parent.ControlCount-1 do begin
   Control:=Parent.Controls[I];
   Count:=Length(FOriginalLayout);
   SetLength(FOriginalLayout,Count+1);
   FOriginalLayout[Count].Widget:=Control;
   FOriginalLayout[Count].Root:=Root;
   FOriginalLayout[Count].BaseX:=Control.Left;
   FOriginalLayout[Count].BaseY:=Control.Top;
   FOriginalLayout[Count].BaseWidth:=Control.Width;
   FOriginalLayout[Count].BaseHeight:=Control.Height;
   FOriginalLayout[Count].BaseFont:=0;
   if Control is TLabel then FOriginalLayout[Count].BaseFont:=TLabel(Control).Font.Size;
   if Control is TButton then FOriginalLayout[Count].BaseFont:=TButton(Control).Font.Size;
   if Control is TComboBox then FOriginalLayout[Count].BaseFont:=TComboBox(Control).Font.Size;
   if Control is TStringGrid then FOriginalLayout[Count].BaseFont:=TStringGrid(Control).Font.Size;
   if Control is TWinControl then CaptureLayout(TWinControl(Control),Root);
 end;
end;
procedure TVisualShell.ReflowView(View: TScrollBox; Body: TPanel);
var I: Integer; Scale: Double; L: TLayoutAnchor;
    BaseW, BaseH, Offset: Integer; C: TControl; F: Integer;
begin
 if (View=nil) or (Body=nil) then Exit;
 if View=FHomeView then begin
   // Fit both axes uniformly: neither cropped buttons nor vertical scrolling.
   Scale:=Math.Min(1.25,Math.Min(Math.Max(1,View.ClientWidth-12)/1360.0,
                         Math.Max(1,View.ClientHeight-12)/720.0));
   BaseW:=Round(1360*Scale); BaseH:=Round(720*Scale);
   Offset:=Math.Max(0,(View.ClientWidth-BaseW) div 2);
   Body.SetBounds(Offset,Math.Max(0,(View.ClientHeight-BaseH) div 2),BaseW,BaseH);
 end else begin
   Scale:=Math.Min(1.30,Math.Max(1050,View.ClientWidth-8)/1360.0);
   BaseW:=Round(1360*Scale); BaseH:=Round(900*Scale);
   Offset:=Math.Max(0,(View.ClientWidth-BaseW) div 2);
   Body.SetBounds(Offset,0,BaseW,BaseH);
 end;
 for I:=0 to High(FOriginalLayout) do begin
   L:=FOriginalLayout[I];
   if L.Root<>Body then Continue;
   C:=L.Widget;
   C.SetBounds(Round(L.BaseX*Scale),Round(L.BaseY*Scale),
     Math.Max(1,Round(L.BaseWidth*Scale)),Math.Max(1,Round(L.BaseHeight*Scale)));
   if L.BaseFont>0 then begin
     F:=Math.Max(AGRINEST_UI_MIN_FONT_SIZE,Round(L.BaseFont*Scale));
     if C is TLabel then TLabel(C).Font.Size:=F
     else if C is TButton then TButton(C).Font.Size:=F
     else if C is TComboBox then TComboBox(C).Font.Size:=F
     else if C is TStringGrid then TStringGrid(C).Font.Size:=F;
   end;
 end;
end;
procedure TVisualShell.Reflow;
begin
 if FReflowing or (Length(FOriginalLayout)=0) then Exit;
 FReflowing:=True;
 try
   ReflowView(FHomeView,FHomeBody);
   ReflowView(FLaunchView,FLaunchBody);
   ReflowView(FResultsView,FResultsBody);
   ReflowView(FSettingsView,FSettingsBody);
 finally FReflowing:=False end;
end;
procedure TVisualShell.LanguageChanged(Sender:TObject);
begin
 if (FLanguageChoice=nil) or (not Assigned(FAction)) then Exit;
 FLanguageChoice.Tag:=60;
 FAction(FLanguageChoice);
end;
procedure TVisualShell.ThemeChanged(Sender:TObject);
begin
 if FThemeChoice.ItemIndex=1 then FTheme:='dark' else FTheme:='light';
 // Theme applies to navigation panels; preserves scientific controls.
 if FTheme='dark' then begin
   FHomeView.Color:=$00302B23; FLaunchView.Color:=$00302B23;
   FResultsView.Color:=$00302B23; FSettingsView.Color:=$00302B23;
 end else begin
   FHomeView.Color:=$00F7FAF9; FLaunchView.Color:=$00F7FAF9;
   FResultsView.Color:=$00F7FAF9; FSettingsView.Color:=$00F7FAF9;
 end;
end;
procedure TVisualShell.LoadAppearance;
var I:TIniFile; FileName:String;
begin
 FileName:=(IncludeTrailingPathDelimiter(GetAppConfigDir(False))+'AgrinesRO'+PathDelim)+'agrinest-ui-display.ini';
 I:=TIniFile.Create(FileName);
 try FTheme:=I.ReadString('Appearance','Theme','light'); finally I.Free end;
 if FLanguageChoice<>nil then begin
   if IsPersianUI then FLanguageChoice.ItemIndex:=0 else FLanguageChoice.ItemIndex:=1;
 end;
 if FThemeChoice<>nil then begin
   if FTheme='dark' then FThemeChoice.ItemIndex:=1 else FThemeChoice.ItemIndex:=0;
  end;
  ThemeChanged(nil);
end;
procedure TVisualShell.BackupScientificData(Sender:TObject);
var
  Dialog:TSelectDirectoryDialog;
  Rec:TSearchRec;
  SrcDir,DstDir,SourceName,TargetName:String;
  SourceStream,DestStream:TFileStream;
  Count:Integer;
  procedure CopyGroup(const Mask:String);
  begin
    if SysUtils.FindFirst(SrcDir+Mask,faAnyFile,Rec)=0 then
    try
      repeat
        if (Rec.Attr and faDirectory)=0 then begin
          SourceName:=SrcDir+Rec.Name;
          TargetName:=DstDir+Rec.Name;
          SourceStream:=TFileStream.Create(SourceName,fmOpenRead or fmShareDenyNone);
          try
            DestStream:=TFileStream.Create(TargetName,fmCreate);
            try DestStream.CopyFrom(SourceStream,0)
            finally DestStream.Free end;
          finally SourceStream.Free end;
          Inc(Count);
        end;
      until SysUtils.FindNext(Rec)<>0;
    finally SysUtils.FindClose(Rec) end;
  end;
begin
  Dialog:=TSelectDirectoryDialog.Create(Self);
  try
    try
      Dialog.Title:=UIText('انتخاب پوشه پشتیبان‌گیری AGRINEST','Select AGRINEST backup folder');
      if not Dialog.Execute then Exit;
      SrcDir:=IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
      DstDir:=IncludeTrailingPathDelimiter(Dialog.FileName)+
        'AGRINEST-Backup-'+FormatDateTime('yyyymmdd-hhnnss',Now)+PathDelim;
      if not ForceDirectories(DstDir) then
        raise Exception.Create(UIText('ساخت پوشه پشتیبان ممکن نیست: ','Unable to create backup folder: ')+DstDir);
      Count:=0;
      CopyGroup('*.dbf');
      CopyGroup('*.csv');
      CopyGroup('*.ini');
      if Count=0 then ShowMessage(UIText('فایل داده‌ای در پوشه نصب پیدا نشد.', 'No data files were found in the installation folder.'))
      else ShowMessage(IntToStr(Count)+UIText(' فایل در پوشه زیر ذخیره شد:', ' files were saved in the following folder:')+LineEnding+DstDir);
    except on E:Exception do ShowMessage(UIText('خطای پشتیبان‌گیری: ', 'Backup error: ')+E.Message) end;
  finally Dialog.Free end;
end;

procedure TVisualShell.SaveAppearance(Sender:TObject);
var Ini:TIniFile; Dir:String;
begin
 Dir:=(IncludeTrailingPathDelimiter(GetAppConfigDir(False))+'AgrinesRO'+PathDelim);
 if not DirectoryExists(Dir) then ForceDirectories(Dir);
 Ini:=TIniFile.Create(Dir+'agrinest-ui-display.ini');
 try Ini.WriteString('Appearance','Theme',FTheme); finally Ini.Free end;
 FSaveSettings.Caption:=UIText('تنظیمات ظاهری ذخیره شد', 'Appearance settings saved');
end;
{ Only static shell captions and hints are localized. Scientific grids, input
  values and database keys are deliberately excluded. }
function ShellText(const Value:String):String;
begin
 Result:=Value;
 if (Value='دسترسی سریع') or (Value='Quick access') then Exit(UIText('دسترسی سریع','Quick access'));
 if (Value='محاسبه جدید') or (Value='New calculation') then Exit(UIText('محاسبه جدید','New calculation'));
 if (Value='باز کردن فرمول') or (Value='Open formula') then Exit(UIText('باز کردن فرمول','Open formula'));
 if (Value='مشاهده نتایج') or (Value='View results') then Exit(UIText('مشاهده نتایج','View results'));
 if (Value='آزمایش کیفیت آب') or (Value='Water quality analysis') then Exit(UIText('آزمایش کیفیت آب','Water quality analysis'));
 if (Value='راهنمای برنامه') or (Value='User guide') then Exit(UIText('راهنمای برنامه','User guide'));
 if (Value='درباره اگرینست') or (Value='About Agrinest') then Exit(UIText('درباره اگرینست','About Agrinest'));
 if (Value='راهنمای ۹فصلی') or (Value='Nine-chapter guide') then Exit(UIText('راهنمای ۹فصلی','Nine-chapter guide'));
 if (Value='وب‌سایت agrinest.ir') or (Value='Website agrinest.ir') then Exit(UIText('وب‌سایت agrinest.ir','Website agrinest.ir'));
 if (Value='پرونده تغذیه') or (Value='Nutrition workspace') then Exit(UIText('پرونده تغذیه','Nutrition workspace'));
 if (Value='آزمایش آب تا بررسی محلول') or (Value='Water analysis to solution review') then Exit(UIText('آزمایش آب تا بررسی محلول','Water analysis to solution review'));
 if (Value='محاسبه محلول غذایی') or (Value='Nutrient solution calculation') then Exit(UIText('محاسبه محلول غذایی','Nutrient solution calculation'));
 if (Value='ورود به محاسبه‌گر') or (Value='Open calculator') then Exit(UIText('ورود به محاسبه‌گر','Open calculator'));
 if (Value='طراحی محلول A/B') or (Value='Stock A/B design') then Exit(UIText('طراحی محلول A/B','Stock A/B design'));
 if (Value='فرم واقعی محاسبه') or (Value='Native calculation form') then Exit(UIText('فرم واقعی محاسبه','Native calculation form'));
 if (Value='بانک فرمول‌های علمی') or (Value='Scientific formula bank') then Exit(UIText('بانک فرمول‌های علمی','Scientific formula bank'));
 if (Value='مشاهده بانک یکپارچه') or (Value='View unified bank') then Exit(UIText('مشاهده بانک یکپارچه','View unified bank'));
 if (Value='مدیریت اقلیم') or (Value='Climate management') then Exit(UIText('مدیریت اقلیم','Climate management'));
 if (Value='VPD هوا و برگ') or (Value='Air and leaf VPD') then Exit(UIText('VPD هوا و برگ','Air and leaf VPD'));
 if (Value='مراحل رشد گیاه') or (Value='Plant growth stages') then Exit(UIText('مراحل رشد گیاه','Plant growth stages'));
 if (Value='در دست توسعه') or (Value='Under development') then Exit(UIText('در دست توسعه','Under development'));
 if (Value='کشت‌های گلخانه‌ای') or (Value='Greenhouse crops') then Exit(UIText('کشت‌های گلخانه‌ای','Greenhouse crops'));
 if (Value='خاک و بستر کشت') or (Value='Soil and growing media') then Exit(UIText('خاک و بستر کشت','Soil and growing media'));
 if (Value='درباره برنامه') or (Value='About the application') then Exit(UIText('درباره برنامه','About the application'));
 if (Value='تنظیمات پیشرفته') or (Value='Advanced settings') then Exit(UIText('تنظیمات پیشرفته','Advanced settings'));
 if (Value='منابع علمی (به‌زودی)') or (Value='Scientific references (coming soon)') then Exit(UIText('منابع علمی (به‌زودی)','Scientific references (coming soon)'));
 if (Value='منابع علمی') or (Value='Scientific references') then Exit(UIText('منابع علمی','Scientific references'));
 if (Value='راهنمای کامل') or (Value='Complete guide') then Exit(UIText('راهنمای کامل','Complete guide'));
 if (Value='شروع محاسبه') or (Value='Start calculation') then Exit(UIText('شروع محاسبه','Start calculation'));
 if (Value='ورود به محاسبه‌گر اصلی') or (Value='Open native calculator') then Exit(UIText('ورود به محاسبه‌گر اصلی','Open native calculator'));
 if (Value='انتخاب مواد') or (Value='Select materials') then Exit(UIText('انتخاب مواد','Select materials'));
 if (Value='پارامترهای آب') or (Value='Water parameters') then Exit(UIText('پارامترهای آب','Water parameters'));
 if (Value='راهنمای روش محاسبه') or (Value='Calculation method guide') then Exit(UIText('راهنمای روش محاسبه','Calculation method guide'));
 if (Value='محاسبه‌گر واقعی HydroBuddy') or (Value='Native HydroBuddy calculator') then Exit(UIText('محاسبه‌گر واقعی HydroBuddy','Native HydroBuddy calculator'));
 if (Value='بانک کود و مواد') or (Value='Fertilizer and material bank') then Exit(UIText('بانک کود و مواد','Fertilizer and material bank'));
 if (Value='بانک یکپارچه سه موتور') or (Value='Unified three-engine bank') then Exit(UIText('بانک یکپارچه سه موتور','Unified three-engine bank'));
 if (Value='آزمایش آب') or (Value='Water analysis') then Exit(UIText('آزمایش آب','Water analysis'));
 if (Value='کیفیت آب موجود') or (Value='Available water quality') then Exit(UIText('کیفیت آب موجود','Available water quality'));
 if (Value='فرمول‌ها') or (Value='Formulas') then Exit(UIText('فرمول‌ها','Formulas'));
 if (Value='منبع، مرحله و مقادیر') or (Value='Source, stage and quantities') then Exit(UIText('منبع، مرحله و مقادیر','Source, stage and quantities'));
 if (Value='محلول مادر A/B') or (Value='Stock solutions A/B') then Exit(UIText('محلول مادر A/B','Stock solutions A/B'));
 if (Value='محاسبه در فرم اصلی') or (Value='Calculate in native form') then Exit(UIText('محاسبه در فرم اصلی','Calculate in native form'));
 if (Value='راهنمای اقلیم') or (Value='Climate guide') then Exit(UIText('راهنمای اقلیم','Climate guide'));
 if (Value='راهنمای تحلیل دستی') or (Value='Manual analysis guide') then Exit(UIText('راهنمای تحلیل دستی','Manual analysis guide'));
 if (Value='اقلیم و VPD') or (Value='Climate and VPD') then Exit(UIText('اقلیم و VPD','Climate and VPD'));
 if (Value='دمای هوا و رطوبت') or (Value='Air temperature and humidity') then Exit(UIText('دمای هوا و رطوبت','Air temperature and humidity'));
 if (Value='اختلاط آب چاه و RO') or (Value='Well and RO water blending') then Exit(UIText('اختلاط آب چاه و RO','Well and RO water blending'));
 if (Value='موازنه عناصر آب') or (Value='Water element balance') then Exit(UIText('موازنه عناصر آب','Water element balance'));
 if (Value='برای هر محاسبه، ابزار مربوط را از همین صفحه باز کنید.') or (Value='Open the relevant tool from this page for each calculation.') then Exit(UIText('برای هر محاسبه، ابزار مربوط را از همین صفحه باز کنید.','Open the relevant tool from this page for each calculation.'));
 if (Value='نتایج واقعی محاسبه — AGRINEST') or (Value='Actual calculation results — AGRINEST') then Exit(UIText('نتایج واقعی محاسبه — AGRINEST','Actual calculation results — AGRINEST'));
 if (Value='اگر هنوز محاسبه‌ای انجام نشده است، ابتدا وارد محاسبه‌گر شوید.') or (Value='If no calculation has been performed, open the calculator first.') then Exit(UIText('اگر هنوز محاسبه‌ای انجام نشده است، ابتدا وارد محاسبه‌گر شوید.','If no calculation has been performed, open the calculator first.'));
 if (Value='غلظت عناصر و خطاها') or (Value='Element concentrations and errors') then Exit(UIText('غلظت عناصر و خطاها','Element concentrations and errors'));
 if (Value='فهرست کودها، مقادیر و هزینه') or (Value='Fertilizers, quantities and cost') then Exit(UIText('فهرست کودها، مقادیر و هزینه','Fertilizers, quantities and cost'));
 if (Value='باز کردن نتایج اصلی') or (Value='Open native results') then Exit(UIText('باز کردن نتایج اصلی','Open native results'));
 if (Value='تازه‌سازی نتایج واقعی') or (Value='Refresh actual results') then Exit(UIText('تازه‌سازی نتایج واقعی','Refresh actual results'));
 if (Value='باز کردن محاسبه‌گر') or (Value='Open calculation form') then Exit(UIText('باز کردن محاسبه‌گر','Open calculation form'));
 if (Value='تنظیمات عمومی اگرینست') or (Value='General Agrinest settings') then Exit(UIText('تنظیمات عمومی اگرینست','General Agrinest settings'));
 if (Value='زبان و رابط کاربری') or (Value='Language and interface') then Exit(UIText('زبان و رابط کاربری','Language and interface'));
 if (Value='واحدها و استانداردهای علمی') or (Value='Scientific units and standards') then Exit(UIText('واحدها و استانداردهای علمی','Scientific units and standards'));
 if (Value='قالب اعداد و ظاهر') or (Value='Number format and appearance') then Exit(UIText('قالب اعداد و ظاهر','Number format and appearance'));
 if (Value='واحدهای واقعی محاسبه در فرم اصلی و بخش تنظیمات خودِ موتور انتخاب می‌شوند.') or (Value='Actual calculation units are selected in the native form and engine settings.') then Exit(UIText('واحدهای واقعی محاسبه در فرم اصلی و بخش تنظیمات خودِ موتور انتخاب می‌شوند.','Actual calculation units are selected in the native form and engine settings.'));
 if (Value='تنظیم دقت ابزار اندازه‌گیری') or (Value='Set instrument precision') then Exit(UIText('تنظیم دقت ابزار اندازه‌گیری','Set instrument precision'));
 if (Value='پارامترهای کیفیت آب') or (Value='Water quality parameters') then Exit(UIText('پارامترهای کیفیت آب','Water quality parameters'));
 if (Value='داده‌ها و فرمول‌های علمی با تغییر ظاهر دست‌نخورده باقی می‌مانند.') or (Value='Scientific data and formulas are unaffected by appearance changes.') then Exit(UIText('داده‌ها و فرمول‌های علمی با تغییر ظاهر دست‌نخورده باقی می‌مانند.','Scientific data and formulas are unaffected by appearance changes.'));
 if (Value='زبان نرم‌افزار:') or (Value='Application language:') then Exit(UIText('زبان نرم‌افزار:','Application language:'));
 if (Value='قالب ظاهری:') or (Value='Appearance theme:') then Exit(UIText('قالب ظاهری:','Appearance theme:'));
 if (Value='روشن') or (Value='Light') then Exit(UIText('روشن','Light'));
 if (Value='تیره') or (Value='Dark') then Exit(UIText('تیره','Dark'));
 if (Value='سیستمی') or (Value='System') then Exit(UIText('سیستمی','System'));
 if (Value='مدیریت داده‌ها و تنظیمات') or (Value='Data and settings management') then Exit(UIText('مدیریت داده‌ها و تنظیمات','Data and settings management'));
 if (Value='گزینه‌های پشتیبان‌گیری و بازیابی داده‌ها در این پوسته فعال نشده‌اند تا داده‌های اصلی آسیب نبینند.') or (Value='Backup and restore options are not enabled in this shell to protect original data.') then Exit(UIText('گزینه‌های پشتیبان‌گیری و بازیابی داده‌ها در این پوسته فعال نشده‌اند تا داده‌های اصلی آسیب نبینند.','Backup and restore options are not enabled in this shell to protect original data.'));
 if (Value='پشتیبان‌گیری از داده‌ها') or (Value='Back up data') then Exit(UIText('پشتیبان‌گیری از داده‌ها','Back up data'));
 if (Value='ذخیره تنظیمات ظاهری') or (Value='Save appearance settings') then Exit(UIText('ذخیره تنظیمات ظاهری','Save appearance settings'));
 if (Value='تنظیمات ظاهری ذخیره شد') or (Value='Appearance settings saved') then Exit(UIText('تنظیمات ظاهری ذخیره شد','Appearance settings saved'));
 if (Value='این قابلیت هنوز در موتور فعلی پیاده‌سازی نشده است') or (Value='This feature is not implemented in the current engine') then Exit(UIText('این قابلیت هنوز در موتور فعلی پیاده‌سازی نشده است','This feature is not implemented in the current engine'));
 if (Value='به‌زودی — هنوز به موتور فعلی متصل نیست') or (Value='Coming soon — not connected to the current engine') then Exit(UIText('به‌زودی — هنوز به موتور فعلی متصل نیست','Coming soon — not connected to the current engine'));
 if (Value='استودیو تغذیه گیاه') or (Value='Plant nutrition studio') then Exit(UIText('استودیو تغذیه گیاه','Plant nutrition studio'));
 if (Value='نرم‌افزار تخصصی محاسبه و طراحی محلول غذایی گیاهان') or (Value='Specialist software for nutrient solution calculation and design') then Exit(UIText('نرم‌افزار تخصصی محاسبه و طراحی محلول غذایی گیاهان','Specialist software for nutrient solution calculation and design'));
 if (Value='کشت خاکی  |  هیدروپونیک  |  بسترهای کشت') or (Value='Soil  |  Hydroponics  |  Growing media') then Exit(UIText('کشت خاکی  |  هیدروپونیک  |  بسترهای کشت','Soil  |  Hydroponics  |  Growing media'));
 if (Value='محاسبه محلول غذایی گیاهان') or (Value='Plant nutrient solution calculation') then Exit(UIText('محاسبه محلول غذایی گیاهان','Plant nutrient solution calculation'));
 if (Value='بانک کود و فرمول‌های تغذیه') or (Value='Fertilizer and nutrition formula bank') then Exit(UIText('بانک کود و فرمول‌های تغذیه','Fertilizer and nutrition formula bank'));
 if (Value='بررسی کیفیت آب') or (Value='Water quality assessment') then Exit(UIText('بررسی کیفیت آب','Water quality assessment'));
 if (Value='آزمایشگاه هوشمند') or (Value='Smart laboratory') then Exit(UIText('آزمایشگاه هوشمند','Smart laboratory'));
 if (Value='محاسبه‌گر') or (Value='Calculator') then Exit(UIText('محاسبه‌گر','Calculator'));
 if (Value='بانک فرمول‌ها') or (Value='Formula bank') then Exit(UIText('بانک فرمول‌ها','Formula bank'));
 if (Value='انتخاب فرمول') or (Value='Select formula') then Exit(UIText('انتخاب فرمول','Select formula'));
 if (Value='VPD؛ به‌زودی') or (Value='VPD — coming soon') then Exit(UIText('VPD؛ به‌زودی','VPD — coming soon'));
 if (Value='کشت گلخانه‌ای') or (Value='Greenhouse cultivation') then Exit(UIText('کشت گلخانه‌ای','Greenhouse cultivation'));
 if (Value='صفحه اصلی') or (Value='Home') then Exit(UIText('صفحه اصلی','Home'));
 if (Value='محاسبه محلول') or (Value='Solution calculation') then Exit(UIText('محاسبه محلول','Solution calculation'));
 if (Value='مواد و کودها') or (Value='Materials and fertilizers') then Exit(UIText('مواد و کودها','Materials and fertilizers'));
 if (Value='آزمایشگاه آب') or (Value='Water laboratory') then Exit(UIText('آزمایشگاه آب','Water laboratory'));
 if (Value='تنظیمات') or (Value='Settings') then Exit(UIText('تنظیمات','Settings'));
 if (Value='راهنما') or (Value='Guide') then Exit(UIText('راهنما','Guide'));
 if (Value='آزمایشگاه') or (Value='Laboratory') then Exit(UIText('آزمایشگاه','Laboratory'));
 if (Value='فرمول‌های آماده') or (Value='Ready-made formulas') then Exit(UIText('فرمول‌های آماده','Ready-made formulas'));
 if (Value='تهیه محلول غذایی') or (Value='Nutrient solution preparation') then Exit(UIText('تهیه محلول غذایی','Nutrient solution preparation'));
 if (Value='مشخصات و خلوص') or (Value='Specifications and purity') then Exit(UIText('مشخصات و خلوص','Specifications and purity'));
 if (Value='کیفیت آب') or (Value='Water quality') then Exit(UIText('کیفیت آب','Water quality'));
 if (Value='فلفل') or (Value='Pepper') then Exit(UIText('فلفل','Pepper'));
 if (Value='گوجه‌فرنگی') or (Value='Tomato') then Exit(UIText('گوجه‌فرنگی','Tomato'));
 if (Value='خیار') or (Value='Cucumber') then Exit(UIText('خیار','Cucumber'));
 if (Value='بادمجان') or (Value='Eggplant') then Exit(UIText('بادمجان','Eggplant'));
 if (Value='توت‌فرنگی') or (Value='Strawberry') then Exit(UIText('توت‌فرنگی','Strawberry'));
 if (Value='کاهو') or (Value='Lettuce') then Exit(UIText('کاهو','Lettuce'));
 if (Value='خربزه') or (Value='Melon') then Exit(UIText('خربزه','Melon'));
 if (Value='هیدروپونیک') or (Value='Hydroponics') then Exit(UIText('هیدروپونیک','Hydroponics'));
 if (Value='کشت خاکی') or (Value='Soil cultivation') then Exit(UIText('کشت خاکی','Soil cultivation'));
 if (Value='بستر کشت') or (Value='Growing medium') then Exit(UIText('بستر کشت','Growing medium'));
 if (Value='تغذیه گیاه') or (Value='Plant nutrition') then Exit(UIText('تغذیه گیاه','Plant nutrition'));
 if (Value='محاسبه و طراحی محلول غذایی') or (Value='Nutrient solution calculation and design') then Exit(UIText('محاسبه و طراحی محلول غذایی','Nutrient solution calculation and design'));
 if (Value='به اگرینست، استودیو تغذیه گیاه خوش آمدید') or (Value='Welcome to Agrinest Plant Nutrition Studio') then Exit(UIText('به اگرینست، استودیو تغذیه گیاه خوش آمدید','Welcome to Agrinest Plant Nutrition Studio'));
 if (Value='محاسبه و طراحی محلول غذایی برای کشت‌های خاکی، هیدروپونیک و بسترها') or (Value='Design nutrient solutions for soil, hydroponics and growing media') then Exit(UIText('محاسبه و طراحی محلول غذایی برای کشت‌های خاکی، هیدروپونیک و بسترها','Design nutrient solutions for soil, hydroponics and growing media'));
 if (Value='آخرین فعالیت‌ها') or (Value='Recent activity') then Exit(UIText('آخرین فعالیت‌ها','Recent activity'));
 if (Value='نمایش تاریخچه فعالیت‌ها پس از اتصال ماژول مربوطه') or (Value='Activity history will appear when the relevant module is connected') then Exit(UIText('نمایش تاریخچه فعالیت‌ها پس از اتصال ماژول مربوطه','Activity history will appear when the relevant module is connected'));
 if (Value='باز کردن فرمول موجود') or (Value='Open existing formula') then Exit(UIText('باز کردن فرمول موجود','Open existing formula'));
 if (Value='پوشش کشت‌ها') or (Value='Supported crops') then Exit(UIText('پوشش کشت‌ها','Supported crops'));
 if (Value='سیستم‌های کشت و مدیریت تغذیه') or (Value='Growing systems and nutrition management') then Exit(UIText('سیستم‌های کشت و مدیریت تغذیه','Growing systems and nutrition management'));
 if (Value='بانک کود و فرمول') or (Value='Fertilizer and formula bank') then Exit(UIText('بانک کود و فرمول','Fertilizer and formula bank'));
 if (Value='محلول‌های مادر A و B') or (Value='Stock solutions A and B') then Exit(UIText('محلول‌های مادر A و B','Stock solutions A and B'));
 if (Value='درباره نسخه V4.2') or (Value='About version V4.2') then Exit(UIText('درباره نسخه V4.2','About version V4.2'));
 if (Value='نتایج محاسبه محلول غذایی | AGRINEST') or (Value='Nutrient solution results | AGRINEST') then Exit(UIText('نتایج محاسبه محلول غذایی | AGRINEST','Nutrient solution results | AGRINEST'));
 if (Value='برای مشاهده خروجی، محاسبه را اجرا کنید.') or (Value='Run the calculation to view results.') then Exit(UIText('برای مشاهده خروجی، محاسبه را اجرا کنید.','Run the calculation to view results.'));
 if (Value='تنظیمات اگرینست') or (Value='Agrinest settings') then Exit(UIText('تنظیمات اگرینست','Agrinest settings'));
 if (Value='زبان، رنگ‌بندی، اندازه قلم و مدیریت داده‌ها') or (Value='Language, theme, font size and data management') then Exit(UIText('زبان، رنگ‌بندی، اندازه قلم و مدیریت داده‌ها','Language, theme, font size and data management'));
 if (Value='واحدها و استانداردها') or (Value='Units and standards') then Exit(UIText('واحدها و استانداردها','Units and standards'));
 if (Value='دقت ابزار') or (Value='Instrument precision') then Exit(UIText('دقت ابزار','Instrument precision'));
 if (Value='زبان برنامه') or (Value='Application language') then Exit(UIText('زبان برنامه','Application language'));
 if (Value='طرح رنگ') or (Value='Color theme') then Exit(UIText('طرح رنگ','Color theme'));
 if (Value='اندازه قلم') or (Value='Font size') then Exit(UIText('اندازه قلم','Font size'));
 if (Value='قالب اعداد و نمایش') or (Value='Number format and display') then Exit(UIText('قالب اعداد و نمایش','Number format and display'));
 if (Value='تنظیم دقت ابزار اصلی') or (Value='Set native instrument precision') then Exit(UIText('تنظیم دقت ابزار اصلی','Set native instrument precision'));
 if (Value='گزینه‌های بالا صرفاً نمایشی هستند') or (Value='The options above are for display only') then Exit(UIText('گزینه‌های بالا صرفاً نمایشی هستند','The options above are for display only'));
 if (Value='مدیریت داده‌ها') or (Value='Data management') then Exit(UIText('مدیریت داده‌ها','Data management'));
 if (Value='پشتیبان‌گیری از فایل‌های موجود') or (Value='Back up existing files') then Exit(UIText('پشتیبان‌گیری از فایل‌های موجود','Back up existing files'));
 if (Value='پشتیبان‌گیری') or (Value='Backup') then Exit(UIText('پشتیبان‌گیری','Backup'));
 if (Value='بازیابی داده‌ها') or (Value='Restore data') then Exit(UIText('بازیابی داده‌ها','Restore data'));
 if (Value='بازنشانی ظاهر') or (Value='Reset appearance') then Exit(UIText('بازنشانی ظاهر','Reset appearance'));
 if (Value='گزینه‌های نمایش و عملکرد') or (Value='Display and behavior options') then Exit(UIText('گزینه‌های نمایش و عملکرد','Display and behavior options'));
 if (Value='نمایش راهنمای کوتاه روی عناصر') or (Value='Show tooltips') then Exit(UIText('نمایش راهنمای کوتاه روی عناصر','Show tooltips'));
 if (Value='ذخیره خودکار ظاهر') or (Value='Automatically save appearance') then Exit(UIText('ذخیره خودکار ظاهر','Automatically save appearance'));
 if (Value='نمایش واحدها کنار اعداد (نمایشی)') or (Value='Show units next to values (display only)') then Exit(UIText('نمایش واحدها کنار اعداد (نمایشی)','Show units next to values (display only)'));
 if (Value='پخش صدای رابط کاربری') or (Value='Play interface sounds') then Exit(UIText('پخش صدای رابط کاربری','Play interface sounds'));
 if (Value='تنظیمات علمی و داده‌های اصلی بدون تغییر باقی می‌مانند.') or (Value='Scientific settings and original data remain unchanged.') then Exit(UIText('تنظیمات علمی و داده‌های اصلی بدون تغییر باقی می‌مانند.','Scientific settings and original data remain unchanged.'));
 if (Value='بازگشت به صفحه اصلی') or (Value='Return home') then Exit(UIText('بازگشت به صفحه اصلی','Return home'));
 if (Value='جدول‌های زیر مستقیماً از نتایج محاسبه‌گر گرفته شده‌اند.') or (Value='The tables below come directly from the calculator results.') then Exit(UIText('جدول‌های زیر مستقیماً از نتایج محاسبه‌گر گرفته شده‌اند.','The tables below come directly from the calculator results.'));
 if (Value='هنوز خروجی معتبری ثبت نشده است. ابتدا محاسبه را اجرا کنید.') or (Value='No valid result has been recorded. Run the calculation first.') then Exit(UIText('هنوز خروجی معتبری ثبت نشده است. ابتدا محاسبه را اجرا کنید.','No valid result has been recorded. Run the calculation first.'));
end;

procedure TranslateShellTree(Root:TWinControl);
var I:Integer; C:TControl; Prop:PPropInfo; OldValue,NewValue:String;
 procedure TranslateProperty(Widget:TControl;const Name:String);
 begin
  Prop:=GetPropInfo(Widget,Name);
  if Prop=nil then Exit;
  OldValue:=GetStrProp(Widget,Prop);
  NewValue:=ShellText(OldValue);
  if NewValue<>OldValue then SetStrProp(Widget,Prop,NewValue);
 end;
begin
 if Root=nil then Exit;
 for I:=0 to Root.ControlCount-1 do begin
  C:=Root.Controls[I];
  if (C is TLabel) or (C is TButton) or (C is TPanel) or (C is TCheckBox) then begin
   TranslateProperty(C,'Caption');
   TranslateProperty(C,'Hint');
  end;
  if (C is TWinControl) and not (C is TStringGrid) then
   TranslateShellTree(TWinControl(C));
 end;
end;

procedure TVisualShell.ApplyLanguage;
begin
 TranslateShellTree(FHomeBody);
 TranslateShellTree(FLaunchBody);
 TranslateShellTree(FResultsBody);
 TranslateShellTree(FSettingsBody);
 if FLanguageChoice<>nil then begin
   if IsPersianUI then FLanguageChoice.ItemIndex:=0 else FLanguageChoice.ItemIndex:=1;
 end;
 if IsPersianUI then begin
   FHome.Caption:='صفحه اصلی'; FLaunch.Caption:='محاسبه و تهیه محلول';
   FResults.Caption:='گزارش و نتایج'; FSettings.Caption:='تنظیمات';
 end else begin
   FHome.Caption:='Home'; FLaunch.Caption:='Solution preparation';
   FResults.Caption:='Results'; FSettings.Caption:='Settings';
 end;
end;
procedure TVisualShell.Build(Pages:TPageControl;
 RealElementResults,RealFertilizerResults:TStringGrid;OnNavigation:TNotifyEvent);
begin
 FPages:=Pages; FRawElem:=RealElementResults;
 FRawFert:=RealFertilizerResults; FAction:=OnNavigation;
 FHome:=TTabSheet.Create(Self);FHome.PageControl:=Pages;FHome.PageIndex:=0;
 FLaunch:=TTabSheet.Create(Self);FLaunch.PageControl:=Pages;FLaunch.PageIndex:=1;
 FResults:=TTabSheet.Create(Self);FResults.PageControl:=Pages;FResults.PageIndex:=2;
 FSettings:=TTabSheet.Create(Self);FSettings.PageControl:=Pages;
 BuildHome;BuildLaunch;BuildResults;BuildSettings;ApplyLanguage;
 CaptureLayout(FHomeBody,FHomeBody);
 CaptureLayout(FLaunchBody,FLaunchBody);
 CaptureLayout(FResultsBody,FResultsBody);
 CaptureLayout(FSettingsBody,FSettingsBody);
 Pages.ActivePage:=FHome;
 Reflow;
end;
end.
