unit Agrinest_Visual_Shell;
{$mode objfpc}{$H+}
{$codepage utf8}
interface
uses Classes, SysUtils, Dialogs, Forms, Controls, StdCtrls, ExtCtrls, ComCtrls,
     Graphics, Grids, Math, IniFiles, agriness_i18n;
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
      Dialog.Title:='انتخاب پوشه پشتیبان‌گیری AGRINEST';
      if not Dialog.Execute then Exit;
      SrcDir:=IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
      DstDir:=IncludeTrailingPathDelimiter(Dialog.FileName)+
        'AGRINEST-Backup-'+FormatDateTime('yyyymmdd-hhnnss',Now)+PathDelim;
      if not ForceDirectories(DstDir) then
        raise Exception.Create('ساخت پوشه پشتیبان ممکن نیست: '+DstDir);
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
procedure TVisualShell.ApplyLanguage;
begin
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
