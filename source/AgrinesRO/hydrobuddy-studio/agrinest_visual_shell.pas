unit Agrinest_Visual_Shell;
{$mode objfpc}{$H+}
{$codepage utf8}
interface
uses Classes, SysUtils, Dialogs, Forms, Controls, StdCtrls, ExtCtrls, ComCtrls,
     Graphics, Grids, Math, IniFiles, TypInfo, agriness_i18n;
const
  AGRINEST_UI_FONT_NAME = 'Vazirmatn'; // One central Windows UI font; scientific forms unchanged.
  AGRINEST_UI_MIN_FONT_SIZE = 9;
  AGRINEST_UI_BUTTON_SIZE = 12;
  AGRINEST_UI_TITLE_SIZE = 18;
  AGRINEST_UI_CARD_SIZE = 14;
  AGRINEST_UI_BODY_SIZE = 11;
  AGRINEST_SURFACE = $00F7FAF9;
  AGRINEST_CARD = clWhite;
  AGRINEST_SOFT_GREEN = $00E8F3EB;
  AGRINEST_TEXT = $00372412;
  AGRINEST_DARK_BG = $00302B23;
  AGRINEST_DARK_CARD = $003B342D;
type
  TLayoutAnchor = record
    Widget: TControl;
    Root: TPanel;
    BaseX, BaseY, BaseWidth, BaseHeight, BaseFont: Integer;
    BaseColor, BaseFontColor:TColor;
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
    FThemeButtons: array[0..2] of TButton;
    FHintChoice: TCheckBox;
    FAutoSaveChoice: TCheckBox;
    FSettingsPanels: array of record
      Widget: TPanel;
      LightColor: TColor;
    end;
    FOriginalLayout: array of TLayoutAnchor;
    FReflowing: Boolean;
    FExternalStyle:array of record Widget:TControl; Color,FontColor:TColor; FontSize:Integer; end;
    FFontChoice:TTrackBar;
    FSoundChoice:TCheckBox;
    FPreviewUnits:TCheckBox;
    FPreviewControls:array of TComboBox;
    FPreviewLabels:array of record
      Widget:TControl;
      FA,EN:String;
    end;
    procedure CaptureExternal(Parent:TWinControl);
    procedure ApplyExternalStyle;
    procedure FutureSelection(Sender:TObject);
    procedure ThemeButtonClick(Sender:TObject);
    procedure DisplayChoiceChanged(Sender:TObject);
    procedure ResetAppearance(Sender:TObject);
    procedure CaptureSettingsColors(Parent:TWinControl);
    procedure PreviewOnly(Sender:TObject);
    procedure RegisterCaption(C:TControl;const FA,EN:String);
    procedure CaptureLayout(Parent: TWinControl; Root: TPanel);
    procedure ReflowView(View: TScrollBox; Body: TPanel);
    procedure ActionClick(Sender: TObject);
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
    procedure Build(Pages: TPageControl; RealElementResults,RealFertilizerResults: TStringGrid;
      OnNavigation: TNotifyEvent);
    procedure ApplyLanguage;
    procedure RefreshResults;
    procedure RefreshLayout;
    procedure RegisterExternal(Parent:TWinControl);
    property HomeTab: TTabSheet read FHome;
    property LaunchTab: TTabSheet read FLaunch;
    property ResultTab: TTabSheet read FResults;
    property SettingsTab: TTabSheet read FSettings;
  end;
procedure LoadAgrinestArtwork(Picture:TPicture;const FileName:String);
implementation
{$IFDEF WINDOWS}
uses Windows, Registry, Process;
{$ENDIF}
function Asset(const Name: String): String;
begin
  Result:=ExtractFilePath(ParamStr(0))+'assets'+PathDelim+'ui'+PathDelim+Name;
end;
procedure LoadAgrinestArtwork(Picture:TPicture;const FileName:String);
var Candidate,TempName,Decoder:String;
{$IFDEF WINDOWS} P:TProcess; {$ENDIF}
begin
 Candidate:=ChangeFileExt(FileName,'.webp');
 {$IFDEF WINDOWS}
 Decoder:=Asset('tools'+PathDelim+'dwebp.exe');
 if FileExists(Candidate) and FileExists(Decoder) then begin
   TempName:=SysUtils.GetTempFileName(SysUtils.GetTempDir(False),'agr');
   SysUtils.DeleteFile(TempName);
   TempName:=TempName+'.png';
   P:=TProcess.Create(nil);
   try
     try
       P.Executable:=Decoder; P.Parameters.Add(Candidate);
       P.Parameters.Add('-quiet'); P.Parameters.Add('-o'); P.Parameters.Add(TempName);
       P.Options:=[poWaitOnExit,poNoConsole]; P.Execute;
       if P.ExitStatus=0 then begin Picture.LoadFromFile(TempName); Exit end;
     except
       // Keep the original raster as a compatibility fallback.
     end;
   finally P.Free; SysUtils.DeleteFile(TempName) end;
 end;
 {$ENDIF}
 if FileExists(FileName) then Picture.LoadFromFile(FileName);
end;

procedure TVisualShell.RefreshLayout;
begin Reflow; end;

procedure TVisualShell.FutureSelection(Sender:TObject);
begin
 if Sender is TButton then TButton(Sender).Font.Style:=[fsBold];
end;

procedure TVisualShell.CaptureExternal(Parent:TWinControl);
var I,N:Integer; C:TControl;
begin
 for I:=0 to Parent.ControlCount-1 do begin
   C:=Parent.Controls[I];
   if (C is TPanel) or (C is TLabel) or (C is TMemo) or
      (C is TButton) or (C is TCheckBox) or (C is TComboBox) or
      (C is TScrollBox) then begin
     N:=Length(FExternalStyle); SetLength(FExternalStyle,N+1);
     FExternalStyle[N].Widget:=C;
     if C is TPanel then begin
       FExternalStyle[N].Color:=TPanel(C).Color;
       FExternalStyle[N].FontColor:=TPanel(C).Font.Color;
       FExternalStyle[N].FontSize:=TPanel(C).Font.Size;
     end else if C is TLabel then begin
       FExternalStyle[N].FontColor:=TLabel(C).Font.Color;
       FExternalStyle[N].FontSize:=TLabel(C).Font.Size;
     end else if C is TMemo then begin
       FExternalStyle[N].Color:=TMemo(C).Color;
       FExternalStyle[N].FontColor:=TMemo(C).Font.Color;
       FExternalStyle[N].FontSize:=TMemo(C).Font.Size;
     end else if C is TScrollBox then
       FExternalStyle[N].Color:=TScrollBox(C).Color
     else if C is TButton then FExternalStyle[N].FontSize:=TButton(C).Font.Size
     else if C is TCheckBox then FExternalStyle[N].FontSize:=TCheckBox(C).Font.Size
     else if C is TComboBox then FExternalStyle[N].FontSize:=TComboBox(C).Font.Size;
   end;
   if C is TWinControl then CaptureExternal(TWinControl(C));
 end;
end;

procedure TVisualShell.RegisterExternal(Parent:TWinControl);
begin
 if Parent=nil then Exit;
 CaptureExternal(Parent);
 ApplyExternalStyle;
end;

procedure TVisualShell.ApplyExternalStyle;
var I:Integer; C:TControl; Dark:Boolean; F:Integer;
begin
 Dark:=FHomeView.Color=AGRINEST_DARK_BG;
 for I:=0 to High(FExternalStyle) do begin
   C:=FExternalStyle[I].Widget;
   F:=FExternalStyle[I].FontSize;
   if (F>0) and (FFontChoice<>nil) then
      F:=Max(9,Round(F*FFontChoice.Position/100));
   if C is TPanel then begin
     TPanel(C).ParentBackground:=False;
     if Dark then begin TPanel(C).Color:=AGRINEST_DARK_CARD; TPanel(C).Font.Color:=clWhite end
     else begin TPanel(C).Color:=FExternalStyle[I].Color; TPanel(C).Font.Color:=FExternalStyle[I].FontColor end;
   end else if C is TLabel then begin
     if Dark then TLabel(C).Font.Color:=clWhite else TLabel(C).Font.Color:=FExternalStyle[I].FontColor;
     if F>0 then TLabel(C).Font.Size:=F;
   end else if C is TMemo then begin
     if Dark then begin TMemo(C).Color:=AGRINEST_DARK_CARD; TMemo(C).Font.Color:=clWhite end
     else begin TMemo(C).Color:=FExternalStyle[I].Color; TMemo(C).Font.Color:=FExternalStyle[I].FontColor end;
     if F>0 then TMemo(C).Font.Size:=F;
   end else if C is TScrollBox then begin
     if Dark then TScrollBox(C).Color:=AGRINEST_DARK_BG else TScrollBox(C).Color:=FExternalStyle[I].Color;
   end else if C is TButton then begin if F>0 then TButton(C).Font.Size:=F end
   else if C is TCheckBox then begin if F>0 then TCheckBox(C).Font.Size:=F end
   else if C is TComboBox then begin if F>0 then TComboBox(C).Font.Size:=F end;
 end;
end;

constructor TVisualShell.Create(AOwner: TComponent);
begin inherited Create(AOwner); FTheme:='light'; end;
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
procedure TVisualShell.ActionClick(Sender: TObject);
var Card:TPanel;
begin
 if not (Sender is TComponent) then Exit;
 Card:=HomeCardOf(Sender);
 if (Card<>nil) and ((FSoundChoice=nil) or FSoundChoice.Checked) then begin
   {$IFDEF WINDOWS}
   Windows.MessageBeep(0);
   {$ENDIF}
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
 Result.Font.Color:=AGRINEST_TEXT; Result.ParentFont:=False;
 Result.Transparent:=True; Result.WordWrap:=True;
end;
function TVisualShell.AddButton(Parent: TWinControl; Left,Top,Width,Height: Integer;
 const Value:String; TagValue:Integer; EnabledValue:Boolean): TButton;
begin
 Result:=TButton.Create(Self); Result.Parent:=Parent; Result.SetBounds(Left,Top,Width,Height);
 Result.Caption:=Value; Result.Tag:=TagValue; Result.OnClick:=@ActionClick;
 Result.Font.Name:=AGRINEST_UI_FONT_NAME; Result.Font.Size:=AGRINEST_UI_BUTTON_SIZE;
 Result.ParentFont:=False;
 Result.Enabled:=EnabledValue; Result.ShowHint:=True;
 if not EnabledValue then Result.Hint:='این قابلیت هنوز در موتور فعلی پیاده‌سازی نشده است';
end;
function TVisualShell.MakeView(ATab:TTabSheet; out Body:TPanel):TScrollBox;
begin
 Result:=TScrollBox.Create(Self); Result.Parent:=ATab;
 Result.Align:=alClient; Result.BorderStyle:=bsNone;
 Result.Color:=AGRINEST_SURFACE; Result.ParentColor:=False;
 Result.OnResize:=@TabResize;
 Body:=AddPanel(Result,0,0,1360,900,AGRINEST_SURFACE);
end;
procedure TVisualShell.AddHero(Parent:TWinControl;const AssetName:String;out Image:TImage);
begin
 Image:=TImage.Create(Self); Image.Parent:=Parent;
 Image.SetBounds(12,12,1336,213);
 Image.Proportional:=True; Image.Center:=True; Image.Stretch:=True;
 LoadAgrinestArtwork(Image.Picture,Asset(AssetName));
end;
function TVisualShell.AddCard(Parent:TWinControl;L,T,W,H:Integer;
 const Title,Description,IconName:String;TagValue:Integer;EnabledValue:Boolean):TPanel;
var Pic:TImage; Txt:TLabel; Strip:TPanel;
begin
 Result:=AddPanel(Parent,L,T,W,H,clWhite);
 Result.BevelOuter:=bvNone; Result.BevelWidth:=1; Result.Tag:=TagValue;
 Result.Cursor:=crHandPoint; Result.Enabled:=True;
 Result.OnMouseDown:=@HomeCardMouseDown;
 Result.OnMouseUp:=@HomeCardMouseUp;
 Result.ShowHint:=True;
 if not EnabledValue then Result.Hint:='به‌زودی — هنوز به موتور فعلی متصل نیست'
 else Result.Hint:=Title;
 Result.OnClick:=@ActionClick;
 Pic:=TImage.Create(Self);Pic.Parent:=Result; Pic.SetBounds((W-76) div 2,10,76,76);
 Pic.Proportional:=True;Pic.Center:=True;Pic.Stretch:=True;
 Pic.Tag:=TagValue; Pic.Cursor:=crHandPoint;
 Pic.OnClick:=@ActionClick;
 Pic.OnMouseDown:=@HomeCardMouseDown;
 Pic.OnMouseUp:=@HomeCardMouseUp;
 LoadAgrinestArtwork(Pic.Picture,Asset(IconName));
 Txt:=AddText(Result,8,84,W-16,58,Title,AGRINEST_UI_CARD_SIZE,True);
 Txt.Tag:=TagValue; Txt.Cursor:=crHandPoint;
 Txt.OnClick:=@ActionClick;
 Txt.OnMouseDown:=@HomeCardMouseDown;
 Txt.OnMouseUp:=@HomeCardMouseUp;
 Txt:=AddText(Result,8,143,W-16,Max(24,H-160),Description,AGRINEST_UI_BODY_SIZE,False);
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
var P:TPanel; Art:TImage;
begin
 FHomeView:=MakeView(FHome,FHomeBody);
 // Home page fits the visible client rectangle; other pages keep their own scroll behavior.
 FHomeView.AutoScroll:=False;
 FHomeView.HorzScrollBar.Visible:=False;
 FHomeView.VertScrollBar.Visible:=False;
 FHomeBody.SetBounds(0,0,1360,720);
 P:=AddPanel(FHomeBody,10,8,1340,205,AGRINEST_SOFT_GREEN);
 // home_hero.jpg is retained as legacy source; this banner has real text.
 AddHero(P,'hero-photo.jpg',FHeroHome); FHeroHome.SetBounds(0,0,450,205);
 AddHero(P,'brand-logo.png',Art); Art.SetBounds(545,9,380,82);
 AddText(P,465,91,850,38,'استودیو تغذیه گیاه',20,True);
 AddText(P,465,132,850,35,'نرم‌افزار تخصصی محاسبه و طراحی محلول غذایی گیاهان',15,True);
 AddText(P,465,170,850,25,'کشت خاکی  |  هیدروپونیک  |  بسترهای کشت',12,False);

 // Left column: actions lead only to existing, real scientific forms.
 P:=AddPanel(FHomeBody,10,222,239,415,$00F0F9F1);
 P.BevelOuter:=bvLowered;
 AddText(P,12,10,214,43,'دسترسی سریع',13,True,taRightJustify);
 AddButton(P,12,57,215,55,'محاسبه جدید',3);
 AddButton(P,12,124,215,55,'باز کردن فرمول',20);
 AddButton(P,12,191,215,55,'مشاهده نتایج',4);
 AddButton(P,12,258,215,55,'آزمایش کیفیت آب',8);
 AddButton(P,12,325,215,55,'راهنمای برنامه',6);

 // Right column: real application information and real navigation.
 P:=AddPanel(FHomeBody,1099,222,251,415,clWhite);
 P.BevelOuter:=bvLowered;
 AddHero(P,'home-about-photo.jpg',Art);
 Art.SetBounds(6,6,239,85);
 AddText(P,11,94,229,36,'درباره اگرینست',13,True,taRightJustify);
 AddText(P,16,136,218,148,
   'محاسبه محلول غذایی گیاهان'+LineEnding+
   'بانک کود و فرمول‌های تغذیه'+LineEnding+
   'طراحی محلول مادر A/B'+LineEnding+
   'بررسی کیفیت آب',10,False,taRightJustify);
 AddButton(P,16,306,219,44,'راهنمای ۹فصلی',6);
 AddButton(P,16,356,219,44,'وب‌سایت agrinest.ir',15);

 // Every card is a genuine LCL surface, never a baked-on image/button.
 FHomeCards[0]:=AddCard(FHomeBody,261,222,199,199,'آزمایشگاه هوشمند',
   'در دست توسعه','vector-lab.png',0);
 FHomeCards[1]:=AddCard(FHomeBody,470,222,199,199,'محاسبه محلول غذایی',
   'محاسبه‌گر','vector-calculator.png',3);
 FHomeCards[2]:=AddCard(FHomeBody,679,222,199,199,'طراحی محلول A/B',
   'فرم واقعی محاسبه','vector-stock.png',3);
 FHomeCards[3]:=AddCard(FHomeBody,888,222,199,199,'بانک فرمول‌ها',
   'انتخاب فرمول','vector-formula.png',20);
 FHomeCards[4]:=AddCard(FHomeBody,261,432,199,199,'مدیریت اقلیم',
   'VPD؛ به‌زودی','vector-climate.png',0);
 FHomeCards[5]:=AddCard(FHomeBody,470,432,199,199,'مراحل رشد گیاه',
   'در دست توسعه','vector-growth.png',0);
 FHomeCards[6]:=AddCard(FHomeBody,679,432,199,199,'کشت گلخانه‌ای',
   'در دست توسعه','vector-greenhouse.png',0);
 FHomeCards[7]:=AddCard(FHomeBody,888,432,199,199,'خاک و بستر کشت',
   'در دست توسعه','vector-soil.png',0);

 FHomeCardColors[0]:=clWhite;
 FHomeCardColors[1]:=clWhite;
 FHomeCardColors[2]:=clWhite;
 FHomeCardColors[3]:=clWhite;
 FHomeCardColors[4]:=clWhite;
 FHomeCardColors[5]:=clWhite;
 FHomeCardColors[6]:=clWhite;
 FHomeCardColors[7]:=clWhite;
 FHomeCards[0].Color:=FHomeCardColors[0];
 FHomeCards[1].Color:=FHomeCardColors[1];
 FHomeCards[2].Color:=FHomeCardColors[2];
 FHomeCards[3].Color:=FHomeCardColors[3];
 FHomeCards[4].Color:=FHomeCardColors[4];
 FHomeCards[5].Color:=FHomeCardColors[5];
 FHomeCards[6].Color:=FHomeCardColors[6];
 FHomeCards[7].Color:=FHomeCardColors[7];
 P:=AddPanel(FHomeBody,10,647,1340,62,$00F3FAF4);
 AddHero(P,'home-footer.jpg',Art);
 Art.SetBounds(0,0,510,62);
 AddButton(P,530,8,196,47,'درباره برنامه',16);
 AddButton(P,740,8,196,47,'تنظیمات پیشرفته',10);
 AddButton(P,950,8,196,47,'منابع علمی',0);
 AddButton(P,1160,8,165,47,'راهنمای کامل',6);
end;
procedure TVisualShell.BuildLaunch;
var P,Q,Card:TPanel; Art:TImage; B:TButton; I:Integer;
const
 NavFA:array[0..7] of String=('صفحه اصلی','محاسبه محلول','مواد و کودها','آزمایشگاه آب','فرمول‌ها','تنظیمات','راهنما','درباره برنامه');
 NavTag:array[0..7] of Integer=(1,3,7,8,20,10,6,16);
 QuickFA:array[0..4] of String=('محاسبه محلول','مواد و کودها','آزمایشگاه','فرمول‌های آماده','اقلیم و VPD');
 QuickDesc:array[0..4] of String=('تهیه محلول غذایی','مشخصات و خلوص','کیفیت آب','بانک فرمول‌ها','در دست توسعه');
 QuickTag:array[0..4] of Integer=(3,7,8,20,0);
 QuickIcon:array[0..4] of String=('vector-calculator.png','vector-fertilizer.png','vector-lab.png','vector-formula.png','vector-climate.png');
 QuickBG:array[0..4] of TColor=($00D9EFC9,$00E4F3DF,$00E7F0FB,$00F4E9EF,$00F4EBDA);
 Crops:array[0..6] of String=('فلفل','گوجه‌فرنگی','خیار','بادمجان','توت‌فرنگی','کاهو','خربزه');
 Systems:array[0..4] of String=('هیدروپونیک','کشت خاکی','بستر کشت','تغذیه گیاه','کیفیت آب');
 SystemTags:array[0..4] of Integer=(0,0,0,0,8);
  function Section(X,Y,W,H:Integer;const Title:String):TPanel;
  begin
    Result:=AddPanel(FLaunchBody,X,Y,W,H,clWhite);
    AddPanel(Result,3,3,W-6,35,AGRINEST_SOFT_GREEN);
    AddText(Result,12,3,W-24,35,Title,14,True,taRightJustify);
  end;
begin
 FLaunchView:=MakeView(FLaunch,FLaunchBody);
 FLaunchView.AutoScroll:=False;
 FLaunchView.HorzScrollBar.Visible:=False;
 FLaunchView.VertScrollBar.Visible:=False;
 FLaunchBody.SetBounds(0,0,1360,720);
 P:=AddPanel(FLaunchBody,8,4,1344,92,AGRINEST_SOFT_GREEN);
 AddHero(P,'hero-photo.jpg',FHeroLaunch); FHeroLaunch.SetBounds(0,0,350,92);
 AddHero(P,'brand-logo.png',Art); Art.SetBounds(365,8,290,76);
 AddText(P,675,6,650,80,'محاسبه و طراحی محلول غذایی',AGRINEST_UI_TITLE_SIZE,True,taRightJustify);
 // Sidebar uses only the existing UI action dispatcher.
 P:=AddPanel(FLaunchBody,8,104,168,606,$00372D06);
 for I:=0 to 7 do begin
   B:=AddButton(P,9,12+I*61,150,49,NavFA[I],NavTag[I]);
   B.Font.Size:=12;
 end;
 AddText(P,8,519,152,65,'AGRINEST',12,True).Font.Color:=clWhite;

 // Welcome strip; all captions are native controls.
 P:=AddPanel(FLaunchBody,186,104,952,125,AGRINEST_SOFT_GREEN);
 AddHero(P,'about-plant.jpg',Art); Art.SetBounds(6,6,180,113);
 AddText(P,196,13,739,50,'به اگرینست، استودیو تغذیه گیاه خوش آمدید',17,True,taRightJustify);
 AddText(P,196,65,739,48,'محاسبه و طراحی محلول غذایی برای کشت‌های خاکی، هیدروپونیک و بسترها',10,False,taRightJustify);

 P:=Section(186,239,952,198,'دسترسی سریع');
 for I:=0 to 4 do begin
   Card:=AddPanel(P,12+(4-I)*186,44,176,144,QuickBG[I]);
   Card.BevelOuter:=bvRaised; Card.Tag:=QuickTag[I]; Card.Cursor:=crHandPoint;
   Card.OnClick:=@ActionClick;
   AddHero(Card,QuickIcon[I],Art); Art.SetBounds(59,6,58,58);
   Art.Tag:=QuickTag[I]; Art.OnClick:=@ActionClick; Art.Cursor:=crHandPoint;
   B:=AddButton(Card,6,69,164,42,QuickFA[I],QuickTag[I]); B.Font.Size:=12;
   if QuickTag[I]=0 then B.OnClick:=@FutureSelection;
   AddText(Card,5,112,166,25,QuickDesc[I],11,False);
   FLaunchCards[I]:=Card;
 end;

 // Existing formulas can be opened; no fictional activity records.
 P:=Section(186,447,276,263,'آخرین فعالیت‌ها');
 AddText(P,13,50,250,100,'نمایش تاریخچه فعالیت‌ها پس از اتصال ماژول مربوطه',10,False);
 AddButton(P,13,159,250,39,'باز کردن فرمول موجود',20);
 AddButton(P,13,207,250,39,'مشاهده نتایج',4);

 P:=Section(472,447,666,263,'پوشش کشت‌ها');
 for I:=0 to 6 do begin
   AddHero(P,'vector-crop-'+IntToStr(I)+'.png',Art);
   Art.SetBounds(27+(6-I)*93,43,54,48);
   B:=AddButton(P,10+(6-I)*93,94,88,32,Crops[I],0);
   B.Font.Size:=11; B.Hint:='در دست توسعه'; B.OnClick:=@FutureSelection;
 end;
 Q:=AddPanel(P,10,132,646,116,AGRINEST_SOFT_GREEN);
 AddText(Q,8,4,630,28,'سیستم‌های کشت و مدیریت تغذیه',11,True,taRightJustify);
 for I:=0 to 4 do begin
   B:=AddButton(Q,6+(4-I)*128,38,122,64,Systems[I],SystemTags[I]);
   if SystemTags[I]=0 then begin B.Hint:='در دست توسعه'; B.OnClick:=@FutureSelection end;
 end;

 P:=AddPanel(FLaunchBody,1148,104,204,606,clWhite);
 P.BevelOuter:=bvNone;
 AddHero(P,'brand-logo.png',Art); Art.SetBounds(9,10,186,78);
 AddText(P,8,94,188,50,'استودیو تغذیه گیاه',12,True);
 AddText(P,12,157,180,179,'محاسبه محلول غذایی'+LineEnding+
  'بانک کود و فرمول'+LineEnding+'کیفیت آب'+LineEnding+
  'محلول‌های مادر A و B',10,False,taRightJustify);
 AddButton(P,12,342,180,40,'محلول مادر A/B',3);
 AddHero(P,'vector-greenhouse.png',Art); Art.SetBounds(30,396,144,124);
 AddButton(P,12,534,180,40,'درباره نسخه V4.2',16);
end;
procedure TVisualShell.BuildResults;
var P,Q:TPanel; Icon:TImage;
  function Heading(Parent:TWinControl; X,Y,W,H:Integer;const S:String;
    BG,FG:TColor; Size:Integer):TLabel;
  begin
    if BG<>clNone then AddPanel(Parent,X,Y,W,H,BG);
    Result:=AddText(Parent,X+4,Y,W-8,H,S,Size,True);
    Result.Font.Color:=FG;
  end;
begin
 FResultsView:=MakeView(FResults,FResultsBody);
 FResultsView.AutoScroll:=False;
 FResultsView.HorzScrollBar.Visible:=False;
 FResultsView.VertScrollBar.Visible:=False;
 FResultsBody.SetBounds(0,0,1360,720);
 // A slim, native results banner: no crop photograph or baked-in controls.
 P:=AddPanel(FResultsBody,10,8,1340,66,$00372D06);
 Heading(P,65,3,1230,34,'نتایج محاسبه محلول غذایی | AGRINEST',clNone,clWhite,17);
 Icon:=TImage.Create(Self); Icon.Parent:=P; Icon.SetBounds(15,12,42,42);
 Icon.Stretch:=True; Icon.Proportional:=True;
 if FileExists(Asset('home-nav-results.png')) then
   Icon.Picture.LoadFromFile(Asset('home-nav-results.png'));
 FResultsNotice:=AddText(P,65,36,1230,25,
  'برای مشاهده خروجی، محاسبه را اجرا کنید.',10,False,taRightJustify);
 FResultsNotice.Font.Color:=clWhite;
 P:=AddPanel(FResultsBody,10,86,570,560,clWhite);
 P.BevelOuter:=bvLowered;
 Heading(P,2,2,566,34,'غلظت عناصر و خطاها',AGRINEST_SOFT_GREEN,AGRINEST_TEXT,13);
 Q:=AddPanel(FResultsBody,592,86,758,560,clWhite);
 Q.BevelOuter:=bvLowered;
 Heading(Q,2,2,754,34,'فهرست کودها، مقادیر و هزینه',AGRINEST_SOFT_GREEN,AGRINEST_TEXT,13);
 FVisibleElem:=TStringGrid.Create(Self); FVisibleElem.Parent:=P;
 FVisibleElem.SetBounds(7,42,556,510);
 FVisibleElem.Options:=FVisibleElem.Options-[goEditing];
 FVisibleElem.Font.Name:=AGRINEST_UI_FONT_NAME; FVisibleElem.Font.Size:=10;
 FVisibleElem.DefaultRowHeight:=27;
 FVisibleFert:=TStringGrid.Create(Self); FVisibleFert.Parent:=Q;
 FVisibleFert.SetBounds(7,42,744,510);
 FVisibleFert.Options:=FVisibleFert.Options-[goEditing];
 FVisibleFert.Font.Name:=AGRINEST_UI_FONT_NAME; FVisibleFert.Font.Size:=10;
 FVisibleFert.DefaultRowHeight:=27;
 AddButton(FResultsBody,10,660,260,48,'باز کردن نتایج اصلی',5);
 AddButton(FResultsBody,282,660,260,48,'تازه‌سازی نتایج واقعی',17);
 AddButton(FResultsBody,554,660,260,48,'باز کردن محاسبه‌گر',3);
end;
procedure TVisualShell.BuildSettings;
var P:TPanel; Art:TImage;
  procedure PreviewRow(Parent:TPanel;Y:Integer;const FA,EN,Values:String);
  var C:TComboBox; N:Integer; L:TPanel;
  begin
    L:=AddPanel(Parent,180,Y,Parent.Width-192,29,clWhite);
    L.Caption:=FA; L.Font.Name:=AGRINEST_UI_FONT_NAME; L.Font.Size:=10;
    RegisterCaption(L,FA,EN);
    C:=TComboBox.Create(Self); C.Parent:=Parent; C.Style:=csDropDownList;
    C.SetBounds(12,Y,165,29); C.Items.Delimiter:='|'; C.Items.StrictDelimiter:=True;
    C.Items.DelimitedText:=Values; C.ItemIndex:=0; C.Font.Name:=AGRINEST_UI_FONT_NAME;
    C.ShowHint:=True; C.Hint:='نمایشی؛ بدون تغییر محاسبات / Preview only';
    C.OnChange:=@PreviewOnly;
    N:=Length(FPreviewControls); SetLength(FPreviewControls,N+1); FPreviewControls[N]:=C;
  end;
  function CaptionBox(Parent:TWinControl; X,Y,W,AH:Integer;
    const S:String; Size:Integer; Bold:Boolean; BG:TColor):TPanel;
  begin
    Result:=AddPanel(Parent,X,Y,W,AH,BG);
    Result.Caption:=S; Result.Font.Name:=AGRINEST_UI_FONT_NAME;
    Result.Alignment:=taCenter; Result.AutoSize:=False;
    Result.Font.Size:=Size; Result.Font.Color:=AGRINEST_TEXT;
    Result.ParentFont:=False;
    if Bold then Result.Font.Style:=[fsBold];
  end;
  function Section(X,Y,W,AH:Integer;const S:String):TPanel;
  begin
    Result:=AddPanel(FSettingsBody,X,Y,W,AH,clWhite);
    Result.BevelOuter:=bvLowered;
    CaptionBox(Result,2,2,W-4,39,S,13,True,AGRINEST_SOFT_GREEN);
  end;
begin
 FSettingsView:=MakeView(FSettings,FSettingsBody);
 FSettingsBody.SetBounds(0,0,1360,720);
 P:=AddPanel(FSettingsBody,10,8,1340,105,AGRINEST_SOFT_GREEN);
 AddHero(P,'brand-logo.png',FHeroSettings); FHeroSettings.SetBounds(24,12,320,80);
 AddText(P,400,13,900,44,'تنظیمات اگرینست',AGRINEST_UI_TITLE_SIZE,True,taRightJustify);
 AddText(P,400,58,900,34,'زبان، رنگ‌بندی، اندازه قلم و مدیریت داده‌ها',AGRINEST_UI_BODY_SIZE,False,taRightJustify);
 CaptionBox(FSettingsBody,230,119,1110,42,'تنظیمات عمومی اگرینست',20,True,AGRINEST_SURFACE);
 P:=AddPanel(FSettingsBody,10,168,205,532,AGRINEST_SOFT_GREEN);
 CaptionBox(P,8,150,189,44,'AGRINEST',17,True,AGRINEST_SOFT_GREEN);
 AddHero(P,'brand-logo.png',Art);
 Art.SetBounds(8,8,189,135);
 CaptionBox(P,8,199,189,48,'استودیو تغذیه گیاه',12,True,AGRINEST_SOFT_GREEN);
 CaptionBox(P,8,268,189,44,'V4.2',15,True,AGRINEST_SOFT_GREEN);
 CaptionBox(P,8,322,189,52,'HydroBuddy 1.100',11,False,AGRINEST_SOFT_GREEN);
 CaptionBox(P,8,470,189,40,'© 2026 Agrinest',10,False,AGRINEST_SOFT_GREEN);

 P:=Section(230,168,358,264,'واحدها و استانداردها');
 PreviewRow(P,46,'غلظت عناصر','Concentration','mg/L (ppm)|mmol/L|meq/L');
 PreviewRow(P,80,'هدایت الکتریکی','Conductivity','µS/cm|mS/cm|dS/m');
 PreviewRow(P,114,'واحد سطح','Area','ha|m²');
 PreviewRow(P,148,'حجم محلول','Volume','L|m³');
 PreviewRow(P,182,'واحد دما','Temperature','°C|°F');
 AddButton(P,12,220,165,31,'دقت ابزار',18);
 AddButton(P,183,220,163,31,'کیفیت آب',8);

 P:=Section(600,168,358,264,'زبان و رابط کاربری');
 CaptionBox(P,190,52,152,32,'زبان برنامه',12,True,clWhite);
 FLanguageChoice:=TComboBox.Create(Self); FLanguageChoice.Parent:=P;
 FLanguageChoice.Name:='SettingsLanguageChoice';
 FLanguageChoice.SetBounds(16,52,168,32);
 FLanguageChoice.Style:=csDropDownList;
 FLanguageChoice.Font.Name:=AGRINEST_UI_FONT_NAME;
 FLanguageChoice.Items.Add('فارسی'); FLanguageChoice.Items.Add('English');
 FLanguageChoice.OnChange:=@LanguageChanged;
 CaptionBox(P,16,91,326,29,'طرح رنگ',12,True,clWhite);
 FThemeChoice:=TComboBox.Create(Self); FThemeChoice.Parent:=P;
 FThemeChoice.Name:='SettingsThemeChoice';
 FThemeChoice.SetBounds(24,163,310,32); FThemeChoice.Style:=csDropDownList;
 FThemeChoice.Visible:=False;
 FThemeChoice.Font.Name:=AGRINEST_UI_FONT_NAME;
 FThemeChoice.Items.Add('روشن'); FThemeChoice.Items.Add('تیره'); FThemeChoice.Items.Add('سیستمی');
 FThemeChoice.OnChange:=@ThemeChanged;
 FThemeButtons[0]:=AddButton(P,128,127,101,55,'روشن',0);
 FThemeButtons[1]:=AddButton(P,16,127,101,55,'تیره',1);
 FThemeButtons[2]:=AddButton(P,240,127,101,55,'سیستمی',2);
 FThemeButtons[2].OnClick:=@ThemeButtonClick;
 FThemeButtons[0].OnClick:=@ThemeButtonClick;
 FThemeButtons[1].OnClick:=@ThemeButtonClick;
 CaptionBox(P,245,205,100,38,'اندازه قلم',10,False,clWhite);
 FFontChoice:=TTrackBar.Create(Self); FFontChoice.Parent:=P;
 FFontChoice.SetBounds(12,202,226,44); FFontChoice.Min:=85; FFontChoice.Max:=120;
 FFontChoice.Position:=100; FFontChoice.Frequency:=5; FFontChoice.OnChange:=@DisplayChoiceChanged;

 P:=Section(970,168,380,264,'قالب اعداد و نمایش');
 PreviewRow(P,46,'جداکننده اعشار','Decimal separator','.|,');
 PreviewRow(P,80,'جداکننده هزارگان','Thousands separator',',|.|Space');
 PreviewRow(P,114,'تعداد رقم اعشار','Decimal places','2|0|1|3|4|5|6');
 PreviewRow(P,148,'نمایش اعداد','Digit style','فارسی|English');
 AddButton(P,12,190,356,38,'تنظیم دقت ابزار اصلی',18);
 CaptionBox(P,12,231,356,25,'گزینه‌های بالا صرفاً نمایشی هستند',9,False,clWhite);

 P:=Section(230,444,548,171,'مدیریت داده‌ها');
 CaptionBox(P,12,48,524,38,'پشتیبان‌گیری از فایل‌های موجود',11,False,clWhite);
 with AddButton(P,350,97,180,46,'پشتیبان‌گیری',0) do
   OnClick:=@BackupScientificData;
 with AddButton(P,184,97,156,46,'بازیابی داده‌ها',0) do OnClick:=@PreviewOnly;
 with AddButton(P,18,97,156,46,'بازنشانی ظاهر',0) do
   OnClick:=@ResetAppearance;

 P:=Section(790,444,560,171,'گزینه‌های نمایش و عملکرد');
 FHintChoice:=TCheckBox.Create(Self); FHintChoice.Parent:=P;
 FHintChoice.SetBounds(20,42,520,28); FHintChoice.Caption:='نمایش راهنمای کوتاه روی عناصر';
 FHintChoice.Font.Name:=AGRINEST_UI_FONT_NAME; FHintChoice.Font.Size:=11;
 FHintChoice.BiDiMode:=bdRightToLeft; FHintChoice.OnChange:=@DisplayChoiceChanged;
 FAutoSaveChoice:=TCheckBox.Create(Self); FAutoSaveChoice.Parent:=P;
 FAutoSaveChoice.SetBounds(20,72,520,28); FAutoSaveChoice.Caption:='ذخیره خودکار ظاهر';
 FAutoSaveChoice.Font.Name:=AGRINEST_UI_FONT_NAME; FAutoSaveChoice.Font.Size:=11;
 FAutoSaveChoice.BiDiMode:=bdRightToLeft; FAutoSaveChoice.OnChange:=@DisplayChoiceChanged;
 FPreviewUnits:=TCheckBox.Create(Self); FPreviewUnits.Parent:=P;
 FPreviewUnits.SetBounds(20,102,520,28); FPreviewUnits.Caption:='نمایش واحدها کنار اعداد (نمایشی)';
 FPreviewUnits.BiDiMode:=bdRightToLeft; FPreviewUnits.OnChange:=@PreviewOnly;
 FSoundChoice:=TCheckBox.Create(Self); FSoundChoice.Parent:=P;
 FSoundChoice.SetBounds(20,132,520,28); FSoundChoice.Caption:='پخش صدای رابط کاربری';
 FSoundChoice.BiDiMode:=bdRightToLeft; FSoundChoice.OnChange:=@DisplayChoiceChanged;
 CaptionBox(FSettingsBody,230,638,660,52,'تنظیمات علمی و داده‌های اصلی بدون تغییر باقی می‌مانند.',10,False,AGRINEST_SOFT_GREEN);
 FSaveSettings:=AddButton(FSettingsBody,1120,638,230,52,'ذخیره تنظیمات ظاهری',0);
 FSaveSettings.OnClick:=@SaveAppearance;
 with AddButton(FSettingsBody,902,638,206,52,'بازگشت به صفحه اصلی',1) do
   Name:='SettingsBackButton';
 CaptureSettingsColors(FSettingsBody);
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
 for c:=0 to limitC-1 do Target.ColWidths[c]:=Math.Max(45,(Target.ClientWidth-20) div limitC-2);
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
   if Control is TPanel then begin FOriginalLayout[Count].BaseColor:=TPanel(Control).Color; FOriginalLayout[Count].BaseFontColor:=TPanel(Control).Font.Color end;
   if Control is TLabel then FOriginalLayout[Count].BaseFontColor:=TLabel(Control).Font.Color;
   if Control is TCheckBox then FOriginalLayout[Count].BaseFontColor:=TCheckBox(Control).Font.Color;
   if Control is TPanel then FOriginalLayout[Count].BaseFont:=TPanel(Control).Font.Size;
   if Control is TLabel then FOriginalLayout[Count].BaseFont:=TLabel(Control).Font.Size;
   if Control is TButton then FOriginalLayout[Count].BaseFont:=TButton(Control).Font.Size;
   if Control is TCheckBox then FOriginalLayout[Count].BaseFont:=TCheckBox(Control).Font.Size;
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
 if (View.ClientWidth<100) or (View.ClientHeight<100) then Exit;
 if (View=FHomeView) or (View=FSettingsView) or (View=FResultsView) or (View=FLaunchView) then begin
   // Fit both axes uniformly: neither cropped buttons nor vertical scrolling.
   Scale:=Math.Min(1.25,Math.Min(Math.Max(1,View.ClientWidth-12)/1360.0,
                         Math.Max(1,View.ClientHeight-12)/720.0));
   BaseW:=Round(1360*Scale); BaseH:=Round(720*Scale);
   Offset:=Math.Max(0,(View.ClientWidth-BaseW) div 2);
   View.AutoScroll:=False;
   View.VertScrollBar.Visible:=False; View.HorzScrollBar.Visible:=False;
   Body.SetBounds(Offset,4,BaseW,BaseH);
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
     if FFontChoice<>nil then
       F:=Math.Max(AGRINEST_UI_MIN_FONT_SIZE,Round(F*FFontChoice.Position/100));
     if (C is TPanel) and ((Body=FSettingsBody) or (Body=FResultsBody) or (Body=FLaunchBody)) then TPanel(C).Font.Size:=F
     else if C is TLabel then TLabel(C).Font.Size:=F
     else if C is TButton then TButton(C).Font.Size:=F
     else if C is TCheckBox then TCheckBox(C).Font.Size:=F
     else if C is TComboBox then TComboBox(C).Font.Size:=F
     else if C is TStringGrid then begin
       TStringGrid(C).Font.Size:=F;
       if Body=FResultsBody then TStringGrid(C).DefaultRowHeight:=Max(18,Round(27*Scale));
     end;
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
   if FVisibleElem<>nil then RefreshResults;
   ReflowView(FSettingsView,FSettingsBody);
 finally FReflowing:=False end;
end;
procedure TVisualShell.LanguageChanged(Sender:TObject);
begin
 if (FLanguageChoice=nil) or (not Assigned(FAction)) then Exit;
 FLanguageChoice.Tag:=60;
 FAction(FLanguageChoice);
end;
procedure TVisualShell.CaptureSettingsColors(Parent:TWinControl);
var J,N:Integer; C:TControl;
begin
 for J:=0 to Parent.ControlCount-1 do begin
   C:=Parent.Controls[J];
   if C is TPanel then begin
     N:=Length(FSettingsPanels);
     SetLength(FSettingsPanels,N+1);
     FSettingsPanels[N].Widget:=TPanel(C);
     FSettingsPanels[N].LightColor:=TPanel(C).Color;
     CaptureSettingsColors(TPanel(C));
   end;
 end;
end;
procedure TVisualShell.RegisterCaption(C:TControl;const FA,EN:String);
var N:Integer;
begin N:=Length(FPreviewLabels); SetLength(FPreviewLabels,N+1);
 FPreviewLabels[N].Widget:=C; FPreviewLabels[N].FA:=FA; FPreviewLabels[N].EN:=EN; end;
procedure TVisualShell.PreviewOnly(Sender:TObject);
begin
 // Reserved UI event: intentionally no operation until a real action is connected.
end;
procedure TVisualShell.ThemeButtonClick(Sender:TObject);
begin
 if not (Sender is TButton) then Exit;
 FThemeChoice.ItemIndex:=TButton(Sender).Tag;
 ThemeChanged(Sender);
 DisplayChoiceChanged(Sender);
end;
procedure TVisualShell.DisplayChoiceChanged(Sender:TObject);
begin
 if FHintChoice<>nil then Application.ShowHint:=FHintChoice.Checked;
 if FFontChoice<>nil then begin Reflow; ApplyExternalStyle end;
 if (Sender<>nil) and (FAutoSaveChoice<>nil) and FAutoSaveChoice.Checked then SaveAppearance(nil);
end;
procedure TVisualShell.ResetAppearance(Sender:TObject);
begin
 FThemeChoice.ItemIndex:=0;
 FHintChoice.Checked:=True;
 FAutoSaveChoice.Checked:=False;
 FFontChoice.Position:=100; FSoundChoice.Checked:=True;
 ThemeChanged(nil);
 DisplayChoiceChanged(nil);
end;
procedure TVisualShell.ThemeChanged(Sender:TObject);
var J:Integer; P:TPanel; C:TControl; Dark:Boolean;
 {$IFDEF WINDOWS} R:TRegistry; {$ENDIF}
begin
 case FThemeChoice.ItemIndex of 1:FTheme:='dark'; 2:FTheme:='system'; else FTheme:='light'; end;
 Dark:=FTheme='dark';
 {$IFDEF WINDOWS}
 if FTheme='system' then begin
   R:=TRegistry.Create(KEY_READ);
   try
     R.RootKey:=HKEY_CURRENT_USER;
     if R.OpenKeyReadOnly('Software\Microsoft\Windows\CurrentVersion\Themes\Personalize') then
       if R.ValueExists('AppsUseLightTheme') then Dark:=R.ReadInteger('AppsUseLightTheme')=0;
   finally R.Free end;
 end;
 {$ENDIF}
 if FThemeButtons[0]<>nil then begin
   for J:=0 to High(FThemeButtons) do FThemeButtons[J].Font.Style:=[];
   if FThemeChoice.ItemIndex>=0 then FThemeButtons[FThemeChoice.ItemIndex].Font.Style:=[fsBold];
 end;
 if Dark then begin
   FHomeView.Color:=AGRINEST_DARK_BG; FLaunchView.Color:=AGRINEST_DARK_BG;
   FResultsView.Color:=AGRINEST_DARK_BG; FSettingsView.Color:=AGRINEST_DARK_BG;
   FSettingsBody.Color:=AGRINEST_DARK_BG;
 end else begin
   FHomeView.Color:=AGRINEST_SURFACE; FLaunchView.Color:=AGRINEST_SURFACE;
   FResultsView.Color:=AGRINEST_SURFACE; FSettingsView.Color:=AGRINEST_SURFACE;
   FSettingsBody.Color:=AGRINEST_SURFACE;
 end;
 for J:=0 to High(FSettingsPanels) do begin
   P:=FSettingsPanels[J].Widget;
   if Dark then begin
     if P.BevelOuter=bvLowered then P.Color:=AGRINEST_DARK_CARD
     else P.Color:=$00463D34;
     P.Font.Color:=$00F4F4F4;
   end else begin
     P.Color:=FSettingsPanels[J].LightColor;
     P.Font.Color:=AGRINEST_TEXT;
   end;
 end;
 for J:=0 to High(FOriginalLayout) do begin
   C:=FOriginalLayout[J].Widget;
   if C is TPanel then begin
     if Dark then begin TPanel(C).Color:=AGRINEST_DARK_CARD; TPanel(C).Font.Color:=clWhite end
     else begin TPanel(C).Color:=FOriginalLayout[J].BaseColor; TPanel(C).Font.Color:=FOriginalLayout[J].BaseFontColor end;
   end else if C is TLabel then begin
     if Dark then TLabel(C).Font.Color:=clWhite else TLabel(C).Font.Color:=FOriginalLayout[J].BaseFontColor;
   end else if C is TCheckBox then begin
     if Dark then TCheckBox(C).Font.Color:=clWhite else TCheckBox(C).Font.Color:=FOriginalLayout[J].BaseFontColor;
   end;
 end;
 FHomeBody.Color:=FHomeView.Color; FLaunchBody.Color:=FLaunchView.Color; FResultsBody.Color:=FResultsView.Color;
 ApplyExternalStyle;
end;
procedure TVisualShell.LoadAppearance;
var I:TIniFile; FileName:String;
begin
 FileName:=GetAppConfigDir(False)+'agrinest-ui-display.ini';
 I:=TIniFile.Create(FileName);
 try
   FTheme:=I.ReadString('Appearance','Theme','light');
   FHintChoice.OnChange:=nil; FAutoSaveChoice.OnChange:=nil;
   FFontChoice.OnChange:=nil; FSoundChoice.OnChange:=nil;
   FFontChoice.Position:=EnsureRange(I.ReadInteger('Appearance','FontPercent',100),85,120);
   FSoundChoice.Checked:=I.ReadBool('Appearance','UISound',True);
   FFontChoice.OnChange:=@DisplayChoiceChanged; FSoundChoice.OnChange:=@DisplayChoiceChanged;
   FHintChoice.Checked:=I.ReadBool('Appearance','ShowHints',True);
   FAutoSaveChoice.Checked:=I.ReadBool('Appearance','AutoSave',False);
   FHintChoice.OnChange:=@DisplayChoiceChanged; FAutoSaveChoice.OnChange:=@DisplayChoiceChanged;
 finally I.Free end;
 DisplayChoiceChanged(nil);
 if FLanguageChoice<>nil then begin
   if IsPersianUI then FLanguageChoice.ItemIndex:=0 else FLanguageChoice.ItemIndex:=1;
 end;
 if FThemeChoice<>nil then begin
   if FTheme='dark' then FThemeChoice.ItemIndex:=1 else if FTheme='system' then FThemeChoice.ItemIndex:=2 else FThemeChoice.ItemIndex:=0;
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
 Dir:=GetAppConfigDir(False);
 if not DirectoryExists(Dir) then ForceDirectories(Dir);
 Ini:=TIniFile.Create(Dir+'agrinest-ui-display.ini');
 try
   Ini.WriteString('Appearance','Theme',FTheme);
   Ini.WriteBool('Appearance','ShowHints',FHintChoice.Checked);
   Ini.WriteBool('Appearance','AutoSave',FAutoSaveChoice.Checked);
   Ini.WriteInteger('Appearance','FontPercent',FFontChoice.Position);
   Ini.WriteBool('Appearance','UISound',FSoundChoice.Checked);
 finally Ini.Free end;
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
var J:Integer;
begin
 for J:=0 to High(FPreviewLabels) do
   if FPreviewLabels[J].Widget is TPanel then
     if IsPersianUI then TPanel(FPreviewLabels[J].Widget).Caption:=FPreviewLabels[J].FA
     else TPanel(FPreviewLabels[J].Widget).Caption:=FPreviewLabels[J].EN;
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
 LoadAppearance;
 ThemeChanged(nil);
 Pages.ActivePage:=FHome;
 Reflow;
end;
end.
