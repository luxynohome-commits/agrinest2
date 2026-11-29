unit HB_Main;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, FileUtil, LResources, Forms, Controls, Graphics, Dialogs,
  ComCtrls, StdCtrls, Menus, ExtCtrls, Buttons, Grids, TAGraph, TASeries,
  hb_load_salts, Dbf, DB, Math, densesolver, hb_commercialnutrient, hb_comparison,
  hb_waterquality, hb_addweight, hb_insprecision, hb_stockanalysis,
  hb_persubstance, hb_datasetname, hb_analysis, hb_tissue_analysis,
  hb_freedom, dbf_fields, hb_ratios,LCLIntf, Types,IniFiles, agriness_i18n, Agrinest_Visual_Shell;

const
  IniFile = 'settings.ini';

type

  { TForm1 }

  TForm1 = class(TForm)
    View1, View2, View3: TScrollBox;
    Surface1, Surface2, Surface3, BrandBar: TPanel;
    ProductName, ProductArea: TLabel;
    Button1:    TButton;
    Button10:   TButton;
    Button11:   TButton;
    Button12: TBitBtn;
    Button13: TBitBtn;
    Button14: TBitBtn;
    Button15: TButton;
    Button16: TButton;
    Button17: TButton;
    Button18: TButton;
    Button19: TBitBtn;
    Button2: TBitBtn;
    Button20: TButton;
    Button21: TButton;
    Button22: TButton;
    Button23: TButton;
    Button24: TButton;
    Button25: TButton;
    Button3:    TButton;
    Button4:    TButton;
    Button5:    TButton;
    Button6:    TButton;
    Button7:    TButton;
    Button8:    TButton;
    Button9:    TButton;
    CheckBox1:  TCheckBox;
    CheckBox3: TCheckBox;
    CheckBox5: TCheckBox;
    ComboBox1:  TComboBox;
    ComboBox3: TComboBox;
    Edit1:      TEdit;
    Edit12:     TEdit;
    Edit13:     TEdit;
    Edit14:     TEdit;
    Edit15:     TEdit;
    Edit16:     TEdit;
    Edit2:     TEdit;
    Edit19:     TEdit;
    Edit18:     TEdit;
    Edit11:     TEdit;
    Edit17:     TEdit;
    Edit4:      TEdit;
    Edit3:      TEdit;
    Edit5:      TEdit;
    Edit6:      TEdit;
    Edit7:      TEdit;
    Edit8:      TEdit;
    Edit9:      TEdit;
    Edit10:      TEdit;
    Label1:     TLabel;
    Label4:     TLabel;
    Label3:     TLabel;
    Label5:     TLabel;
    Label6:     TLabel;
    Label7:     TLabel;
    Label8:     TLabel;
    Label10:     TLabel;
    Label11:     TLabel;
    Label12:    TLabel;
    Label14:    TLabel;
    Label15:    TLabel;
    Label13:    TLabel;
    Label16:    TLabel;
    Label9:    TLabel;
    Label2:    TLabel;
    Label17:    TLabel;
    Label18:    TLabel;
    Label19:    TLabel;
    Label20:    TLabel;
    Label21:    TLabel;
    Label22:    TLabel;
    Label23:    TLabel;
    Label24:    TLabel;
    Label25:    TLabel;
    Label27:    TLabel;
    Label28:    TLabel;
    Label29:    TLabel;
    Label30:    TLabel;
    Label31:    TLabel;
    Label32:    TLabel;
    Label33:    TLabel;
    Label34:    TLabel;
    Label26:    TLabel;
    LabelVersion: TLabel;
    MenuItem2: TMenuItem;
    Panel4:     TPanel;
    Panel5:     TPanel;
    Panel6:     TPanel;
    Panel8: TPanel;
    Panel9: TPanel;
    PopupMenu1: TPopupMenu;
    RadioButton10: TRadioButton;
    RadioButton11: TRadioButton;
    RadioButton12: TRadioButton;
    RadioButton13: TRadioButton;
    RadioButton14: TRadioButton;
    RadioButton15: TRadioButton;
    RadioButton8: TRadioButton;
    RadioButton9: TRadioButton;
    RLabel1:    TLabel;
    RLabel2:   TLabel;
    RLabel3:    TLabel;
    RLabel4:    TLabel;
    RLabel5:    TLabel;
    RLabel6:    TLabel;
    RLabel7:    TLabel;
    RLabel8:    TLabel;
    RLabel9:    TLabel;
    RLabel10:    TLabel;
    RLabel12:   TLabel;
    RLabel13:   TLabel;
    RLabel14:   TLabel;
    RLabel15:   TLabel;
    RLabel16:   TLabel;
    RLabel11:   TLabel;
    PageControl1: TPageControl;
    Panel1:     TPanel;
    Panel2:     TPanel;
    Panel3:     TPanel;
    RadioButton1: TRadioButton;
    RadioButton2: TRadioButton;
    RadioButton3: TRadioButton;
    RadioButton4: TRadioButton;
    RadioButton5: TRadioButton;
    RadioButton6: TRadioButton;
    RadioButton7: TRadioButton;
    SaveDialog1: TSaveDialog;
    SelectDirectoryDialog1: TSelectDirectoryDialog;
    StringGrid1: TStringGrid;
    StringGrid2: TStringGrid;
    TabSheet1:  TTabSheet;
    TabSheet10: TTabSheet;
    TabSheet11: TTabSheet;
    TabSheet12: TTabSheet;
    TabSheet13: TTabSheet;
    TabSheet2:  TTabSheet;
    TabSheet3:  TTabSheet;
    TabSheet4:  TTabSheet;
    TabSheet5:  TTabSheet;
    TabSheet6:  TTabSheet;
    TabSheet7:  TTabSheet;
    TabSheet8:  TTabSheet;
    TabSheet9:  TTabSheet;
    AboutLogo, GuideLogo, CalculatorLogo, ResultsLogo: TImage;
    GuideNavigation: TListBox;
    GuideHeader: TPanel;
    GuideHeading: TLabel;
    GuideMemo: TMemo;
    // UI-only illustrations; never used in nutrient calculations.
    GuideVisualScroll: TScrollBox;
    GuideViewButton: TButton;

    GuideVisualImage: TImage;
    WebsiteButton: TButton;
    procedure GuideViewClick(Sender: TObject);
    procedure GuideVisualResize(Sender: TObject);
    procedure UpdateGuideVisual(const PageIndex: Integer);
    procedure Button10Click(Sender: TObject);
    procedure Button11Click(Sender: TObject);
    procedure Button12Click(Sender: TObject);
    procedure Button13Click(Sender: TObject);
    procedure Button14Click(Sender: TObject);
    procedure Button15Click(Sender: TObject);
    procedure Button16Click(Sender: TObject);
    procedure Button17Click(Sender: TObject);
    procedure Button18Click(Sender: TObject);
    procedure Button19Click(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure Button20Click(Sender: TObject);
    procedure Button22Click(Sender: TObject);
    procedure Button23Click(Sender: TObject);
    procedure Button24Click(Sender: TObject);
    procedure Button25Click(Sender: TObject);

    procedure Button2Click(Sender: TObject);
    procedure Button3Click(Sender: TObject);
    procedure Button4Click(Sender: TObject);
    procedure Button4Resize(Sender: TObject);
    procedure Button5Click(Sender: TObject);
    procedure Button6Click(Sender: TObject);
    procedure Button7Click(Sender: TObject);
    procedure Button8Click(Sender: TObject);
    procedure Button9Click(Sender: TObject);
    procedure Button21Click(Sender: TObject);
    procedure CheckBox1Change(Sender: TObject);
    procedure CheckBox3Change(Sender: TObject);
    procedure CheckBox4Change(Sender: TObject);
    procedure CheckBox5Change(Sender: TObject);
    procedure ComboBox1Change(Sender: TObject);
    procedure ComboBox1Select(Sender: TObject);
    procedure ComboBox3Change(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure GuideSelectionChange(Sender: TObject; User: Boolean);
    procedure WebsiteButtonClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure PageViewportResize(Sender: TObject);
    procedure MenuItem2Click(Sender: TObject);
    procedure PageControl1Exit(Sender: TObject);
    procedure Panel6Click(Sender: TObject);
    procedure RadioButton10Change(Sender: TObject);
    procedure RadioButton11Change(Sender: TObject);
    procedure RadioButton12Change(Sender: TObject);
    procedure RadioButton13Change(Sender: TObject);
    procedure RadioButton1Change(Sender: TObject);
    procedure RadioButton2Change(Sender: TObject);
    procedure RadioButton3Change(Sender: TObject);
    procedure RadioButton4Change(Sender: TObject);
    procedure RadioButton5Change(Sender: TObject);
    procedure RadioButton6Change(Sender: TObject);
    procedure RadioButton7Change(Sender: TObject);
    procedure RadioButton8Change(Sender: TObject);
    procedure RadioButton9Change(Sender: TObject);
    procedure StringGrid2DrawCell(Sender: TObject; aCol, aRow: Integer;
      aRect: TRect; aState: TGridDrawState);
    procedure StringGrid2EditButtonClick(Sender: TObject);
    procedure StringGrid2EditingDone(Sender: TObject);
    procedure TabSheet1ContextPopup(Sender: TObject; MousePos: TPoint;
      var Handled: Boolean);
    procedure ToggleBox1Change(Sender: TObject);
  private
    LanguageChoice: TComboBox;
    DashboardTab: TTabSheet;
    DashboardBackground, DashboardLogo: TImage;
    DashboardCard: TPanel;
    DashboardTitle, DashboardSubTitle: TLabel;
    DashboardStart, DashboardGuide: TButton;
    VisualShell: TVisualShell;
    VisualNavBar: TPanel;
    VisualNavButtons: array[0..6] of TPanel;
    VisualNavIcons: array[0..6] of TImage;
    VisualNavCaptions: array[0..6] of TPanel;
    VisualNavTitle: TLabel;
    VisualNavLogo: TImage;
    GuidePrevButton, GuideNextButton: TButton;
    GuideDashboard, GuideIntroPanel, GuideQuickPanel:TPanel;
    GuideIntroText:TMemo;
    GuideQuickTitle, GuideTip, GuidePageCounter:TPanel;
    GuideChapterIcons:array[0..8] of TImage;
    GuideQuickIcons:array[0..5] of TImage;
    GuideBanner:TImage;
    GuideBannerTitle,GuideBannerSub:TLabel;
    GuideChapterButtons:array[0..8] of TButton;
    GuideQuickButtons:array[0..5] of TButton;
    GuideChapterPanel:TPanel;
    GuidePageButton, GuideHomeButton:TButton;
    GuideDashboardMode, GuideShowText:Boolean;
    AboutRoot, AboutContent, AboutIntro, AboutSoftware, AboutTitleBand:TPanel;
    AboutTitle, AboutSubtitle, AboutFooter, AboutCopy, AboutSoftwareCopy:TLabel;
    AboutPlant:TImage;
    AboutFeatureCards:array[0..3] of TPanel;
    AboutFeatureIcons:array[0..3] of TImage;
    AboutFeatureText:array[0..3] of TLabel;
    AboutBackdrop:TImage;
    procedure BuildAboutDashboard;
    procedure LayoutAboutDashboard(Sender:TObject);
    procedure ApplyAboutLanguage;
    procedure PaintAboutBackdrop;
    procedure GuideChapterClick(Sender:TObject);
    procedure GuideIconClick(Sender:TObject);
    procedure GuideOverviewClick(Sender:TObject);
    procedure GuideHomeClick(Sender:TObject);
    procedure LayoutGuideDashboard(Sender:TObject);
    procedure BuildGuideDashboard;
    procedure CreateVisualNavigation;
    procedure LayoutVisualNavigation(Sender: TObject);
    procedure ApplyVisualNavigationLanguage;
    procedure VisualNavClick(Sender: TObject);
    procedure GuidePrevClick(Sender: TObject);
    procedure GuideNextClick(Sender: TObject);
    procedure VisualTabChanged(Sender: TObject);
    procedure CreateDashboard;
    procedure ApplyDashboardLanguage;
    procedure DashboardResize(Sender: TObject);
    procedure DashboardStartClick(Sender: TObject);
    procedure DashboardGuideClick(Sender: TObject);
    procedure LanguageChoiceChanged(Sender: TObject);
    { private declarations }
    procedure GridShowHint(Sender: TObject; HintInfo: PHintInfo);
  public
    { public declarations }
    const
    NAME_IDX     : integer = 0;
    FORMULA_IDX  : integer = 1;
    AMOUNT_IDX   : integer = 2;
    UNIT_IDX     : integer = 3;
    COST_IDX     : integer = 4;
    SOURCE_IDX   : integer = 5;

    VERSION      : string = '1.97';


    zi : array[0..15] of double =
    (
      1,
      1,
      1,
      1,
      2,
      2,
      2,
      2,
      2,
      2,
      1,
      2,
      2,
      2,
      1,
      1) ;
    var
        water_quality_db,formulations_db,substances_db,substances_used_db,tissue_analysis_db: string;
        IsLiquid: array of array of double ;
        procedure weightFineTunning;
        procedure UpdateList;
        procedure UpdateComboBox;
        procedure setinivalues ;
        procedure cleanresults;
        function getratio(first: string; second: string; third: string; items: integer): string ;
        procedure getmolarmasses(var molar_mass: array of double) ;
        procedure getequivalents(var equivalents: array of integer);
        procedure replaceNullWithZeroes();
        procedure LoadValues();
        function round2(const Number: extended; const Places: longint): extended;
  end;

var
  Form1: TForm1;
  datasetname : String ;
  prev_conc :string ;
  selected_cell: string ;

implementation

procedure ShowMessage(const Msg: String);
begin
  if GetEnvironmentVariable('AGRINESRO_NATIVE_JOB') = '1' then
    WriteLn('HB_NOTICE ', StringReplace(Msg, LineEnding, ' ', [rfReplaceAll]))
  else Dialogs.ShowMessage(Msg);
end;

{ TForm1 }

procedure TForm1.replaceNullWithZeroes();
var
  j: integer;
begin
    for j := 1 to 16 do
    begin
        if (FindComponent('Edit' + IntToStr(j)) as TEdit).Text = '' then (FindComponent('Edit' + IntToStr(j)) as TEdit).Text := '0';
    end;
end;

procedure TForm1.UpdateComboBox;
var
  MyDbf: TDbf;
begin

  HB_Main.Form1.ComboBox1.Items.Clear;

  MyDbf := TDbf.Create(nil);
  MyDbf.FilePathFull := '';
  MyDbf.TableName := formulations_db ;
  MyDbf.Open;
  MyDbf.Active := True;

  MyDbf.First;                  // moves to the first data

  while not MyDbf.EOF do
  begin
    HB_Main.Form1.ComboBox1.Items.Add(MyDbf.FieldByName('Name').AsString);
    MyDbf.Next;                                     // use .next here NOT .findnext!
  end;

  MyDbf.Close;

  MyDbf.Free;

end;

function TForm1.round2(const Number: extended; const Places: longint): extended;
var
  t: extended;
begin
  t      := power(10, places);
  round2 := round(Number * t) / t;
end;

procedure TForm1.UpdateList;
var
  MyDbf: TDbf;
  i:     integer;
  j:     integer;
begin

  Form2.ListBox1.Items.Clear;
  Form2.ListBox2.Items.Clear;

  MyDbf := TDbf.Create(nil);
  MyDbf.FilePathFull := '';
  MyDbf.TableName := substances_db;
  MyDbf.Open;
  MyDbf.Active := True;

  MyDbf.First;                  // moves to the first data

  while not MyDbf.EOF do
  begin
    hb_load_salts.Form2.ListBox1.Items.Add(MyDbf.FieldByName('Name').AsString);
    MyDbf.Next;                                     // use .next here NOT .findnext!
  end;

  MyDbf.Close;

  MyDbf := TDbf.Create(nil);
  MyDbf.FilePathFull := '';
  MyDbf.TableName := substances_used_db;
  MyDbf.Open;
  MyDbf.Active := True;

  MyDbf.First;                  // moves to the first data

  while not MyDbf.EOF do
  begin
    hb_load_salts.Form2.ListBox2.Items.Add(MyDbf.FieldByName('Name').AsString);
    MyDbf.Next;                                     // use .next here NOT .findnext!
  end;

  MyDbf.Close;

  MyDbf.Free;

  for i := 0 to Form2.ListBox2.Items.Count - 1 do

  begin

    j := 0;

    while j <= Form2.ListBox1.Items.Count - 1 do

    begin

      if (Form2.ListBox1.Items[j] = Form2.ListBox2.Items[i]) then

      begin
        Form2.ListBox1.Items.Delete(j);
        j := j + 1;
      end;

      j := j + 1;

    end;

  end;


  // sort listboxes
  hb_load_salts.Form2.ListBox2.Sorted := true ;
  hb_load_salts.Form2.ListBox1.Sorted := true ;

end;

procedure TForm1.Button1Click(Sender: TObject);
begin

  UpdateList;

  Form2.Visible := True;
end;

procedure TForm1.Button20Click(Sender: TObject);
var
  i: integer;
begin
    for i := 1 to 16 do (FindComponent('Edit' + IntToStr(i)) as TEdit).Text := StringGrid1.cells[1,i];
end;

procedure TForm1.Button22Click(Sender: TObject);
begin
  hb_freedom.Form12.Visible := true ;;
end;

procedure TForm1.Button23Click(Sender: TObject);
var
  MyDbf: TDbf;
  FieldDefs: TDbfFieldDefs;
begin
{
MyDbf := TDbf.Create(nil);
  MyDbf.FilePathFull := '';
  MyDbf.TableName := 'substances_used.dbf';
  MyDbf.Open;
  FieldDefs := TDbfFieldDefs.Create(nil);
  FieldDefs.Assign(MyDbf.DbfFieldDefs);
  MyDbf.Close;
  FieldDefs.Add('Density', ftFloat, 0, False);
  FieldDefs.Add('IsLiquid',ftInteger, 0, False);
  MyDbf.RestructureTable(FieldDefs, True);
  MyDbf.Free;
  FieldDefs.Free;
  }

  {
  MyDbf := TDbf.Create(nil);
  MyDbf.FilePathFull := '';
  MyDbf.TableName := 'formulations.dbf';
  MyDbf.Open;
  FieldDefs := TDbfFieldDefs.Create(nil);
  FieldDefs.Assign(MyDbf.DbfFieldDefs);
  MyDbf.Close;
  FieldDefs.Add('Units', ftString, 80, False);
  MyDbf.RestructureTable(FieldDefs, True);
  MyDbf.Free;
  FieldDefs.Free;
  }

  MyDbf := TDbf.Create(nil);
  MyDbf.FilePathFull := '';
  MyDbf.TableName := water_quality_db;
  MyDbf.Open;
  FieldDefs := TDbfFieldDefs.Create(nil);
  FieldDefs.Assign(MyDbf.DbfFieldDefs);
  MyDbf.Close;
  FieldDefs.Add('pH', ftFloat, 0, False);
  FieldDefs.Add('GH', ftFloat, 0, False);
  FieldDefs.Add('KH', ftFloat, 0, False);
  MyDbf.RestructureTable(FieldDefs, True);
  MyDbf.Free;
  FieldDefs.Free;


end;

procedure TForm1.Button24Click(Sender: TObject);
var
  MyDbf: TDbf;
  FieldDefs: TDbfFieldDefs;
begin


  MyDbf := TDbf.Create(nil);
  MyDbf.FilePathFull := '';
  MyDbf.TableName := substances_db;
  MyDbf.Open;
  FieldDefs := TDbfFieldDefs.Create(nil);
  FieldDefs.Assign(MyDbf.DbfFieldDefs);
  MyDbf.Close;

  ShowMessage(InttoStr(FieldDefs.Count) + ' '+ MyDbf.TableName) ;

  FieldDefs.Free ;
  MyDbf.Free ;

  MyDbf := TDbf.Create(nil);
  MyDbf.FilePathFull := '';
  MyDbf.TableName := substances_used_db;
  MyDbf.Open;
  FieldDefs := TDbfFieldDefs.Create(nil);
  FieldDefs.Assign(MyDbf.DbfFieldDefs);
  MyDbf.Close;

  ShowMessage(InttoStr(FieldDefs.Count) + ' '+ MyDbf.TableName) ;

  FieldDefs.Free ;
  MyDbf.Free ;

  MyDbf := TDbf.Create(nil);
  MyDbf.FilePathFull := '';
  MyDbf.TableName := formulations_db;
  MyDbf.Open;
  FieldDefs := TDbfFieldDefs.Create(nil);
  FieldDefs.Assign(MyDbf.DbfFieldDefs);
  MyDbf.Close;

  ShowMessage(InttoStr(FieldDefs.Count) + ' '+ MyDbf.TableName) ;

  FieldDefs.Free ;
  MyDbf.Free ;

  MyDbf := TDbf.Create(nil);
  MyDbf.FilePathFull := '';
  MyDbf.TableName := water_quality_db;
  MyDbf.Open;
  FieldDefs := TDbfFieldDefs.Create(nil);
  FieldDefs.Assign(MyDbf.DbfFieldDefs);
  MyDbf.Close;

  ShowMessage(InttoStr(FieldDefs.Count) + ' '+ MyDbf.TableName) ;

  FieldDefs.Free ;
  MyDbf.Free ;

  {

MyDbf := TDbf.Create(nil) ;
MyDbf.FilePathFull := '';
MyDbf.TableName := 'substances.dbf';
MyDbf.Open             ;
MyDbf.Active := true ;

while not MyDbf.EOF do
    begin

        MyDbf.Edit;

        MyDbf.FieldByName('Density').AsFloat := 0 ;

        MyDbf.Post ;

        MyDbf.next;                                   // use .next here NOT .findnext!
    end;


MyDbf.Close ;

MyDbf.Free ;

}

end;

procedure TForm1.Button25Click(Sender: TObject);
begin
  hb_ratios.Form14.Visible := true ;
end;


function MaterialPriceMassFactor(IsLiquidFlag, Density: Double; const MaterialName: String): Double;
begin
  Result := 1.0; // Solver amount is grams for solids, milliliters for liquids.
  if IsLiquidFlag <> 0 then begin
    if (Density <= 0) or Math.IsNan(Density) or Math.IsInfinite(Density) then
      raise Exception.Create(UIText('چگالی معتبر g/mL برای کود مایع لازم است: ', 'Valid liquid fertilizer density in g/mL required: ') + MaterialName);
    Result := Density; // mL * g/mL = grams, and the price input is per kg.
  end;
end;

function DisplayedPriceMassFactor(IsLiquidFlag, Density, WeightFactor: Double;
  const MaterialName: String): Double;
begin
  if IsLiquidFlag <> 0 then
    Result := MaterialPriceMassFactor(IsLiquidFlag, Density, MaterialName)
  else
    Result := 1.0 / WeightFactor; // Solid display may be in ounces.
end;

function ValidStockFactor(const Value: string): Boolean;
var Factor: Double;
begin
  Result := TryStrToFloat(Trim(Value), Factor);
  if Result then Result := (Factor > 0) and not Math.IsInfinite(Factor) and not Math.IsNan(Factor);
  if not Result then ShowMessage(UIText('ضریب تغلیظ باید عددی مثبت و متناهی باشد.', 'The concentration factor must be positive and finite.'));
end;

procedure TForm1.weightFineTunning;
var
  MyDbf:  TDbf;
  i:      integer;
  j:      integer;
  varcount: integer;
  Volume: double;
  array_size: integer;
  answer: integer;
  arraysize: integer;
  nameSubstance: string;
  weight : double;
  report: DenseSolverLSReport;
  solutions: array of double;
  varnames: array of string;
  temp:   array of string;
  temp2:  array of double;
  vartargetvalue: array of double;
  degree_of_freedom: string;
  Result: array of double;
  test:   double;
  grossError: array[0..15] of double;
  instrumentalError: array[0..15] of double;
  elementInSolutionA: array[0..15] of double;
  elementInSolutionB: array[0..15] of double;
  volumeunit: string;
  waterquality: array of double;
  instrumental_error: array of double;
  all_element_contributions : array of array of double ;
  all_element_names : array of string;
  all_element_targets : array of double ;
  preloaded_weight: array of double ;
  upper:  double;
  lower:  double;
  weight_error: double;
  volume_error: double;
  weight_factor: double;
  ec_contribution: array of double;
  molar_mass: array[0..15] of double ;
  cost:   array of double;
  conc_factor: array of double ;
  equivalents: array[0..15] of integer ;
  predicted_ec: double;
  nameToCompare: string;
  ionic_strength : double;
  all_solids: boolean;
  mixContribution: array[0..15] of double;
  totalWeight: double;
begin
  if RadioButton6.Checked then
    if not ValidStockFactor(Edit17.Text) then Exit;
  replaceNullWithZeroes;

   // clear listbox to get rid of old solutions

  hb_ratios.Form14.StringGrid1.Clean;
  hb_ratios.Form14.StringGrid1.RowCount := 1 ;
  hb_persubstance.Form9.StringGrid1.Clean;
  hb_persubstance.Form9.StringGrid1.RowCount := 1 ;
  hb_stockanalysis.Form8.StringGrid1.Clean ;

  //initializing variables for mix label calculation
  all_solids := True;
  totalWeight := 0;

  // EC parameters

  SetLength(ec_contribution, 16);

  if RadioButton15.Checked = True then
  begin
    ec_contribution[0]  := 0.403791;
    ec_contribution[1] := -0.308967;
    ec_contribution[2]  := 0.142525;
    ec_contribution[3]  := -0.110791;
    ec_contribution[4]  := -0.358782;
    ec_contribution[5]  := -0.283549;
    ec_contribution[6]  := 0.276118;
    ec_contribution[7]  := 0;
    ec_contribution[8]  := 0;
    ec_contribution[9]  := 0;
    ec_contribution[10]  := 0;
    ec_contribution[11] := 0;
    ec_contribution[12] := 0;
    ec_contribution[13] := 0;
    ec_contribution[14] := 0;
    ec_contribution[15] := 0;

  end;

  if RadioButton14.Checked = True then
  begin
    ec_contribution[0]  := 71.46 ;
    ec_contribution[1] := 73.5;
    ec_contribution[2]  := 57 ;
    ec_contribution[3]  := 73 ;
    ec_contribution[4]  := 106 ;
    ec_contribution[5]  := 119 ;
    ec_contribution[6]  := 160 ;
    ec_contribution[7]  := 108.0;
    ec_contribution[8]  := 0;
    ec_contribution[9]  := 0;
    ec_contribution[10]  := 0;
    ec_contribution[11] := 0;
    ec_contribution[12] := 0; // at the pH used in hydroponics, silicon does not conduct
    ec_contribution[13] := 76.35 ;
    ec_contribution[14] := 50.01 ;
    ec_contribution[15] := 0;
  end;
  // define water quality parameters

  SetLength(waterquality, 16);

  waterquality[0]  := StrtoFloat(hb_waterquality.Form6.Edit1.Text);
  waterquality[1]  := StrtoFloat(hb_waterquality.Form6.Edit2.Text);
  waterquality[2]  := StrtoFloat(hb_waterquality.Form6.Edit3.Text);
  waterquality[3]  := StrtoFloat(hb_waterquality.Form6.Edit4.Text);
  waterquality[4]  := StrtoFloat(hb_waterquality.Form6.Edit5.Text);
  waterquality[5]  := StrtoFloat(hb_waterquality.Form6.Edit6.Text);
  waterquality[6]  := StrtoFloat(hb_waterquality.Form6.Edit7.Text);
  waterquality[7]  := StrtoFloat(hb_waterquality.Form6.Edit8.Text);
  waterquality[8]  := StrtoFloat(hb_waterquality.Form6.Edit9.Text);
  waterquality[9]  := StrtoFloat(hb_waterquality.Form6.Edit10.Text);
  waterquality[10] := StrtoFloat(hb_waterquality.Form6.Edit11.Text);
  waterquality[11] := StrtoFloat(hb_waterquality.Form6.Edit12.Text);
  waterquality[12] := StrtoFloat(hb_waterquality.Form6.Edit13.Text);
  waterquality[13] := StrtoFloat(hb_waterquality.Form6.Edit14.Text);
  waterquality[14] := StrtoFloat(hb_waterquality.Form6.Edit15.Text);
  waterquality[15] := StrtoFloat(hb_waterquality.Form6.Edit16.Text);

  // disable input mix analysis button, we will enable it later if all substances are solids
  Button19.Enabled := False ;

  // set instrument precision values

  volume_error := StrtoFloat(hb_insprecision.Form7.Edit1.Text) * 0.001;

  weight_error := StrtoFloat(hb_insprecision.Form7.Edit2.Text);

  // set weight factor (g) or (oz)

  if RadioButton8.Checked then
    weight_factor := 1;

  if RadioButton9.Checked then
    weight_factor := 0.0352739619;

  // update list to get matrix size from used substances

  UpdateList;

  arraysize := Form2.ListBox2.Items.Count;

  // define volume taking into account radio box setting for units
  // the end input volume is always converted to cubic meters
  // which is the unit used within all calculations ppm = g/m3

  // cubic meter
  Volume := StrtoFloat(Edit18.Text);

  // liter conversion
  if Radiobutton1.Checked then
    Volume := Volume / 1000;

  // gallon conversion
  if Radiobutton2.Checked then
    Volume := Volume * 3.78541178 / 1000;

  // correct volume if using concentrated solutions.
  if RadioButton6.Checked then
  Volume := Volume * StrToFloat(Edit17.Text);

  array_size := Form2.ListBox2.Items.Count;

  varcount := 0;

  // set and define molar mass array (contains molar masses for elements)

  getmolarmasses(molar_mass) ;
  getequivalents(equivalents) ;

  // define concentration conversion factor array

  SetLength(conc_factor, 16) ;

  // set size of string grid for solutions

  StringGrid2.RowCount := arraysize + 1 ;


  // set values for the concentration factor according to selected units


  // conversion factor for ppm is 1 for all values (no conversion needed)
  if RadioButton10.Checked then

  begin

  prev_conc := 'ppm' ;

       for i:= 0 to 15 do

       begin

       conc_factor[i] := 1 ;

       end ;

  end ;

  // conversion factor for M (mol/L)
 if RadioButton11.Checked then

  begin

       for i:= 0 to 15 do

       begin

       conc_factor[i] := 1000*molar_mass[i] ;

       end ;

  end ;

 // conversion factor for mM (mmol/L)
if RadioButton12.Checked then

 begin

      for i:= 0 to 15 do

      begin

      conc_factor[i] := molar_mass[i] ;

      end ;

 end;

// conversion factor for mN (meq/L)
if RadioButton13.Checked then

 begin

      for i:= 0 to 15 do

      begin

      conc_factor[i] := molar_mass[i]/equivalents[i] ;

      end ;

 end ;

    varnames := nil ;
    Result := nil ;

    SetLength(varnames, 16);
    SetLength(Result, 16);
    SetLength(all_element_targets, 16);

    for j := 1 to 16 do
    begin

      // load all element names (this time we don't need to discriminate as
      // we simply calculate for everyone
      varnames[j - 1] := (FindComponent('Label' + IntToStr(j)) as TLabel).Caption;
      all_element_targets[j-1] := StrToFloat((FindComponent('Edit' + IntToStr(j)) as TEdit).Text);
      StringGrid1.Cells[2, j] := '0';
      StringGrid1.Cells[3, j] := '0';
      grossError[j-1] := 0;
      instrumentalError[j-1] := 0;
      elementInSolutionA[j-1] := 0;
      elementInSolutionB[j-1] := 0;
      mixContribution[j-1] := 0;
    end;

    // load the database in order to get the weights and find the resulting ppm values

    MyDbf := TDbf.Create(nil);
    MyDbf.FilePathFull := '';
    MyDbf.TableName := substances_used_db;
    MyDbf.Open;
    MyDbf.Active := True;

    for i := 1 to StringGrid2.RowCount - 1 do
    begin

    MyDbf.First;                  // moves to the first data

    while not MyDbf.EOF do
    begin

      nameSubstance := MyDbf.FieldByName('Name').AsString;
      weight := StrToFloat(StringGrid2.Cells[AMOUNT_IDX, i]);
      nameToCompare := StringGrid2.Cells[NAME_IDX, i] ;

      if  MyDbf.FieldByName('isLiquid').AsBoolean = True then all_solids := False;

      If RadioButton6.Checked then
      nameToCompare := Copy(nameToCompare, 5, Length(nameToCompare));

      if nameSubstance = nameToCompare then
      begin

      for j := 0 to 15 do

      begin

        if ((1 / weight_factor) * weight *
          0.01 * MyDbf.FieldByName(varnames[j]).AsFloat * MyDbf.FieldByName(
          'Purity').AsFloat / Volume > 0) then

        begin

          upper := ((StrToFloat(StringGrid2.Cells[AMOUNT_IDX, i])+weight_error)) /
            (Volume - volume_error) ;
          lower := ((StrToFloat(StringGrid2.Cells[AMOUNT_IDX, i])-weight_error)) /
            (Volume + volume_error) ;

          if (RadioButton7.Checked = true) and (all_element_targets[j] <> 0) then
          instrumentalError[j] := ((upper - lower) * (100 / all_element_targets[j])) / 2 + instrumentalError[j];

          if (RadioButton6.Checked = true) and (all_element_targets[j] <> 0) then
          instrumentalError[j] := ((upper - lower) * (100 / all_element_targets[j])) /
          (2 * StrtoFloat(Edit17.Text)) + instrumentalError[j];

          hb_persubstance.Form9.StringGrid1.RowCount := hb_persubstance.Form9.StringGrid1.RowCount + 1 ;

          hb_persubstance.Form9.StringGrid1.Cells[0, hb_persubstance.Form9.StringGrid1.RowCount-1] := (nameSubstance);
          hb_persubstance.Form9.StringGrid1.Cells[1, hb_persubstance.Form9.StringGrid1.RowCount-1] :=(varnames[j]);

          if prev_conc = 'ppm' then

          hb_persubstance.Form9.StringGrid1.Cells[2, hb_persubstance.Form9.StringGrid1.RowCount-1] :=(
            FloattoStr(round2((1 / weight_factor) * weight *
            0.01 * MyDbf.FieldByName(varnames[j]).AsFloat * MyDbf.FieldByName(
            'Purity').AsFloat / Volume, 3)));

          if prev_conc <> 'ppm' then

          hb_persubstance.Form9.StringGrid1.Cells[2, hb_persubstance.Form9.StringGrid1.RowCount-1] :=(
            FloattoStrF((1/conc_factor[j])*(1 / weight_factor) * weight *
            0.01 * MyDbf.FieldByName(varnames[j]).AsFloat * MyDbf.FieldByName(
            'Purity').AsFloat / Volume, ffExponent, 4, 2));

          Result[j] := Result[j] + StrToFloat(hb_persubstance.Form9.StringGrid1.Cells[2, hb_persubstance.Form9.StringGrid1.RowCount-1]);

          if (StringGrid2.Cells[NAME_IDX, i][1] = 'A') and (RadioButton6.Checked) then
          elementInSolutionA[j] := StrToFloat(hb_persubstance.Form9.StringGrid1.Cells[2, hb_persubstance.Form9.StringGrid1.RowCount-1])+ elementInSolutionA[j] ;

          if (StringGrid2.Cells[NAME_IDX, i][1] = 'B') and (RadioButton6.Checked) then
          elementInSolutionB[j] := StrToFloat(hb_persubstance.Form9.StringGrid1.Cells[2, hb_persubstance.Form9.StringGrid1.RowCount-1]) + elementInSolutionB[j] ;

          //ShowMessage( nameSubstance + ' ' + varnames[j] + ' ' + FloatToStr(weight * 0.01 * MyDbf.FieldByName(varnames[j]).AsFloat * MyDbf.FieldByName('Purity').AsFloat));
          mixContribution[j] := mixContribution[j] + weight * 0.01 * MyDbf.FieldByName(varnames[j]).AsFloat * MyDbf.FieldByName('Purity').AsFloat ;

        end;

      end;

      StringGrid2.Cells[COST_IDX,i] := FloatToStr(round2(weight * MyDbf.FieldByName('Cost').AsFloat * 0.001 * DisplayedPriceMassFactor(MyDbf.FieldByName('IsLiquid').AsFloat, MyDbf.FieldByName('Density').AsFloat, weight_factor, nameSubstance), 1));

      end;

      MyDbf.Next;                                     // use .next here NOT .findnext!
    end;

    end;

    MyDbf.Close;
    MyDbf.Free;

    for i := 1 to StringGrid2.RowCount - 1 do totalWeight := totalWeight+StrToFloat(StringGrid2.Cells[AMOUNT_IDX, i]);

    // save results in main page as well
    for j := 1 to 16 do
    begin

        if all_element_targets[j-1] <> 0 then
        grossError[j-1] :=  (Result[j-1] * 100 / all_element_targets[j-1]) - 100 ;

        (FindComponent('RLabel' + IntToStr(j)) as TLabel).Caption := StringGrid1.Cells[1, i];
        StringGrid1.Cells[3, j] := '+/- ' + FloatToStr(Round(instrumentalError[j-1]*10)/10) + '%' ;
        if all_element_targets[j-1] = 0 then
          StringGrid1.Cells[2, j] := 'N/A'
        else
          StringGrid1.Cells[2, j] := FloatToStr(Round(grossError[j-1]*10)/10) + '%' ;

        // save the mix composition here
        hb_analysis.Form11.StringGrid1.Cells[1,j] := FloatToStr(round2(100*mixContribution[j-1]/totalWeight,3));
        if hb_analysis.Form11.StringGrid1.Cells[0,j] = 'K2O' then hb_analysis.Form11.StringGrid1.Cells[1,j] := FloatToStr(round2(1.2047*100*mixContribution[j-1]/totalWeight,3));
        if hb_analysis.Form11.StringGrid1.Cells[0,j] = 'P2O5' then hb_analysis.Form11.StringGrid1.Cells[1,j] := FloatToStr(round2(2.290*100*mixContribution[j-1]/totalWeight,3));

    end;

    if all_solids then Button19.Enabled := True;

    for i := 1 to 16 do
    begin

      for j := 0 to 15 do

      begin

        if (FindComponent('Label' + IntToStr(i)) as TLabel).Caption = varnames[j] then

        begin


          StringGrid1.Cells[0,i] := (FindComponent('Label' + IntToStr(i)) as TLabel).Caption;

          if prev_conc = 'ppm' then

          begin


          StringGrid1.Cells[1,i] := (FloatToStr(round2(Result[j] + waterquality[i - 1], 3)));

          (FindComponent('RLabel' + IntToStr(i)) as TLabel).Caption :=
            FloatToStr(round2(Result[j] + waterquality[i - 1], 3));

          end ;

          if prev_conc <> 'ppm' then

          begin

          StringGrid1.Cells[1,i] :=(FloatToStrF((1/conc_factor[j])*(Result[j] + waterquality[i - 1]), ffExponent, 4, 2));

          (FindComponent('RLabel' + IntToStr(i)) as TLabel).Caption :=
            FloatToStrF((1/conc_factor[j])*(Result[j] + waterquality[i - 1]), ffExponent,4, 2);

          end;

        end;

      end;

    end;

    // calculation of EC by empirical model
    if RadioButton15.Checked = True then
    begin
        predicted_ec := 0;
        for i := 1 to 16 do
        begin
            predicted_ec := conc_factor[i-1]*StrtoFloat(
              (FindComponent('RLabel' + IntToStr(i)) as TLabel).Caption) *
              ec_contribution[i - 1] + predicted_ec;
        end;
        predicted_ec := round2(predicted_ec+0.39661671, 3);
    end;

    // Calculation of EC by LMCv2 model
    if RadioButton14.Checked = True then
    begin

        // calculate ionic strength used for conductivity model
        ionic_strength := 0;
        for i := 1 to 16 do ionic_strength := zi[i-1]*zi[i-1]*(StrtoFloat((FindComponent('RLabel' + IntToStr(i)) as TLabel).Caption) /(1000*molar_mass[i-1])) + ionic_strength;

        predicted_ec := 0;
        for i := 1 to 16 do
        begin
            predicted_ec := conc_factor[i-1]
                            * (StrtoFloat((FindComponent('RLabel' + IntToStr(i)) as TLabel).Caption)/(1000*molar_mass[i-1]))
                            * ec_contribution[i - 1]
                            * exp(-0.7025187*sqrt(ionic_strength)*power(zi[i-1],1.5))
                            + predicted_ec;
        end;
        predicted_ec := round2(predicted_ec, 3);
    end;

    Panel6.Caption := 'EC=' + FloattoStr(predicted_ec) + ' mS/cm';

    Button10.Enabled := True;

    //determine volume unit for description label

        if RadioButton2.Checked then
          volumeunit := UIText('گالن', 'gallons');

        if RadioButton3.Checked then
          volumeunit := UIText('متر مکعب', 'cubic meters');

        if RadioButton1.Checked then
          volumeunit := UIText('لیتر', 'liters');

          Label20.Caption := UIText('مقادیر محاسبه‌شده برای تهیهٔ ', 'Calculated quantities to prepare ') +
            Edit18.Text + ' ' + volumeunit;

  // total cost calculation

  test := 0;

  for i := 0 to StringGrid2.RowCount - 2 do

  begin

    test := StrtoFloat(StringGrid2.Cells[COST_IDX,i+1]) + test;

  end;

  Label18.Caption := (UIText('هزینهٔ کل: ', 'Total cost: ') + FloattoStr(round2(test, 1)));

  // stock solution analysis

  if (RadioButton6.Checked) then
  begin

  for i := 0 to 15 do
  begin

        //ShowMessage(FloatToStr(elementInSolutionA[i]));
        elementInSolutionA[i] := 100 * elementInSolutionA[i] * StrtoFloat(Edit17.Text) / (1000*1000);

        if (varnames[i] <> 'P') and (varnames[i] <> 'K') then

        begin
          hb_stockanalysis.Form8.StringGrid1.Cells[0, i+ 1] := (varnames[i]);
          hb_stockanalysis.Form8.StringGrid1.Cells[1, i+ 1] := (FloattoStr(round2(elementInSolutionA[i], 5)));
        end;

        if varnames[i] = 'P' then

        begin
          hb_stockanalysis.Form8.StringGrid1.Cells[0, i+ 1] := ('P2O5');
          hb_stockanalysis.Form8.StringGrid1.Cells[1, i+ 1] := (
            FloattoStr(round2(elementInSolutionA[i] * 2.2915, 3)));
        end;


        if varnames[i] = 'K' then

        begin
          hb_stockanalysis.Form8.StringGrid1.Cells[0, i+ 1] := ('K2O');
          hb_stockanalysis.Form8.StringGrid1.Cells[1, i+ 1] := (
            FloattoStr(round2(elementInSolutionA[i] * 1.2047, 3)));
        end;


  end;

  for i := 0 to 15 do
  begin

        elementInSolutionB[i] := 100 * elementInSolutionB[i] * StrtoFloat(Edit17.Text) / (1000*1000);

        if (varnames[i] <> 'P') and (varnames[i] <> 'K') then

        begin
          hb_stockanalysis.Form8.StringGrid1.Cells[2, i+ 1] := (FloattoStr(round2(elementInSolutionB[i], 5)));
        end;

        if varnames[i] = 'P' then

        begin
          hb_stockanalysis.Form8.StringGrid1.Cells[2, i+ 1] := (
            FloattoStr(round2(elementInSolutionB[i] * 2.2915, 3)));
        end;


        if varnames[i] = 'K' then

        begin
          hb_stockanalysis.Form8.StringGrid1.Cells[2, i+ 1] := (
            FloattoStr(round2(elementInSolutionB[i] * 1.2047, 3)));
        end;

  end;


  end;

   // post ratios based on results posted on listboxes above

    hb_ratios.Form14.StringGrid1.Cells[0, hb_ratios.Form14.StringGrid1.RowCount - 1] :=('N: P: K') ;
    hb_ratios.Form14.StringGrid1.Cells[1, hb_ratios.Form14.StringGrid1.RowCount - 2] :=(getratio('N', 'P', 'K', 3)) ;
    hb_ratios.Form14.StringGrid1.Cells[0, hb_ratios.Form14.StringGrid1.RowCount - 1] :=('N: P2O5: K2O') ;
    hb_ratios.Form14.StringGrid1.Cells[1, hb_ratios.Form14.StringGrid1.RowCount - 2] :=(getratio('N', 'P2O5', 'K2O', 3)) ;
    hb_ratios.Form14.StringGrid1.Cells[0, hb_ratios.Form14.StringGrid1.RowCount - 1] :=('N: K') ;
    hb_ratios.Form14.StringGrid1.Cells[1, hb_ratios.Form14.StringGrid1.RowCount - 2] :=(getratio('N', 'K', 'K', 2) ) ;
    hb_ratios.Form14.StringGrid1.Cells[0, hb_ratios.Form14.StringGrid1.RowCount - 1] :=('N (NO3-): N (NH4+)') ;
    hb_ratios.Form14.StringGrid1.Cells[1, hb_ratios.Form14.StringGrid1.RowCount - 2] :=(getratio('N (NO3-)', 'N (NH4+)', 'K', 2) ) ;
    hb_ratios.Form14.StringGrid1.Cells[0, hb_ratios.Form14.StringGrid1.RowCount - 1] :=('Ca: Mg') ;
    hb_ratios.Form14.StringGrid1.Cells[1, hb_ratios.Form14.StringGrid1.RowCount - 2] :=(getratio('Ca', 'Mg', 'K', 2) ) ;

  end;

procedure TForm1.Button10Click(Sender: TObject);
var
  MyDbf: TDbf;
  i:     integer;
  used_string : string ;
begin
  if RadioButton6.Checked then
    if not ValidStockFactor(Edit17.Text) then Exit;

  if RadioButton4.Checked then

  begin

    MyDbf := TDbf.Create(nil);
    MyDbf.FilePathFull := '';
    MyDbf.TableName := substances_used_db;
    MyDbf.Open;
    MyDbf.Active := True;

    for i := 1 to StringGrid2.RowCount - 1 do

    begin

    used_string := StringGrid2.Cells[NAME_IDX,i] ;

    if RadioButton6.checked then
    delete (used_string,1,4);


      MyDbf.Filter := 'Name=' + QuotedStr(used_string);

      MyDbf.Filtered := True;       // This selects the filtered set
      MyDbf.First;

      MyDbf.Edit;

      MyDbf.FieldByName('Weight').AsFloat := StrtoFloat(StringGrid2.Cells[AMOUNT_IDX,i]);

      if RadioButton6.checked then
      MyDbf.FieldByName('Weight').AsFloat := StrtoFloat(StringGrid2.Cells[AMOUNT_IDX,i])/StrToFloat(Edit17.Text);

      MyDbf.Post;

    end;

    MyDbf.Close;

    MyDbf.Free;

    ShowMessage(UIText('وزن‌ها در پایگاه داده ذخیره شدند.', 'Weights saved to the database.'));

  end;

  if RadioButton5.Checked then

  begin

    for i := 1 to 16 do

    begin

      (FindComponent('Edit' + IntToStr(i)) as TEdit).Text :=
        (FindComponent('RLabel' + IntToStr(i)) as TLabel).Caption;

    end;

  end;

end;

procedure TForm1.Button11Click(Sender: TObject);
begin

  PageControl1.ActivePage := TabSheet1;

end;

procedure TForm1.Button12Click(Sender: TObject);
begin

  hb_stockanalysis.Form8.Visible := True;

end;

procedure TForm1.Button13Click(Sender: TObject);
var
  i: integer;
begin

  with TStringList.Create do

    try

      Add(Label20.Caption);

      Add(' , , , , ');
      Add('Name, Formula, Amount, Units, Amount, Units, Cost');

      for i := 0 to StringGrid2.RowCount - 1 do

      begin

      if StringGrid2.Cells[UNIT_IDX,i] = 'oz' then
      begin
        Add(StringGrid2.Cells[NAME_IDX,i]    + ',' +
            StringGrid2.Cells[FORMULA_IDX,i] + ',' +
            StringGrid2.Cells[AMOUNT_IDX,i]  + ',' +
            StringGrid2.Cells[UNIT_IDX,i]    + ',' +
            FloatToStr(StrToFloat(StringGrid2.Cells[AMOUNT_IDX,i])/16)  + ',' +
            'lb'    + ',' +
            StringGrid2.Cells[COST_IDX,i]);
      end;

      if StringGrid2.Cells[UNIT_IDX,i] = 'g' then
      begin
        Add(StringGrid2.Cells[NAME_IDX,i]    + ',' +
            StringGrid2.Cells[FORMULA_IDX,i] + ',' +
            StringGrid2.Cells[AMOUNT_IDX,i]  + ',' +
            StringGrid2.Cells[UNIT_IDX,i]    + ',' +
            FloatToStr(StrToFloat(StringGrid2.Cells[AMOUNT_IDX,i])/1000)   + ',' +
            'kg'    + ',' +
            StringGrid2.Cells[COST_IDX,i]);
      end;

      if StringGrid2.Cells[UNIT_IDX,i] = 'mL' then
      begin
        Add(StringGrid2.Cells[NAME_IDX,i]    + ',' +
            StringGrid2.Cells[FORMULA_IDX,i] + ',' +
            StringGrid2.Cells[AMOUNT_IDX,i]  + ',' +
            StringGrid2.Cells[UNIT_IDX,i]    + ',' +
            FloatToStr(StrToFloat(StringGrid2.Cells[AMOUNT_IDX,i])/1000)   + ',' +
            'L'    + ',' +
            StringGrid2.Cells[COST_IDX,i]);
      end;


      end;

      Add(' , , , , ');
      Add('Element, Results(ppm), GE, IE, Water (ppm)');

      for i := 0 to StringGrid1.RowCount - 1 do

      begin

        Add(StringGrid1.Cells[0,i] + ',' +
            StringGrid1.Cells[1,i] + ',' +
            StringGrid1.Cells[2,i] + ',' +
            StringGrid1.Cells[3,i] + ',' +
            StringGrid1.Cells[4,i]);

      end;

      Add(' , , , ,');
      Add(Panel6.Caption + ' +/- 10%');

      if SaveDialog1.Execute then
        SaveToFile(SaveDialog1.filename);

    finally

      Free;

    end;

end;

procedure TForm1.Button14Click(Sender: TObject);
begin

  hb_persubstance.Form9.Visible := True;

end;

procedure TForm1.Button15Click(Sender: TObject);
begin
  Edit1.Text  := '0';
  Edit3.Text  := '0';
  Edit4.Text  := '0';
  Edit5.Text  := '0';
  Edit6.Text  := '0';
  Edit7.Text  := '0';
  Edit8.Text  := '0';
  Edit10.Text  := '0';
  Edit9.Text  := '0';
  Edit12.Text := '0';
  Edit13.Text := '0';
  Edit14.Text := '0';
  Edit11.Text := '0';
  Edit15.Text := '0';
  Edit16.Text := '0';
  Edit2.Text := '0';
end;

procedure TForm1.Button16Click(Sender: TObject);
var
  i: integer;
  current_weight: double;
begin

  If StringGrid2.RowCount < 2 then exit;

  for i := 1 to StringGrid2.RowCount-1 do
  begin
      current_weight := StrToFloat(StringGrid2.Cells[AMOUNT_IDX, i]);
      StringGrid2.Cells[AMOUNT_IDX, i] := FloatToStr(round2(current_weight*1.05, 4));
  end;

  weightFineTunning;

end;

procedure TForm1.Button17Click(Sender: TObject);
var
  i: integer;
  current_weight: double;
begin

  If StringGrid2.RowCount < 2 then exit;

  for i := 1 to StringGrid2.RowCount-1 do
  begin
      current_weight := StrToFloat(StringGrid2.Cells[AMOUNT_IDX, i]);
      StringGrid2.Cells[AMOUNT_IDX, i] := FloatToStr(round2(current_weight*0.95, 4));
  end;

  weightFineTunning;

end;

procedure TForm1.Button18Click(Sender: TObject);
var
  MyDbf: TDbf;
  i:     integer;
  selected_item: integer;
begin

  Edit19.Text := 'DEFAULT' ;

  if ComboBox1.Items.Count = 0 then
    Exit;

  MyDbf := TDbf.Create(nil);
  MyDbf.FilePathFull := '';
  MyDbf.TableName := formulations_db;
  MyDbf.Open;
  MyDbf.Active := True;
  MyDbf.Filter := 'Name=' + QuotedStr('DEFAULT');

  MyDbf.Filtered := True;       // This selects the filtered set
  MyDbf.First;                  // moves the the first filtered data
  ComboBox1.Items.Delete(ComboBox1.ItemIndex);
  MyDbf.Delete;
  MyDbf.Close;
  MyDbf.Free;

  Button4Click(Sender);
end;

procedure TForm1.Button19Click(Sender: TObject);
begin
      hb_analysis.Form11.visible := True ;
end;

procedure TForm1.getmolarmasses(var molar_mass: array of double) ;
begin

  molar_mass[0] :=  14.007 ;
  molar_mass[1] := 14.007  ;
  molar_mass[2] :=  30.974 ;
  molar_mass[3] :=  39.098 ;
  molar_mass[4] :=  24.305 ;
  molar_mass[5] :=  40.078 ;
  molar_mass[6] :=  32.066 ;
  molar_mass[7] :=  55.845 ;
  molar_mass[8] := 54.938  ;
  molar_mass[9] :=  65.409 ;
  molar_mass[10] :=  10.811 ;
  molar_mass[11] :=  63.546 ;
  molar_mass[12] := 28.086  ;
  molar_mass[13] := 95.94  ;
  molar_mass[14] := 22.990  ;
  molar_mass[15] := 35.453  ;



end ;

procedure TForm1.getequivalents(var equivalents: array of integer);
begin

  equivalents[0] := 1 ;
  equivalents[1] := 1 ;
  equivalents[2] := 3 ;
  equivalents[3] := 1 ;
  equivalents[4] := 2 ;
  equivalents[5] := 2 ;
  equivalents[6] := 2 ;
  equivalents[7] := 2 ;
  equivalents[8] := 2 ;
  equivalents[9] := 2 ;
  equivalents[10] :=1  ;
  equivalents[11] :=2  ;
  equivalents[12] := 2  ;
  equivalents[13] := 2  ;
  equivalents[14] := 1  ;
  equivalents[15] := 1  ;

end;

function TForm1.getratio(first: string; second: string; third: string; items: integer): string ;
var
i: integer ;
j: integer ;
ratio: array[0..2] of double ;
temp : array [0..3] of double ;
names: array[0..3] of string ;
special: array[0..2] of integer ;
begin

hb_ratios.Form14.StringGrid1.RowCount := hb_ratios.Form14.StringGrid1.RowCount + 1 ;

temp[0] := 0 ;
temp[1] := 0 ;
temp[2] := 0 ;
temp[3] := 0 ;

names[0] := first ;
names[1] := second ;
names[2] := third ;

special[0] := -1 ;
special[1] := -1 ;
special[2] := -1 ;

if (items > 3) or
   (items < 2) then
   Result := 'no result' ;

for i := 0 to 3 do

         begin

              if names[i] = 'N' then

               begin

               names[i] := 'N (NO3-)' ;
               names[3]  := 'N (NH4+)' ;
               special[0] := i ;

               end ;

              if names[i] = 'P2O5' then

               begin

               names[i] := 'P' ;
               special[1] := i ;

               end ;

              if names[i] = 'K2O' then

               begin

               names[i] := 'K' ;
               special[2] := i ;

               end ;

         end;

for i:= 1 to 16 do

    begin

    for j := 0 to 3 do

        begin

         if StringGrid1.Cells[0,i] = names[j] then
          temp[j] := StrToFloat(StringGrid1.Cells[1,i]) ;

        end;

    end ;

if (temp[0] > 0) and
   (temp[1] > 0) and
   (temp[2] > 0) then

   begin

if (special[0] <> -1) and
   (names[special[0]] = 'N (NO3-)') then

   begin

   temp[special[0]] := temp[3]+temp[special[0]] ;

   end ;

if (special[1] <> -1) and
      (names[special[1]] = 'P') then

   begin

   temp[special[1]] := temp[special[1]]*2.2915 ;

   end ;

   if (special[2] <> -1) and
         (names[special[2]] = 'K') then

      begin

      temp[special[2]] := temp[special[2]]*1.2047 ;

      end ;

ratio[0] := 1 ;
ratio[1] := round2(temp[1]/temp[0],2) ;
ratio[2] := round2(temp[2]/temp[0],2) ;

if Items = 2 then
Result := FloatToStr(ratio[0]) + ': ' + FloatToStr(ratio[1]) ;

if Items = 3 then
Result := FloatToStr(ratio[0]) + ': ' + FloatToStr(ratio[1]) + ': ' + FloatToStr(ratio[2]) ;

   end;


end;

procedure TForm1.Button2Click(Sender: TObject);
var
  MyDbf:  TDbf;
  i:      integer;
  j:      integer;
  k:      integer;
  n:      integer ;
  varcount: integer;
  Volume: double;
  problem_matrix_left: array of array of double;
  problem_matrix_right: array of double;
  array_size: integer;
  answer: integer;
  arraysize: integer;
  name_array: array of array of string;
  report: DenseSolverLSReport;
  solutions: array of double;
  varnames: array of string;
  temp:   array of string;
  temp2:  array of double;
  vartargetvalue: array of double;
  degree_of_freedom: string;
  Result: array of double;
  test:   double;
  gross_error: array of double;
  instrumental_erro: array of double;
  ConcTypeArray: array of string;
  volumeunit: string;
  waterquality: array of double;
  instrumental_error: array of double;
  all_element_contributions : array of array of double ;
  all_element_names : array of string;
  all_element_targets : array of double ;
  preloaded_weight: array of double ;
  upper:  double;
  temp1: double ;
  temp3: double ;
  lower:  double;
  weight_error: double;
  volume_error: double;
  weight_factor: double;
  ec_contribution: array of double;
  molar_mass: array[0..15] of double ;
  cost:   array of double;
  conc_factor: array of double ;
  equivalents: array[0..15] of integer ;
  predicted_ec: double;
  mass_unit: string;
  ionic_strength: double;
  all_solids: boolean;
  mixContribution: array[0..15] of double;
  totalWeight: double;

  procedure SolveNonnegative;
  const
    MaxSweeps = 100000;
  var
    Norm, Z, Residual: array of double;
    Col, Row, Sweep: Integer;
    BScale, Tol, Grad, NextZ, Delta, Violation: Double;
    Feasible, Converged: Boolean;
    Active: array of Integer;
    ReducedA: array of array of Double;
    ReducedX, Candidate, TrialResidual: array of Double;
    ActiveCount, Idx, ReducedInfo, LimitingCol: Integer;
    ReducedReport: DenseSolverLSReport;
    Alpha, OldObjective, NewObjective, Fraction: Double;
    ValidTrial: Boolean;
  begin
    // Minimize ||A*x-b||^2 subject to x>=0. Water and fixed doses
    // have already been subtracted from b. Applies to every crop.
    SetLength(solutions, arraysize);
    if varcount = 0 then
    begin
      for Col := 0 to arraysize-1 do solutions[Col] := 0;
      Exit;
    end;
    if arraysize = 0 then
      raise Exception.Create('NNLS: no fertilizer variables');
    SetLength(Norm, arraysize);
    SetLength(Z, arraysize);
    SetLength(Residual, varcount);
    BScale := 1;
    for Row := 0 to varcount-1 do
    begin
      if Math.IsNan(problem_matrix_right[Row]) or Math.IsInfinite(problem_matrix_right[Row]) then
        raise Exception.Create('NNLS: invalid nutrient demand');
      BScale := Max(BScale, Abs(problem_matrix_right[Row]));
    end;
    Tol := 1E-10 * BScale;
    for Col := 0 to arraysize-1 do
    begin
      Norm[Col] := 0;
      for Row := 0 to varcount-1 do
      begin
        if Math.IsNan(problem_matrix_left[Row][Col]) or Math.IsInfinite(problem_matrix_left[Row][Col]) or
           (problem_matrix_left[Row][Col] < 0) then
          raise Exception.Create('NNLS: invalid fertilizer coefficient');
        Norm[Col] := Norm[Col] + Sqr(problem_matrix_left[Row][Col]);
      end;
      Norm[Col] := Sqrt(Norm[Col]);
      if Math.IsInfinite(Norm[Col]) then
        raise Exception.Create('NNLS: invalid column norm');
    end;

    // A feasible unconstrained optimum is also a constrained optimum.
    // Preserve the original SVD minimum-norm solution only in this case.
    RMatrixSolveLS(problem_matrix_left, varcount, arraysize,
      problem_matrix_right, 0.0, answer, report, solutions);
    Feasible := (answer > 0) and (Length(solutions) = arraysize);
    if Feasible then
      for Col := 0 to arraysize-1 do
        if (solutions[Col] < 0) or Math.IsNan(solutions[Col]) or
           Math.IsInfinite(solutions[Col]) then Feasible := False;
    if Feasible then
    begin
      for Row := 0 to varcount-1 do
      begin
        Residual[Row] := problem_matrix_right[Row];
        for Col := 0 to arraysize-1 do
          Residual[Row] := Residual[Row] - problem_matrix_left[Row][Col]*solutions[Col];
      end;
      for Col := 0 to arraysize-1 do
        if Norm[Col] > 0 then
        begin
          Grad := 0;
          for Row := 0 to varcount-1 do
            Grad := Grad + problem_matrix_left[Row][Col]/Norm[Col]*Residual[Row];
          if (Grad > Tol) or ((solutions[Col] > 0) and (Abs(Grad) > Tol)) then
            Feasible := False;
        end;
      if Feasible then Exit;
    end;

    // Cyclic coordinate minimization on normalized columns; every update
    // minimizes a constrained quadratic. No post-hoc clipping of a recipe.
    SetLength(solutions, arraysize);
    for Col := 0 to arraysize-1 do Z[Col] := 0;
    for Row := 0 to varcount-1 do Residual[Row] := problem_matrix_right[Row];
    Converged := False;
    for Sweep := 1 to MaxSweeps do
    begin
      for Col := 0 to arraysize-1 do
        if Norm[Col] > 0 then
        begin
          Grad := 0;
          for Row := 0 to varcount-1 do
            Grad := Grad + problem_matrix_left[Row][Col]/Norm[Col]*Residual[Row];
          NextZ := Max(0.0, Z[Col]+Grad);
          Delta := NextZ-Z[Col];
          Z[Col] := NextZ;
          if Delta <> 0 then
            for Row := 0 to varcount-1 do
              Residual[Row] := Residual[Row] - problem_matrix_left[Row][Col]/Norm[Col]*Delta;
        end;
      // Correlated fertilizer columns can make coordinate sweeps very slow.
      // Periodically minimize on the current positive support using SVD.
      // Move only along a feasible segment; the original global KKT test
      // below is still mandatory, including for all inactive columns.
      if (Sweep mod 16 = 0) then
      begin
        SetLength(Active, arraysize);
        ActiveCount := 0;
        for Col := 0 to arraysize-1 do
          if (Norm[Col] > 0) and (Z[Col] > 0) then
          begin
            Active[ActiveCount] := Col;
            Inc(ActiveCount);
          end;
        if ActiveCount > 0 then
        begin
          SetLength(ReducedA, varcount, ActiveCount);
          for Row := 0 to varcount-1 do
            for Idx := 0 to ActiveCount-1 do
              ReducedA[Row][Idx] := problem_matrix_left[Row][Active[Idx]]/Norm[Active[Idx]];
          RMatrixSolveLS(ReducedA, varcount, ActiveCount,
            problem_matrix_right, 0.0, ReducedInfo, ReducedReport, ReducedX);
          ValidTrial := (ReducedInfo > 0) and (Length(ReducedX) = ActiveCount);
          Alpha := 1.0;
          LimitingCol := -1;
          if ValidTrial then
            for Idx := 0 to ActiveCount-1 do
            begin
              Col := Active[Idx];
              if Math.IsNan(ReducedX[Idx]) or Math.IsInfinite(ReducedX[Idx]) then
              begin
                ValidTrial := False;
                Break;
              end;
              if ReducedX[Idx] < 0 then
              begin
                Fraction := Z[Col]/(Z[Col]-ReducedX[Idx]);
                if Fraction < Alpha then
                begin
                  Alpha := Fraction;
                  LimitingCol := Col;
                end;
              end;
            end;
          if ValidTrial and (Alpha > 0) then
          begin
            SetLength(Candidate, arraysize);
            SetLength(TrialResidual, varcount);
            for Col := 0 to arraysize-1 do Candidate[Col] := 0;
            for Idx := 0 to ActiveCount-1 do
            begin
              Col := Active[Idx];
              Candidate[Col] := Max(0.0, (1.0-Alpha)*Z[Col]+Alpha*ReducedX[Idx]);
            end;
            if LimitingCol >= 0 then Candidate[LimitingCol] := 0;
            OldObjective := 0;
            NewObjective := 0;
            for Row := 0 to varcount-1 do
            begin
              TrialResidual[Row] := problem_matrix_right[Row];
              for Col := 0 to arraysize-1 do
                if Norm[Col] > 0 then
                  TrialResidual[Row] := TrialResidual[Row] -
                    problem_matrix_left[Row][Col]/Norm[Col]*Candidate[Col];
              OldObjective := OldObjective + Sqr(Residual[Row]);
              NewObjective := NewObjective + Sqr(TrialResidual[Row]);
            end;
            if not Math.IsNan(NewObjective) and not Math.IsInfinite(NewObjective) and
               (NewObjective <= OldObjective) then
              for Col := 0 to arraysize-1 do Z[Col] := Candidate[Col];
          end;
        end;
      end;
      // Rebuild residual and certify KKT conditions for the whole system.
      for Row := 0 to varcount-1 do
      begin
        Residual[Row] := problem_matrix_right[Row];
        for Col := 0 to arraysize-1 do
          if Norm[Col] > 0 then
            Residual[Row] := Residual[Row] - problem_matrix_left[Row][Col]/Norm[Col]*Z[Col];
      end;
      Violation := 0;
      for Col := 0 to arraysize-1 do
        if Norm[Col] > 0 then
        begin
          Grad := 0;
          for Row := 0 to varcount-1 do
            Grad := Grad + problem_matrix_left[Row][Col]/Norm[Col]*Residual[Row];
          if Math.IsNan(Grad) or Math.IsInfinite(Grad) then
            raise Exception.Create('NNLS: invalid gradient');
          if Z[Col] > 0 then Violation := Max(Violation, Abs(Grad))
          else Violation := Max(Violation, Max(0.0, Grad));
        end;
      if Violation <= Tol then
      begin
        Converged := True;
        Break;
      end;
    end;
    if not Converged then
      raise Exception.Create('NNLS: convergence not certified; no recipe returned');
    for Col := 0 to arraysize-1 do
    begin
      solutions[Col] := 0;
      if Norm[Col] > 0 then solutions[Col] := Z[Col]/Norm[Col];
      if Math.IsNan(solutions[Col]) or Math.IsInfinite(solutions[Col]) then
        raise Exception.Create('NNLS: invalid solution');
    end;
  end;

begin
  if RadioButton6.Checked then
    if not ValidStockFactor(Edit17.Text) then Exit;

  //deal with null
  replaceNullWithZeroes();

  // clear listbox to get rid of old solutions

  StringGrid1.Clean;
  StringGrid2.Clean;
  StringGrid2.RowCount:= 1;
  StringGrid2.ColWidths[NAME_IDX] := 223;
  StringGrid2.ColWidths[FORMULA_IDX] := 180;
  StringGrid2.ColWidths[AMOUNT_IDX] := 170;
  StringGrid2.ColWidths[COST_IDX] := 110;
  hb_ratios.Form14.StringGrid1.Clean;
  hb_ratios.Form14.StringGrid1.RowCount := 1 ;
  hb_persubstance.Form9.StringGrid1.Clean;
  hb_persubstance.Form9.StringGrid1.RowCount := 1 ;
  hb_stockanalysis.Form8.StringGrid1.Clean ;

  //initializing variables for mix label calculation
  all_solids := True;
  totalWeight := 0;
  Button19.Enabled := False;
  for j:=0 to 15 do mixContribution[j] := 0;

  // EC parameters

  SetLength(ec_contribution, 16);

  if RadioButton15.Checked = True then
  begin
    ec_contribution[0]  := 0.403791;
    ec_contribution[1] := -0.308967;
    ec_contribution[2]  := 0.142525;
    ec_contribution[3]  := -0.110791;
    ec_contribution[4]  := -0.358782;
    ec_contribution[5]  := -0.283549;
    ec_contribution[6]  := 0.276118;
    ec_contribution[7]  := 0;
    ec_contribution[8]  := 0;
    ec_contribution[9]  := 0;
    ec_contribution[10]  := 0;
    ec_contribution[11] := 0;
    ec_contribution[12] := 0;
    ec_contribution[13] := 0;
    ec_contribution[14] := 0;
    ec_contribution[15] := 0;

  end;

  if RadioButton14.Checked = True then
  begin
    ec_contribution[0]  := 71.46 ;
    ec_contribution[1] := 73.5;
    ec_contribution[2]  := 57 ;
    ec_contribution[3]  := 73 ;
    ec_contribution[4]  := 106 ;
    ec_contribution[5]  := 119 ;
    ec_contribution[6]  := 160 ;
    ec_contribution[7]  := 108.0;
    ec_contribution[8]  := 0;
    ec_contribution[9]  := 0;
    ec_contribution[10]  := 0;
    ec_contribution[11] := 0;
    ec_contribution[12] := 0; // at the pH used in hydroponics, silicon does not conduct
    ec_contribution[13] := 76.35 ;
    ec_contribution[14] := 50.01 ;
    ec_contribution[15] := 0;
  end;


  // define water quality parameters
  SetLength(waterquality, 16);

  waterquality[0]  := StrtoFloat(hb_waterquality.Form6.Edit1.Text);
  waterquality[1]  := StrtoFloat(hb_waterquality.Form6.Edit2.Text);
  waterquality[2]  := StrtoFloat(hb_waterquality.Form6.Edit3.Text);
  waterquality[3]  := StrtoFloat(hb_waterquality.Form6.Edit4.Text);
  waterquality[4]  := StrtoFloat(hb_waterquality.Form6.Edit5.Text);
  waterquality[5]  := StrtoFloat(hb_waterquality.Form6.Edit6.Text);
  waterquality[6]  := StrtoFloat(hb_waterquality.Form6.Edit7.Text);
  waterquality[7]  := StrtoFloat(hb_waterquality.Form6.Edit8.Text);
  waterquality[8]  := StrtoFloat(hb_waterquality.Form6.Edit9.Text);
  waterquality[9]  := StrtoFloat(hb_waterquality.Form6.Edit10.Text);
  waterquality[10] := StrtoFloat(hb_waterquality.Form6.Edit11.Text);
  waterquality[11] := StrtoFloat(hb_waterquality.Form6.Edit12.Text);
  waterquality[12] := StrtoFloat(hb_waterquality.Form6.Edit13.Text);
  waterquality[13] := StrtoFloat(hb_waterquality.Form6.Edit14.Text);
  waterquality[14] := StrtoFloat(hb_waterquality.Form6.Edit15.Text);
  waterquality[15] := StrtoFloat(hb_waterquality.Form6.Edit16.Text);

  // set instrument precision values

  volume_error := StrtoFloat(hb_insprecision.Form7.Edit1.Text) * 0.001;

  weight_error := StrtoFloat(hb_insprecision.Form7.Edit2.Text);

  // set weight factor (g) or (oz)

  if RadioButton8.Checked then
  begin
    weight_factor := 1;
    mass_unit := 'g';
  end;

  if RadioButton9.Checked then
  begin
    weight_factor := 0.0352739619;
    mass_unit := 'oz';
  end;

  // update list to get matrix size from used substances

  UpdateList;

  arraysize := Form2.ListBox2.Items.Count;

  // define volume taking into account radio box setting for units
  // the end input volume is always converted to cubic meters
  // which is the unit used within all calculations ppm = g/m3

  // cubic meter
  Volume := StrtoFloat(Edit18.Text);

  // liter conversion
  if Radiobutton1.Checked then
    Volume := Volume / 1000;

  // gallon conversion
  if Radiobutton2.Checked then
    Volume := Volume * 3.78541178 / 1000;

  array_size := Form2.ListBox2.Items.Count;

  varcount := 0;

  // set and define molar mass array (contains molar masses for elements)

  getmolarmasses(molar_mass) ;
  getequivalents(equivalents) ;

  // define concentration conversion factor array

  SetLength(conc_factor, 16) ;

  // set size of string grid for solutions

  StringGrid2.RowCount := arraysize + 1 ;


  // set values for the concentration factor according to selected units


  // conversion factor for ppm is 1 for all values (no conversion needed)
  if RadioButton10.Checked then

  begin

  prev_conc := 'ppm' ;

       for i:= 0 to 15 do

       begin

       conc_factor[i] := 1 ;

       end ;

  end ;

  // conversion factor for M (mol/L)
 if RadioButton11.Checked then

  begin

       for i:= 0 to 15 do

       begin

       conc_factor[i] := 1000*molar_mass[i] ;

       end ;

  end ;

 // conversion factor for mM (mmol/L)
if RadioButton12.Checked then

 begin

      for i:= 0 to 15 do

      begin

      conc_factor[i] := molar_mass[i] ;

      end ;

 end;

// conversion factor for mN (meq/L)
if RadioButton13.Checked then

 begin

      for i:= 0 to 15 do

      begin

      conc_factor[i] := molar_mass[i]/equivalents[i] ;

      end ;

 end ;

  // This IF statement controls the type of calculation run
  // according to the radio buttons which control it

  // VERY IMPORTANT IF STATEMENT //
  if RadioButton4.Checked then
    // VERY IMPORTANT IF STATEMENT //
  begin

  // define arrays used to solve the linear equation system

    problem_matrix_left := nil ;

    problem_matrix_right := nil ;

    solutions := nil ;

    name_array := nil ;

    ConcTypeArray := nil ;

    cost := nil ;

    all_element_contributions := nil ;

    all_element_names := nil ;

    all_element_targets := nil ;

    SetLength(preloaded_weight, arraysize) ;

    SetLength(solutions, arraysize);

    SetLength(name_array, arraysize, 3);

    SetLength(ConcTypeArray, arraysize);

    SetLength(cost, arraysize);

    SetLength(IsLiquid, 2, arraysize) ;

    SetLength(all_element_contributions, 16, arraysize);

    SetLength(all_element_names, 16);

    SetLength(all_element_targets, 16);

     // set array to 0

    for i := 0 to arraysize - 1 do
    begin
      for j := 0 to 15 do
      begin
        all_element_contributions[j][i] := 0;

      end;
    end;

    // choose element to use as degree of freedom

    degree_of_freedom := hb_freedom.Form12.ComboBox1.Items[hb_freedom.Form12.ComboBox1.ItemIndex] ;

     // assign all element names to all_element_names array

    for i := 1 to 16 do

    begin

    all_element_names[i - 1] := (FindComponent('Label' + IntToStr(i)) as TLabel).Caption   ;

    if (all_element_names[i - 1] <> 'Si') then
    all_element_targets[i - 1] := (conc_factor[i-1])*StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text ) ;

    if (all_element_names[i - 1] = 'Si') and (ComboBox3.ItemIndex = 0) then
    all_element_targets[i - 1] := (conc_factor[i-1])*StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text ) ;

    if (all_element_names[i - 1] = 'Si') and (ComboBox3.ItemIndex = 1) then
    all_element_targets[i - 1] := 0.4684*(conc_factor[i-1])*StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text ) ;
   ;

    end ;

    // load the database in order to get the weights and find the resulting ppm values

    MyDbf := TDbf.Create(nil);
    MyDbf.FilePathFull := '';
    MyDbf.TableName := substances_used_db ;
    MyDbf.Open;
    MyDbf.Active := True;

    MyDbf.First; // moves to the first data

    i := 0 ;

    while not MyDbf.EOF do
    begin

      IsLiquid[0][i] := MyDbf.FieldByName('IsLiquid').AsFloat ;
      IsLiquid[1][i] := MyDbf.FieldByName('Density').AsFloat ;

      for j := 0 to 15 do

      begin
        if IsLiquid[0][i] = 0 then preloaded_weight[i] :=  (1 / weight_factor) * MyDbf.FieldByName('Weight').AsFloat ;
        if IsLiquid[0][i] = 1 then preloaded_weight[i] :=   MyDbf.FieldByName('Weight').AsFloat ;
        if IsLiquid[0][i] = 1 then all_solids := False;

        all_element_contributions[j][i] :=
        0.01 * MyDbf.FieldByName(all_element_names[j]).AsFloat * MyDbf.FieldByName('Purity').AsFloat / Volume;

       // if all_element_contributions[j][i] <> 0 then
       // ShowMessage(all_element_names[j] + ' ' +FloatToStr(all_element_contributions[j][i]));

      end;



      if preloaded_weight[i] > 0 then
      begin
        if not CheckBox3.Checked then
          ShowMessage(UIText('وزن ثابت انتخاب شده است برای ', 'A fixed weight was selected for ') +
            MyDbf.FieldByName('Name').AsString +
            UIText('. برنامه با رعایت این قید راه‌حل را پیدا می‌کند و اگر راه‌حل بهتر شود ممکن است مقدار بیشتری از این ماده اضافه کند.', '. The solver respects this constraint and may add more of this material if it improves the solution.'));

        // Convert the stock quantity to the final-solution basis used by the solver.
        if RadioButton6.Checked then
          preloaded_weight[i] := preloaded_weight[i] / StrToFloat(Edit17.Text);
      end;

       i := i + 1;
      MyDbf.Next;// use .next here NOT .findnext!
    end;

    MyDbf.Close;
    MyDbf.Free;

    // define variable count, names and intended values

    j := 0;

    varnames := nil ;
    vartargetvalue  := nil ;
    temp := nil ;
    temp2  := nil ;


    for i := 1 to 16 do
    begin

      if (StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text) > 0) and
        ((FindComponent('Label' + IntToStr(i)) as TLabel).Caption <> degree_of_freedom) then
      begin

        varcount := varcount + 1;

        if j > 0 then
        begin

          for k := 0 to j - 1 do

          begin

            temp[k]  := varnames[k];
            temp2[k] := vartargetvalue[k];

          end;
        end;


        //increase size of arrays to fit new data
        SetLength(varnames, j + 1);
        SetLength(vartargetvalue, j + 1);



        if j > 0 then

        begin

          for k := 0 to j - 1 do

          begin

            varnames[k] := temp[k];
            vartargetvalue[k] := temp2[k];

          end;
        end;

        temp3 := 0 ;

        for n := 0 to arraysize - 1 do

            begin

            temp3 :=  preloaded_weight[n]*all_element_contributions[i- 1][n] + temp3 ;

             end ;

        varnames[j] := (FindComponent('Label' + IntToStr(i)) as TLabel).Caption;

        if (varnames[j] <> 'Si') or (ComboBox3.ItemIndex = 0) then
        vartargetvalue[j] := conc_factor[i-1]*StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text) - waterquality[i - 1] - temp3;

        if (varnames[j] = 'Si') and (ComboBox3.ItemIndex = 1) then
        vartargetvalue[j] := 0.4684*conc_factor[i-1]*StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text) - waterquality[i - 1] - temp3;

        SetLength(temp, j + 1);
        SetLength(temp2, j + 1);

        j := j + 1;

      end;

    end;



    // assign element target values

    for i := 1 to 16 do

    begin

    all_element_targets[i - 1] := conc_factor[i-1]*StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text )  ;

    if (i=13) and (ComboBox3.ItemIndex = 1) then
    all_element_targets[i - 1] := 0.4684*conc_factor[i-1]*StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text )  ;


    end ;

    // definition of arrays which require varcount

       SetLength(problem_matrix_left, varcount, arraysize);

       SetLength(problem_matrix_right, varcount);


    // set array to 0

    for i := 0 to arraysize - 1 do
    begin


      for j := 0 to varcount - 1 do
      begin
        problem_matrix_left[j][i] := 0;

      end;
    end;

    // first get names from substances_used database

    i := 0;

    MyDbf := TDbf.Create(nil);
    MyDbf.FilePathFull := '';
    MyDbf.TableName := substances_used_db ;
    MyDbf.Open;
    MyDbf.Active := True;

    MyDbf.First;                  // moves to the first data

    while not MyDbf.EOF do
    begin
      name_array[i][0] := MyDbf.FieldByName('Name').AsString;
      name_array[i][1] := MyDbf.FieldByName('Formula').AsString;
      name_array[i][2] := MyDbf.FieldByName('Source').AsString;

      // if conditional for when A+B solutions are needed
      if Radiobutton6.Checked then

      begin

        ConcTypeArray[i] := MyDbf.FieldByName('ConcType').AsString;

        if ConcTypeArray[i] = '0' then

        begin

          ShowMessage(UIText('مادهٔ ', 'Material ') + name_array[i][0] +
            UIText(' با تهیهٔ محلول مادر سازگار نیست.', ' is incompatible with stock solution preparation.'));
          Exit;

        end;

      end;

      for j := 0 to varcount - 1 do
      begin

        problem_matrix_left[j][i] :=
          0.01 * MyDbf.FieldByName(varnames[j]).AsFloat * MyDbf.FieldByName('Purity').AsFloat / Volume;

      end;


      cost[i] := MyDbf.FieldByName('Cost').AsFloat;

      i := i + 1;
      MyDbf.Next;                                     // use .next here NOT .findnext!
    end;

    MyDbf.Close;
    MyDbf.Free;

    // right hand sided of the problem matrix (intended concentrations)

    for j := 0 to varcount - 1 do

    begin

      problem_matrix_right[j] := vartargetvalue[j];

    end;



    // check that there is at least one value for every element being evaluated

    for i := 0 to varcount - 1 do

    begin

      test := 0;

      for j := 0 to arraysize - 1 do

      begin

        test := problem_matrix_left[i][j] + test;

      end;

      if test = 0 then
      begin
        // Water and fixed doses are already subtracted from the right-hand side.
        // A zero-coefficient row with no remaining positive demand has constant
        // residual and does not require a fertilizer or prevent the least-squares solve.
        if problem_matrix_right[i] > 1E-9 then
        begin
          ShowMessage(UIText('خطا: هیچ ماده‌ای کسری این عنصر را تأمین نمی‌کند: ', 'Error: no selected material can supply the deficit of this element: ') + varnames[i]);
          if GetEnvironmentVariable('AGRINESRO_NATIVE_JOB') = '1' then
            raise Exception.Create('Unsupplied positive nutrient deficit: ' + varnames[i]);
          Exit;
        end
        else if problem_matrix_right[i] < -1E-9 then
          ShowMessage(UIText('مازاد این عنصر در آب یا وزن ثابت قابل حذف با کود نیست: ', 'An excess of this element in water or fixed weights cannot be removed by fertilizer: ') + varnames[i]);
      end;

    end;
    // solve equations using the MatrixSoleLS function

    SolveNonnegative;

    // calculate resulting ppm from solution


    SetLength(Result, 16);
    SetLength(gross_error, 16);
    SetLength(instrumental_error, 16);

    for i := 0 to 15 do

    begin

      test  := 0;
      upper := 0;
      lower := 0;

      for j := 0 to arraysize - 1 do

      begin

        if (solutions[j] > 0)  then

        begin
          test  := solutions[j] * all_element_contributions[i][j] +  preloaded_weight[j]*all_element_contributions[i][j] + test;
          upper := (preloaded_weight[j] + solutions[j] + weight_error) * all_element_contributions[i][j] * Volume /
            (Volume - volume_error) + upper;
          lower := (preloaded_weight[j] + solutions[j] - weight_error) * all_element_contributions[i][j] * Volume /
            (Volume + volume_error) + lower;
        end;

        if (solutions[j] <= 0) and (preloaded_weight[j] > 0)  then

        begin
          test  :=  preloaded_weight[j]*all_element_contributions[i][j] + test;
          upper := (preloaded_weight[j]  + weight_error) * all_element_contributions[i][j] * Volume /
            (Volume - volume_error) + upper;
          lower := (preloaded_weight[j]  - weight_error) * all_element_contributions[i][j] * Volume /
            (Volume + volume_error) + lower;
        end;

      end;

      Result[i] := test;

      if (RadioButton7.Checked = true) and (all_element_targets[i] <> 0) then
        instrumental_error[i] := ((upper - lower) * (100 / all_element_targets[i])) / 2;

      if (RadioButton6.Checked = true) and (all_element_targets[i] <> 0) then
        instrumental_error[i] := ((upper - lower) * (100 / all_element_targets[i])) /
          (2 * StrtoFloat(Edit17.Text));

      if all_element_targets[i] <> 0 then
      gross_error[i] := ((test+waterquality[i]) * 100 / (all_element_targets[i])) - 100;


      if   all_element_targets[i] = 0 then
      begin

      instrumental_error[i] := 0 ;
      gross_error[i] := 0 ;

      end ;


    end;

    // warn about values which are not used

    for i := 0 to arraysize - 1 do

    begin

     if (solutions[i] <= 0) and (preloaded_weight[i] <= 0) then

           begin

           ShowMessage(name_array[i][0] + UIText(' در نتیجهٔ نهایی استفاده نشده است. برای رسیدن به نتیجهٔ بهتر آن را حذف کنید.', ' was not used in the final result. Remove it to try to improve the solution.'));

           end;

    end;


    // post results on listbox


    for i := 0 to arraysize - 1 do

    begin

      if (solutions[i] > 0) then

      begin

        StringGrid2.Cells[FORMULA_IDX,i+1] := (name_array[i][1]);

        //determine volume unit for description label

        if RadioButton2.Checked then
          volumeunit := UIText('گالن', 'gallons');

        if RadioButton3.Checked then
          volumeunit := UIText('متر مکعب', 'cubic meters');

        if RadioButton1.Checked then
          volumeunit := UIText('لیتر', 'liters');

        // list additions for "direct addition" calculation type

        if RadioButton6.Checked = False then
        begin

          StringGrid2.Cells[NAME_IDX,i+1] := (name_array[i][0]);
          StringGrid2.Cells[SOURCE_IDX,i+1] := (name_array[i][2]);
          if IsLiquid[0][i] = 0 then
          begin
            // Native API must preserve the solver's unrounded gram mass.
            // The interactive display retains its original three-decimal format.
            if GetEnvironmentVariable('AGRINESRO_NATIVE_JOB') = '1' then
              StringGrid2.Cells[AMOUNT_IDX,i+1] := FloatToStrF((solutions[i]+preloaded_weight[i])*weight_factor, ffGeneral, 16, 0)
            else
              StringGrid2.Cells[AMOUNT_IDX,i+1] := FloatToStr(round2(solutions[i] * weight_factor+ preloaded_weight[i] * weight_factor, 3));
          end;
          if IsLiquid[0][i] = 1 then  StringGrid2.Cells[AMOUNT_IDX,i+1] := (FloatToStr(round2(solutions[i] + preloaded_weight[i], 3)) );
          StringGrid2.Cells[COST_IDX,i+1] := FloatToStr(round2(0.001 * (solutions[i] + preloaded_weight[i]) * cost[i] * MaterialPriceMassFactor(IsLiquid[0][i], IsLiquid[1][i], name_array[i][0]), 1));

          Label20.Caption := UIText('مقادیر محاسبه‌شده برای تهیهٔ ', 'Calculated quantities to prepare ') +
            Edit18.Text + ' ' + volumeunit;

        end;



        // List additions for A+B calculations

        if RadioButton6.Checked = True then

        begin

          StringGrid2.Cells[NAME_IDX,i+1] := (ConcTypeArray[i] + ' - ' + name_array[i][0]);
          StringGrid2.Cells[SOURCE_IDX,i+1] := (name_array[i][2]);

          if IsLiquid[0][i] = 0 then StringGrid2.Cells[AMOUNT_IDX,i+1] :=(FloatToStr(round2(solutions[i] * StrtoFloat(Edit17.Text) * weight_factor +preloaded_weight[i]* weight_factor*StrtoFloat(Edit17.Text), 3)));
          if IsLiquid[0][i] = 1 then StringGrid2.Cells[AMOUNT_IDX,i+1] :=(FloatToStr(round2(solutions[i] * StrtoFloat(Edit17.Text) +preloaded_weight[i]*StrtoFloat(Edit17.Text), 3)));

          StringGrid2.Cells[COST_IDX,i+1] := FloatToStr(round2(0.001 * (solutions[i] + preloaded_weight[i]) * cost[i] * StrToFloat(Edit17.Text) * MaterialPriceMassFactor(IsLiquid[0][i], IsLiquid[1][i], name_array[i][0]), 1));

          Label20.Caption := UIText('مقادیر محاسبه‌شده برای تهیهٔ ', 'Calculated quantities to prepare ') +
            Edit18.Text + ' ' + volumeunit + UIText(' از محلول A و ', ' of stock A and ') + Edit18.Text + ' ' +
            volumeunit + UIText(' از محلول B. استفاده کنید از ', ' of stock B. Use ') +
            FloatToStr(round2(1000 / StrtoFloat(Edit17.Text), 3)) +
            UIText('mL از هر یک از محلول‌های A و B در هر لیتر محلول نهایی', ' mL of each stock A and B per liter of final solution');

        end;

        end;

        if (solutions[i] <= 0) and (preloaded_weight[i] > 0) then

      begin

        StringGrid2.Cells[FORMULA_IDX,i+1] := (name_array[i][1]);

        //determine volume unit for description label

        if RadioButton2.Checked then
          volumeunit := UIText('گالن', 'gallons');

        if RadioButton3.Checked then
          volumeunit := UIText('متر مکعب', 'cubic meters');

        if RadioButton1.Checked then
          volumeunit := UIText('لیتر', 'liters');

        // list additions for "direct addition" calculation type

        if RadioButton6.Checked = False then
        begin

          StringGrid2.Cells[NAME_IDX,i+1] := (name_array[i][0]);
          StringGrid2.Cells[SOURCE_IDX,i+1] := (name_array[i][2]);
          if IsLiquid[0][i] = 0 then
            begin
              if GetEnvironmentVariable('AGRINESRO_NATIVE_JOB') = '1' then
                StringGrid2.Cells[AMOUNT_IDX,i+1] := FloatToStrF(preloaded_weight[i]*weight_factor, ffGeneral, 16, 0)
              else
                StringGrid2.Cells[AMOUNT_IDX,i+1] := FloatToStr(round2(preloaded_weight[i] * weight_factor, 3));
            end
          else
            StringGrid2.Cells[AMOUNT_IDX,i+1] := (FloatToStr(round2( preloaded_weight[i], 3)));
          StringGrid2.Cells[COST_IDX,i+1] := FloatToStr(round2(0.001 * preloaded_weight[i] * cost[i] * MaterialPriceMassFactor(IsLiquid[0][i], IsLiquid[1][i], name_array[i][0]), 1));

          Label20.Caption := UIText('مقادیر محاسبه‌شده برای تهیهٔ ', 'Calculated quantities to prepare ') +
            Edit18.Text + ' ' + volumeunit;

        end;

        // List additions for A+B calculations

        if RadioButton6.Checked = True then

        begin

          StringGrid2.Cells[NAME_IDX,i+1] :=(ConcTypeArray[i] + ' - ' + name_array[i][0]);
          StringGrid2.Cells[SOURCE_IDX,i+1] := (name_array[i][2]);

          if IsLiquid[0][i] = 0 then
            StringGrid2.Cells[AMOUNT_IDX,i+1] := FloatToStr(round2(preloaded_weight[i]*StrtoFloat(Edit17.Text) * weight_factor, 3))
          else
            StringGrid2.Cells[AMOUNT_IDX,i+1] :=(FloatToStr(
            round2(preloaded_weight[i]*StrtoFloat(Edit17.Text), 3)));

          StringGrid2.Cells[COST_IDX,i+1] := FloatToStr(round2(0.001 * preloaded_weight[i] * cost[i] * StrToFloat(Edit17.Text) * MaterialPriceMassFactor(IsLiquid[0][i], IsLiquid[1][i], name_array[i][0]), 1));

          Label20.Caption := UIText('مقادیر محاسبه‌شده برای تهیهٔ ', 'Calculated quantities to prepare ') +
            Edit18.Text + ' ' + volumeunit + UIText(' از محلول A و ', ' of stock A and ') + Edit18.Text + ' ' +
            volumeunit + UIText(' از محلول B. استفاده کنید از ', ' of stock B. Use ') +
            FloatToStr(round2(1000 / StrtoFloat(Edit17.Text), 3)) +
            UIText('mL از هر یک از محلول‌های A و B در هر لیتر محلول نهایی', ' mL of each stock A and B per liter of final solution');

        end;

      end;

        // Keep unused selected materials as explicit zero rows in the result.
        // The central interface must preserve material identities even when mass is zero.
        if (solutions[i] <= 0) and (preloaded_weight[i] <= 0) then
        begin
          StringGrid2.Cells[FORMULA_IDX,i+1] := name_array[i][1];
          if RadioButton6.Checked then
            StringGrid2.Cells[NAME_IDX,i+1] := ConcTypeArray[i] + ' - ' + name_array[i][0]
          else
            StringGrid2.Cells[NAME_IDX,i+1] := name_array[i][0];
          StringGrid2.Cells[SOURCE_IDX,i+1] := name_array[i][2];
          StringGrid2.Cells[AMOUNT_IDX,i+1] := '0';
          StringGrid2.Cells[COST_IDX,i+1] := '0';
        end;

        //add units to use
        if IsLiquid[0][i] = 0 then StringGrid2.Cells[UNIT_IDX,i+1] := mass_unit;
        if IsLiquid[0][i] = 1 then StringGrid2.Cells[UNIT_IDX,i+1] := 'mL';

    end;


    for i := 0 to 15 do

    begin

      test := 0;

      StringGrid1.Cells[0,i+1] := all_element_names[i];

      test := waterquality[i];;

      if prev_conc = 'ppm' then
      begin
        if GetEnvironmentVariable('AGRINESRO_NATIVE_JOB') = '1' then
          StringGrid1.Cells[1,i+1] := FloatToStrF((1/conc_factor[i])*(Result[i] + test), ffGeneral, 16, 0)
        else
          StringGrid1.Cells[1,i+1] := FloatToStr(round2((1/conc_factor[i])*(Result[i] + test), 3));
      end;

      if prev_conc <> 'ppm' then
      StringGrid1.Cells[1,i+1] := (FloatToStrF((1/conc_factor[i])*(Result[i] + test), ffExponent, 4, 2));

      if all_element_targets[i] = 0 then
          StringGrid1.Cells[2,i+1] := 'N/A'
        else
          StringGrid1.Cells[2,i+1] := (FloatToStr(round2(gross_error[i], 1)) + '%');

      StringGrid1.Cells[3,i+1] :=('+/- ' + FloatToStr(round2(instrumental_error[i], 1)) + '%');

      if prev_conc = 'ppm' then
      (FindComponent('RLabel' + IntToStr(i+1)) as TLabel).Caption := FloattoStr(round2((1/conc_factor[i])*Result[i] + test, 3)) ;

      if prev_conc <> 'ppm' then
      (FindComponent('RLabel' + IntToStr(i+1)) as TLabel).Caption := FloattoStrF((1/conc_factor[i])*Result[i] + test, ffExponent, 4, 2) ;

      if (prev_conc = 'ppm') and (i=12) and (ComboBox3.ItemIndex = 1) then
      (FindComponent('RLabel' + IntToStr(i+1)) as TLabel).Caption := FloattoStr(round2((1/0.4684)*(1/conc_factor[i])*Result[i] + test, 3)) ;

      if (prev_conc <> 'ppm') and (i=12) and (ComboBox3.ItemIndex = 1) then
      (FindComponent('RLabel' + IntToStr(i+1)) as TLabel).Caption := FloattoStrF((1/0.4684)*(1/conc_factor[i])*Result[i] + test, ffExponent, 4, 2) ;

    end;





    // check magnitude of instrumental and gross error

       // check for popup disabling
    if CheckBox3.Checked = false then

    begin

    for i := 0 to 15 do

    begin

      if (instrumental_error[i] > 100) then
        ShowMessage(UIText('خطای ابزار برای این عنصر زیاد است: ', 'Instrument error is high for this element: ') + all_element_names[i] +
          UIText('. برای کاهش خطا حجم محلول را افزایش دهید یا محلول غلیظ‌تری تهیه کنید.', '. Increase solution volume or prepare a more concentrated stock to reduce error.'));

      if (gross_error[i] > 100) then
        ShowMessage(UIText('خطای کلی این عنصر زیاد است: ', 'Total error is high for this element: ') + all_element_names[i] +
          UIText(' . احتمالاً راه‌حل مناسبی پیدا نشده است. ترکیب دیگری از مواد را امتحان کنید.', '. A suitable solution may not have been found. Try another combination of materials.'));

    end;

    end ;

    Button10.Enabled := True;

    // calculation of EC by empirical model
    if RadioButton15.Checked = True then
    begin
        predicted_ec := 0;
        for i := 1 to 16 do
        begin
            predicted_ec := conc_factor[i-1]*StrtoFloat(
              (FindComponent('RLabel' + IntToStr(i)) as TLabel).Caption) *
              ec_contribution[i - 1] + predicted_ec;
        end;
        predicted_ec := round2(predicted_ec+0.39661671, 3);
    end;

    // Calculation of EC by LMCv2 model
    if RadioButton14.Checked = True then
    begin

        // calculate ionic strength used for conductivity model
        ionic_strength := 0;
        for i := 1 to 16 do ionic_strength := zi[i-1]*zi[i-1]*(StrtoFloat((FindComponent('RLabel' + IntToStr(i)) as TLabel).Caption) /(1000*molar_mass[i-1])) + ionic_strength;

        predicted_ec := 0;
        for i := 1 to 16 do
        begin
            predicted_ec := conc_factor[i-1]
                            * (StrtoFloat((FindComponent('RLabel' + IntToStr(i)) as TLabel).Caption)/(1000*molar_mass[i-1]))
                            * ec_contribution[i - 1]
                            * exp(-0.7025187*sqrt(ionic_strength)*power(zi[i-1],1.5))
                            + predicted_ec;
        end;
        predicted_ec := round2(predicted_ec, 3);
    end;

    Panel6.Caption := 'EC=' + FloattoStr(predicted_ec) + ' mS/cm';

    // analysis of stock solutions

    if RadioButton6.Checked then

    begin

      //first analyze A solution      23.0  158.5   30.3  284.6  146.2   58.0  28.3

      for i := 0 to 15 do

      begin

        test := 0;

        for j := 0 to arraysize - 1 do

        begin

          if ((solutions[j] > 0) or (preloaded_weight[j] > 0)) and (ConcTypeArray[j] = 'A') then

          begin

            test := preloaded_weight[j]*all_element_contributions[i][j]*Volume + solutions[j] * all_element_contributions[i][j] * Volume + test;

          end;

        end;

        // the 100 is to convert to percentage and the 100,000 to convert cubic meter to mL
        // in order to do the %W/V calculation (g to mL).

        test := test * StrtoFloat(Edit17.Text) * 100 / (Volume * 1000000);

        if (all_element_names[i] <> 'P') and (all_element_names[i] <> 'K') then

        begin
          hb_stockanalysis.Form8.StringGrid1.Cells[0, i+ 1] := (all_element_names[i]);
          hb_stockanalysis.Form8.StringGrid1.Cells[1, i+ 1] := (FloattoStr(round2(test, 5)));
        end;

        if all_element_names[i] = 'P' then

        begin
          hb_stockanalysis.Form8.StringGrid1.Cells[0, i+ 1] := ('P2O5');
          hb_stockanalysis.Form8.StringGrid1.Cells[1, i+ 1] := (
            FloattoStr(round2(test * 2.2915, 3)));
        end;


        if all_element_names[i] = 'K' then

        begin
          hb_stockanalysis.Form8.StringGrid1.Cells[0, i+ 1] := ('K2O');
          hb_stockanalysis.Form8.StringGrid1.Cells[1, i+ 1] := (
            FloattoStr(round2(test * 1.2047, 3)));
        end;

      end;

      //now analyze B

      for i := 0 to 15 do

      begin

        test := 0;

        for j := 0 to arraysize - 1 do

        begin

          if ((solutions[j] > 0) or (preloaded_weight[j] > 0)) and (ConcTypeArray[j] = 'B') then

          begin

            test :=  preloaded_weight[j]*all_element_contributions[i][j]*Volume + solutions[j] * all_element_contributions[i][j] * Volume + test;

          end;

        end;

        // the 100 is to convert to percentage and the 100,000 to convert cubic meter to mL
        // in order to do the %W/V calculation (g to mL).

        test := test * StrtoFloat(Edit17.Text) * 100 / (Volume * 1000000);

        if (all_element_names[i] <> 'P') and (all_element_names[i] <> 'K') then

        begin
          hb_stockanalysis.Form8.StringGrid1.Cells[2, i+ 1] := (FloattoStr(round2(test, 5)));
        end;

        if all_element_names[i] = 'P' then

        begin
          hb_stockanalysis.Form8.StringGrid1.Cells[2, i+ 1] :=(
            FloattoStr(round2(test * 2.2915, 3)));
        end;


        if all_element_names[i] = 'K' then

        begin
          hb_stockanalysis.Form8.StringGrid1.Cells[2, i+ 1] :=(
            FloattoStr(round2(test * 1.2047, 3)));
        end;

      end;

    end;

    // carry out detailed analysis for each substance

    for i := 0 to arraysize - 1 do

    begin

      for  j := 0 to 15 do

      begin

        if (all_element_contributions[j][i] > 0) and (solutions[i] > 0) then

        begin

          hb_persubstance.Form9.StringGrid1.RowCount := hb_persubstance.Form9.StringGrid1.RowCount + 1 ;

          hb_persubstance.Form9.StringGrid1.Cells[0, hb_persubstance.Form9.StringGrid1.RowCount - 1] :=(name_array[i][0]);
          hb_persubstance.Form9.StringGrid1.Cells[1, hb_persubstance.Form9.StringGrid1.RowCount - 1] :=(all_element_names[j]);

          temp3 := solutions[i] * all_element_contributions[j][i]+preloaded_weight[i]*all_element_contributions[j][j] ;

           if prev_conc = 'ppm' then
          hb_persubstance.Form9.StringGrid1.Cells[2, hb_persubstance.Form9.StringGrid1.RowCount - 1] :=(
            FloattoStr(round2((1/conc_factor[j])*temp3, 3)));

            if prev_conc <> 'ppm' then
            hb_persubstance.Form9.StringGrid1.Cells[2, hb_persubstance.Form9.StringGrid1.RowCount - 1] :=(
            FloattoStrF((1/conc_factor[j])*temp3, ffExponent, 4, 2));

        end;

        if (all_element_contributions[j][i] > 0) and (solutions[i] <= 0) and (preloaded_weight[i] > 0) then

        begin

          hb_persubstance.Form9.StringGrid1.RowCount := hb_persubstance.Form9.StringGrid1.RowCount + 1 ;

          hb_persubstance.Form9.StringGrid1.Cells[0, hb_persubstance.Form9.StringGrid1.RowCount - 1] :=(name_array[i][0]);
          hb_persubstance.Form9.StringGrid1.Cells[1, hb_persubstance.Form9.StringGrid1.RowCount - 1] :=(all_element_names[j]);

          temp3 := preloaded_weight[i]*all_element_contributions[j][i] ;

          if prev_conc = 'ppm' then
          hb_persubstance.Form9.StringGrid1.Cells[2, hb_persubstance.Form9.StringGrid1.RowCount - 1] :=(
            FloattoStr(round2((1/conc_factor[j])*temp3, 3)));

            if prev_conc <> 'ppm' then
            hb_persubstance.Form9.StringGrid1.Cells[2, hb_persubstance.Form9.StringGrid1.RowCount - 1] :=(
            FloattoStrF((1/conc_factor[j])*temp3, ffExponent, 4, 2));

        end;

      end;

    end;


    // check for basic compatibility problems of stock solutions

    if  RadioButton6.Checked then

    begin

        if (StrtoFloat(hb_stockanalysis.Form8.StringGrid1.Cells[1, 6]) > 0) and
           (StrtoFloat(hb_stockanalysis.Form8.StringGrid1.Cells[1, 7]) > 0)  then
           ShowMessage(UIText('چیدمان محلول‌های مادر مناسب نیست. کلسیم و سولفات در یک مخزن قرار دارند. این ترکیب را تهیه نکنید.', 'Stock assignment is unsuitable: calcium and sulfate are in the same tank. Do not prepare this mixture.'));

        if (StrtoFloat(hb_stockanalysis.Form8.StringGrid1.Cells[2, 6]) > 0) and
           (StrtoFloat(hb_stockanalysis.Form8.StringGrid1.Cells[2, 7]) > 0)  then
           ShowMessage(UIText('چیدمان محلول‌های مادر مناسب نیست. کلسیم و سولفات در یک مخزن قرار دارند. این ترکیب را تهیه نکنید.', 'Stock assignment is unsuitable: calcium and sulfate are in the same tank. Do not prepare this mixture.'));

          temp1 :=  0 ;

          for i := 1 to hb_stockanalysis.Form8.StringGrid1.RowCount - 1 do

          begin

          temp1 := StrtoFloat( hb_stockanalysis.Form8.StringGrid1.Cells[1, i]) + temp1 ;

          end ;

          if temp1 > 30 then
          ShowMessage(UIText('محلول A ممکن است بیش از حد غلیظ باشد. پیش از تهیه در حجم زیاد، حلالیت را بررسی کنید.', 'Stock A may be too concentrated. Check solubility before preparing a large batch.')) ;


          temp1 :=  0 ;

          for i := 1 to hb_stockanalysis.Form8.StringGrid1.RowCount - 1 do

          begin

          temp1 := StrtoFloat( hb_stockanalysis.Form8.StringGrid1.Cells[2, i]) + temp1 ;

          end ;

          if temp1 > 30 then
          ShowMessage(UIText('محلول B ممکن است بیش از حد غلیظ باشد. پیش از تهیه در حجم زیاد، حلالیت را بررسی کنید.', 'Stock B may be too concentrated. Check solubility before preparing a large batch.')) ;



    end ;



    // END OF IMPORTANT IF STATEMENT
  end;
  // END OF IMPORTANT IF STATEMENT

      {

      From here we will be calulating concentrations from the custom masses input for
      each of the salts added to the substances_used database (the ones on the ListBox2 of
      the salt selection form).

      }


  // SECOND IMPORTANT IF STATEMENT
  if RadioButton5.Checked then
    // SECOND IMPORTANT IF STATEMENT

  begin

    varnames := nil ;
    Result := nil ;
    name_array := nil ;

    SetLength(varnames, 16);
    SetLength(Result, 16);
    SetLength(name_array, arraysize, 2);
    SetLength(IsLiquid, 2, arraysize) ;
    SetLength(all_element_contributions, 16, arraysize);

    for j := 1 to 16 do
    begin

      // load all element names (this time we don't need to discriminate as
      // we simply calculate for everyone
      varnames[j - 1] := (FindComponent('Label' + IntToStr(j)) as TLabel).Caption;

    end;

    // initialize the counter
    i := 0;

    // load the database in order to get the weights and find the resulting ppm values

    MyDbf := TDbf.Create(nil);
    MyDbf.FilePathFull := '';
    MyDbf.TableName := substances_used_db ;
    MyDbf.Open;
    MyDbf.Active := True;

    MyDbf.First;                  // moves to the first data

    while not MyDbf.EOF do
    begin
      name_array[i][0] := MyDbf.FieldByName('Name').AsString;
      name_array[i][1] := MyDbf.FieldByName('Formula').AsString;

      IsLiquid[0][i] := MyDbf.FieldByName('IsLiquid').AsFloat ;
      IsLiquid[1][i] := MyDbf.FieldByName('Density').AsFloat ;

      for j := 0 to 15 do
      begin
        if IsLiquid[0][i] = 1 then all_solids := False;
        all_element_contributions[j][i] :=
        0.01 * MyDbf.FieldByName((FindComponent('Label' + IntToStr(j+1)) as TLabel).Caption).AsFloat * MyDbf.FieldByName('Purity').AsFloat / Volume;
      end;

      if IsLiquid[0][i] = 0 then StringGrid2.Cells[UNIT_IDX,i+1] := mass_unit;
      if IsLiquid[0][i] = 1 then StringGrid2.Cells[UNIT_IDX,i+1] := 'mL';

      for j := 0 to 15 do

      begin

        // ppm values are very easily calculated using all the information
        // within the DB
        Result[j] := (1 / weight_factor) * MyDbf.FieldByName('Weight').AsFloat *
          0.01 * MyDbf.FieldByName(varnames[j]).AsFloat * MyDbf.FieldByName(
          'Purity').AsFloat / Volume + Result[j];

        if ((1 / weight_factor) * MyDbf.FieldByName('Weight').AsFloat *
          0.01 * MyDbf.FieldByName(varnames[j]).AsFloat * MyDbf.FieldByName(
          'Purity').AsFloat / Volume > 0) then

        begin

          hb_persubstance.Form9.StringGrid1.RowCount := hb_persubstance.Form9.StringGrid1.RowCount + 1 ;

          hb_persubstance.Form9.StringGrid1.Cells[0, hb_persubstance.Form9.StringGrid1.RowCount-1] := (name_array[i][1]);
          hb_persubstance.Form9.StringGrid1.Cells[1, hb_persubstance.Form9.StringGrid1.RowCount-1] :=(varnames[j]);

          if prev_conc = 'ppm' then

          hb_persubstance.Form9.StringGrid1.Cells[2, hb_persubstance.Form9.StringGrid1.RowCount-1] :=(
            FloattoStr(round2((1 / weight_factor) * MyDbf.FieldByName('Weight').AsFloat *
            0.01 * MyDbf.FieldByName(varnames[j]).AsFloat * MyDbf.FieldByName(
            'Purity').AsFloat / Volume, 3)));

          if prev_conc <> 'ppm' then

          hb_persubstance.Form9.StringGrid1.Cells[2, hb_persubstance.Form9.StringGrid1.RowCount-1] :=(
            FloattoStrF((1/conc_factor[j])*(1 / weight_factor) * MyDbf.FieldByName('Weight').AsFloat *
            0.01 * MyDbf.FieldByName(varnames[j]).AsFloat * MyDbf.FieldByName(
            'Purity').AsFloat / Volume, ffExponent, 4, 2));



        end;

      end;

      StringGrid2.Cells[NAME_IDX,i+1] := (name_array[i][0]);
      StringGrid2.Cells[FORMULA_IDX,i+1] := (name_array[i][1]);
      StringGrid2.Cells[COST_IDX,i+1] := FloatToStr(round2(MyDbf.FieldByName('Weight').AsFloat * MyDbf.FieldByName('Cost').AsFloat * 0.001 * DisplayedPriceMassFactor(IsLiquid[0][i], IsLiquid[1][i], weight_factor, name_array[i][0]), 1));
      StringGrid2.Cells[AMOUNT_IDX,i+1] := (MyDbf.FieldByName('Weight').AsString);

      i := i + 1;
      MyDbf.Next;                                     // use .next here NOT .findnext!
    end;

    MyDbf.Close;
    MyDbf.Free;


    for i := 1 to 16 do
    begin

      for j := 0 to 15 do

      begin

        if (FindComponent('Label' + IntToStr(i)) as TLabel).Caption = varnames[j] then

        begin


          StringGrid1.Cells[0,i] := (FindComponent('Label' + IntToStr(i)) as TLabel).Caption;

          if prev_conc = 'ppm' then

          begin


          StringGrid1.Cells[1,i] := (FloatToStr(round2(Result[j] + waterquality[i - 1], 3)));

          (FindComponent('RLabel' + IntToStr(i)) as TLabel).Caption :=
            FloatToStr(round2(Result[j] + waterquality[i - 1], 3));

          end ;

          if prev_conc <> 'ppm' then

          begin

          StringGrid1.Cells[1,i] :=(FloatToStrF((1/conc_factor[j])*(Result[j] + waterquality[i - 1]), ffExponent, 4, 2));

          (FindComponent('RLabel' + IntToStr(i)) as TLabel).Caption :=
            FloatToStrF((1/conc_factor[j])*(Result[j] + waterquality[i - 1]), ffExponent,4, 2);

          end;

        end;

      end;

    end;



    // calculation of EC by empirical model
    if RadioButton15.Checked = True then
    begin
        predicted_ec := 0;
        for i := 1 to 16 do
        begin
            predicted_ec := conc_factor[i-1]*StrtoFloat(
              (FindComponent('RLabel' + IntToStr(i)) as TLabel).Caption) *
              ec_contribution[i - 1] + predicted_ec;
        end;
        predicted_ec := round2(predicted_ec+0.39661671, 3);
    end;

    // Calculation of EC by LMCv2 model
    if RadioButton14.Checked = True then
    begin

        // calculate ionic strength used for conductivity model
        ionic_strength := 0;
        for i := 1 to 16 do ionic_strength := zi[i-1]*zi[i-1]*(StrtoFloat((FindComponent('RLabel' + IntToStr(i)) as TLabel).Caption) /(1000*molar_mass[i-1])) + ionic_strength;

        predicted_ec := 0;
        for i := 1 to 16 do
        begin
            predicted_ec := conc_factor[i-1]
                            * (StrtoFloat((FindComponent('RLabel' + IntToStr(i)) as TLabel).Caption)/(1000*molar_mass[i-1]))
                            * ec_contribution[i - 1]
                            * exp(-0.7025187*sqrt(ionic_strength)*power(zi[i-1],1.5))
                            + predicted_ec;
        end;
        predicted_ec := round2(predicted_ec, 3);
    end;

    Panel6.Caption := 'EC=' + FloattoStr(predicted_ec) + ' mS/cm';

    Button10.Enabled := True;

    //determine volume unit for description label

        if RadioButton2.Checked then
          volumeunit := UIText('گالن', 'gallons');

        if RadioButton3.Checked then
          volumeunit := UIText('متر مکعب', 'cubic meters');

        if RadioButton1.Checked then
          volumeunit := UIText('لیتر', 'liters');

    Label20.Caption := UIText('مقادیر محاسبه‌شده برای تهیهٔ ', 'Calculated quantities to prepare ') +
            Edit18.Text + ' ' + volumeunit;


    // END OF SECOND IMPORTANT IF STATEMENT
  end;
  // END OF SECOND IMPORTANT IF STATEMENT




  //check and assign any empty elements in StringGrid

  for i := 0 to StringGrid2.RowCount - 2 do

  begin

    if (StringGrid2.Cells[NAME_IDX,i+1]) = '' then
    begin
    StringGrid2.Cells[NAME_IDX,i+1] := name_array[i][0] ;
    StringGrid2.Cells[FORMULA_IDX,i+1] := name_array[i][1] ;
    StringGrid2.Cells[AMOUNT_IDX,i+1] := '0' ;
    StringGrid2.Cells[COST_IDX,i+1] := '0' ;
    end;

  end;

  // total cost and mix calculation

   test := 0;

   for i := 1 to StringGrid2.RowCount - 1 do
   begin
      test := StrtoFloat(StringGrid2.Cells[COST_IDX,i]) + test;
      totalWeight := totalWeight + StrtoFloat(StringGrid2.Cells[AMOUNT_IDX,i]);
      for j:= 0 to 15 do mixContribution[j] := mixContribution[j] + StrtoFloat(StringGrid2.Cells[AMOUNT_IDX,i])*all_element_contributions[j][i-1]*Volume;
   end;

   for j := 1 to 16 do
   begin
        hb_analysis.Form11.StringGrid1.Cells[1,j] := FloatToStr(round2(100*mixContribution[j-1]/totalWeight,3));
        if hb_analysis.Form11.StringGrid1.Cells[0,j] = 'K2O' then hb_analysis.Form11.StringGrid1.Cells[1,j] := FloatToStr(round2(1.2047*100*mixContribution[j-1]/totalWeight,3));
        if hb_analysis.Form11.StringGrid1.Cells[0,j] = 'P2O5' then hb_analysis.Form11.StringGrid1.Cells[1,j] := FloatToStr(round2(2.290*100*mixContribution[j-1]/totalWeight,3));
   end;

   if all_solids then Button19.Enabled := True;

  Label18.Caption := (UIText('هزینهٔ کل: ', 'Total cost: ') + FloattoStr(round2(test, 1)));


   // post ratios based on results posted on listboxes above

    hb_ratios.Form14.StringGrid1.Cells[0, hb_ratios.Form14.StringGrid1.RowCount - 1] :=('N: P: K') ;
    hb_ratios.Form14.StringGrid1.Cells[1, hb_ratios.Form14.StringGrid1.RowCount - 2] :=(getratio('N', 'P', 'K', 3)) ;
    hb_ratios.Form14.StringGrid1.Cells[0, hb_ratios.Form14.StringGrid1.RowCount - 1] :=('N: P2O5: K2O') ;
    hb_ratios.Form14.StringGrid1.Cells[1, hb_ratios.Form14.StringGrid1.RowCount - 2] :=(getratio('N', 'P2O5', 'K2O', 3)) ;
    hb_ratios.Form14.StringGrid1.Cells[0, hb_ratios.Form14.StringGrid1.RowCount - 1] :=('N: K') ;
    hb_ratios.Form14.StringGrid1.Cells[1, hb_ratios.Form14.StringGrid1.RowCount - 2] :=(getratio('N', 'K', 'K', 2) ) ;
    hb_ratios.Form14.StringGrid1.Cells[0, hb_ratios.Form14.StringGrid1.RowCount - 1] :=('N (NO3-): N (NH4+)') ;
    hb_ratios.Form14.StringGrid1.Cells[1, hb_ratios.Form14.StringGrid1.RowCount - 2] :=(getratio('N (NO3-)', 'N (NH4+)', 'K', 2) ) ;
    hb_ratios.Form14.StringGrid1.Cells[0, hb_ratios.Form14.StringGrid1.RowCount - 1] :=('Ca: Mg') ;
    hb_ratios.Form14.StringGrid1.Cells[1, hb_ratios.Form14.StringGrid1.RowCount - 2] :=(getratio('Ca', 'Mg', 'K', 2) ) ;
    hb_ratios.Form14.StringGrid1.Cells[0, hb_ratios.Form14.StringGrid1.RowCount - 1] :=('K: Ca') ;
    hb_ratios.Form14.StringGrid1.Cells[1, hb_ratios.Form14.StringGrid1.RowCount - 2] :=(getratio('K', 'Ca', 'Ca', 2) ) ;

   // enable or disable stock solution analysis button
  if RadioButton6.Checked then Button12.Enabled := True else  Button12.Enabled := False;

  // set water quality values
  for j := 1 to 16 do StringGrid1.Cells[4,j] := FloatToStr(waterquality[j-1]);

  if GetEnvironmentVariable('AGRINESRO_NATIVE_JOB') = '1' then WriteLn('HB_API_COMPLETED');
  if CheckBox3.Checked = false then
  ShowMessage(UIText('محاسبه انجام شد.', 'Calculation completed.'));

end;

procedure TForm1.Button3Click(Sender: TObject);
var

  MyDbf: TDbf;
  oldvalues1: array of array of string;
  oldvalues: array of array of double;
  i: integer;
  j: integer;

begin

  MyDbf := TDbf.Create(nil);
  try
    { use relative path to "data" directory }
    MyDbf.FilePath   := '';
    { we want to use Visual dBase VII compatible tables }
    MyDbf.TableLevel := 7;
    MyDbf.Exclusive  := True;
    MyDbf.TableName  := substances_db ;
    with MyDbf.FieldDefs do
    begin
      Add('Name', ftString, 80, False);
      Add('Formula', ftString, 80, False);
      Add('Source', ftString, 80, False);
      Add('Purity', ftFloat, 0, False);
      Add('N (NO3-)', ftFloat, 0, False);
      Add('N (NH4+)', ftFloat, 0, False);
      Add('P', ftFloat, 0, False);
      Add('K', ftFloat, 0, False);
      Add('Mg', ftFloat, 0, False);
      Add('Ca', ftFloat, 0, False);
      Add('S', ftFloat, 0, False);
      Add('B', ftFloat, 0, False);
      Add('Fe', ftFloat, 0, False);
      Add('Zn', ftFloat, 0, False);
      Add('Mn', ftFloat, 0, False);
      Add('Cu', ftFloat, 0, False);
      Add('Mo', ftFloat, 0, False);
      Add('Na', ftFloat, 0, False);
      Add('Si', ftFloat, 0, False);
      Add('Cl', ftFloat, 0, False);
      Add('isLiquid', ftFloat, 0, False);
      Add('Density', ftFloat, 0, False);
      Add('Cost', ftFloat, 0, False);
      Add('ConcType', ftString, 80, False);
    end;
    MyDbf.CreateTable;
    MyDbf.FieldDefs.Clear;
    MyDbf.Open;
    MyDbf.AddIndex('name', 'Name', [ixCaseInsensitive]);
    MyDbf.AddIndex('formula', 'Formula', [ixCaseInsensitive]);
    MyDbf.Close;
  finally
    MyDbf.Free;
  end;

  SetLength(oldvalues1, 50, 3);
  SetLength(oldvalues, 50, 17);

  MyDbf := TDbf.Create(nil);
  MyDbf.FilePathFull := '';
  MyDbf.TableName := 'substances_win_backup.dbf';
  MyDbf.Open;

  MyDbf.First;

  i := 0;

  while not MyDbf.EOF do
  begin

    oldvalues1[i][0] := MyDbf.FieldByName('Name').AsString;
    oldvalues1[i][1] := MyDbf.FieldByName('Formula').AsString;
    oldvalues1[i][2] := MyDbf.FieldByName('ConcType').AsString;
    oldvalues[i][0]  := MyDbf.FieldByName('Purity').AsFloat;
    ;
    oldvalues[i][1]  := MyDbf.FieldByName('N (NO3-)').AsFloat;
    oldvalues[i][2]  := MyDbf.FieldByName('P').AsFloat;
    oldvalues[i][3]  := MyDbf.FieldByName('K').AsFloat;
    oldvalues[i][4]  := MyDbf.FieldByName('Mg').AsFloat;
    oldvalues[i][5]  := MyDbf.FieldByName('Ca').AsFloat;
    oldvalues[i][6]  := MyDbf.FieldByName('S').AsFloat;
    oldvalues[i][7]  := MyDbf.FieldByName('B').AsFloat;
    oldvalues[i][8]  := MyDbf.FieldByName('Fe').AsFloat;
    oldvalues[i][9]  := MyDbf.FieldByName('Zn').AsFloat;
    oldvalues[i][10] := MyDbf.FieldByName('Cu').AsFloat;
    oldvalues[i][11] := MyDbf.FieldByName('Mo').AsFloat;
    oldvalues[i][12] := MyDbf.FieldByName('Na').AsFloat;
    oldvalues[i][13] := MyDbf.FieldByName('Si').AsFloat;
    oldvalues[i][14] := MyDbf.FieldByName('Cl').AsFloat;
    oldvalues[i][15] := MyDbf.FieldByName('Mn').AsFloat;
    oldvalues[i][16] := MyDbf.FieldByName('N (NH4+)').AsFloat;


    i := i + 1;

    MyDbf.Next;                                     // use .next here NOT .findnext!

  end;

  MyDbf.Close;
  MyDbf.Free;


  MyDbf := TDbf.Create(nil);
  MyDbf.FilePathFull := '';
  MyDbf.TableName := substances_db;
  MyDbf.Open;

  MyDbf.Active := True;

  for j := 0 to i do

  begin

    MyDbf.Insert;

    MyDbf.FieldByName('Name').AsString := oldvalues1[j][0];
    MyDbf.FieldByName('Formula').AsString := oldvalues1[j][1];
    MyDbf.FieldByName('ConcType').AsString := oldvalues1[j][2];
    MyDbf.FieldByName('Purity').AsFloat := oldvalues[j][0];
    MyDbf.FieldByName('N (NO3-)').AsFloat := oldvalues[j][1];
    MyDbf.FieldByName('P').AsFloat    := oldvalues[j][2];
    MyDbf.FieldByName('K').AsFloat    := oldvalues[j][3];
    MyDbf.FieldByName('Mg').AsFloat   := oldvalues[j][4];
    MyDbf.FieldByName('Ca').AsFloat   := oldvalues[j][5];
    MyDbf.FieldByName('S').AsFloat    := oldvalues[j][6];
    MyDbf.FieldByName('B').AsFloat    := oldvalues[j][7];
    MyDbf.FieldByName('Fe').AsFloat   := oldvalues[j][8];
    MyDbf.FieldByName('Zn').AsFloat   := oldvalues[j][9];
    MyDbf.FieldByName('Cu').AsFloat   := oldvalues[j][10];
    MyDbf.FieldByName('Mo').AsFloat   := oldvalues[j][11];
    MyDbf.FieldByName('Na').AsFloat   := oldvalues[j][12];
    MyDbf.FieldByName('Si').AsFloat   := oldvalues[j][13];
    MyDbf.FieldByName('Cl').AsFloat   := oldvalues[j][14];
    MyDbf.FieldByName('Mn').AsFloat   := oldvalues[j][15];
    MyDbf.FieldByName('N (NH4+)').AsFloat := oldvalues[j][16];
    MyDbf.FieldByName('Cost').AsFloat := 0;
    ;

    MyDbf.Post;

  end;

  MyDbf.Close;
  MyDbf.Free;

end;

procedure TForm1.Button4Click(Sender: TObject);
var
  MyDbf: TDbf;
begin

  if Edit19.Text = 'نام فرمول غذایی را وارد کنید' then
  begin
    ShowMessage(UIText('نام را در کادر مربوط وارد کنید.', 'Enter a name in the corresponding field.')) ;
    Exit;
  end;

  MyDbf := TDbf.Create(nil);
  MyDbf.FilePathFull := '';
  MyDbf.TableName := formulations_db;
  MyDbf.Open;
  MyDbf.Active := True;

  MyDbf.Insert;

  MyDbf.FieldByName('Name').AsString := Edit19.Text;
  MyDbf.FieldByName('N (NO3-)').AsFloat := StrtoFloat(Edit1.Text);
  MyDbf.FieldByName('N (NH4+)').AsFloat := StrtoFloat(Edit2.Text);
  MyDbf.FieldByName('P').AsFloat     := StrtoFloat(Edit3.Text);
  MyDbf.FieldByName('K').AsFloat     := StrtoFloat(Edit4.Text);
  MyDbf.FieldByName('Mg').AsFloat    := StrtoFloat(Edit5.Text);
  MyDbf.FieldByName('Ca').AsFloat    := StrtoFloat(Edit6.Text);
  MyDbf.FieldByName('S').AsFloat     := StrtoFloat(Edit7.Text);
  MyDbf.FieldByName('Fe').AsFloat    := StrtoFloat(Edit8.Text);
  MyDbf.FieldByName('Mn').AsFloat    := StrtoFloat(Edit9.Text);
  MyDbf.FieldByName('Zn').AsFloat    := StrtoFloat(Edit10.Text);
  MyDbf.FieldByName('B').AsFloat     := StrtoFloat(Edit11.Text);
  MyDbf.FieldByName('Cu').AsFloat    := StrtoFloat(Edit12.Text);
  MyDbf.FieldByName('Si').AsFloat    := StrtoFloat(Edit13.Text);
  MyDbf.FieldByName('Mo').AsFloat    := StrtoFloat(Edit14.Text);
  MyDbf.FieldByName('Na').AsFloat    := StrtoFloat(Edit15.Text);
  MyDbf.FieldByName('Cl').AsFloat    := StrtoFloat(Edit16.Text);


  if RadioButton10.Checked then
  MyDbf.FieldByName('Units').AsString := 'ppm' ;

  if RadioButton11.Checked then
  MyDbf.FieldByName('Units').AsString := 'M' ;

  if RadioButton12.Checked then
  MyDbf.FieldByName('Units').AsString := 'mM' ;

  if RadioButton13.Checked then
  MyDbf.FieldByName('Units').AsString := 'mN' ;

  MyDbf.Post;

  MyDbf.Close;

  MyDbf.Free;

  if Edit19.Text <> 'DEFAULT' then
  ShowMessage(UIText('فرمول ', 'Formula ') + Edit19.Text + UIText(' در پایگاه داده ذخیره شد.', ' saved to the database.'));

  Form1.UpdateComboBox;

  Button6.Enabled := True;

end;

procedure TForm1.Button4Resize(Sender: TObject);
begin

end;


procedure TForm1.Button5Click(Sender: TObject);

var
  MyDbf: TDbf;

begin

  MyDbf := TDbf.Create(nil);
  try
    { use relative path to "data" directory }
    MyDbf.FilePath   := '';
    { we want to use Visual dBase VII compatible tables }
    MyDbf.TableLevel := 7;
    MyDbf.Exclusive  := True;
    MyDbf.TableName  := 'tissue_analysis_win.dbf';
    with MyDbf.FieldDefs do
    begin
   {   Add('Name', ftString, 80, False);
      Add('Time', ftDateTime, 0, False);
      Add('pH1', ftFloat, 0, False);
      Add('pH2', ftFloat, 0, False);
      Add('EC1', ftFloat, 0, False);
      Add('EC2', ftFloat, 0, False);
      Add('Default', ftString, 80, False);
      }
      Add('Name', ftString, 80, False);
      //Add('Formula', ftString, 80, False);
      //Add('Source', ftString, 80, False);
      //Add('Purity', ftFloat, 0, False);
      //Add('Cost', ftFloat, 0, False);
      //Add('Weight', ftFloat, 0, False);
      Add('N', ftFloat, 0, False);
      Add('P', ftFloat, 0, False);
      Add('K', ftFloat, 0, False);
      Add('Mg', ftFloat, 0, False);
      Add('Ca', ftFloat, 0, False);
      Add('S', ftFloat, 0, False);
      Add('B', ftFloat, 0, False);
      Add('Fe', ftFloat, 0, False);
      Add('Zn', ftFloat, 0, False);
      Add('Cu', ftFloat, 0, False);
      Add('Mo', ftFloat, 0, False);
      Add('Mn', ftFloat, 0, False);
      Add('Na', ftFloat, 0, False);
      Add('Si', ftFloat, 0, False);
      Add('Cl', ftFloat, 0, False);
   //   Add('N (NH4+)', ftFloat, 0, False);
   //  Add('Default', ftInteger, 0, False);
   //   Add('isLiquid', ftFloat, 0, False);
   //   Add('Density', ftFloat, 0, False);
   //   Add('ConcType', ftString, 80, False);
    end;
    MyDbf.CreateTable;
    MyDbf.FieldDefs.Clear;
    MyDbf.Open;
    //MyDbf.AddIndex('name', 'Name', [ixCaseInsensitive]);
    //MyDbf.AddIndex('default', 'Default', [ixCaseInsensitive]);
    // MyDbf.AddIndex('formula', 'Formula', [ixCaseInsensitive]);
    MyDbf.Close;
  finally
    MyDbf.Free;
  end;

end;

procedure TForm1.Button6Click(Sender: TObject);
var
  MyDbf: TDbf;
  i:     integer;
  selected_item: integer;
begin

  if ComboBox1.Text = 'انتخاب فرمول از پایگاه' then
  begin
    ShowMessage(UIText('فرمول موردنظر برای حذف را از فهرست انتخاب کنید.', 'Select the formula to delete from the list.')) ;
    Exit;
  end;

  if ComboBox1.Items.Count = 0 then
    Exit;

  MyDbf := TDbf.Create(nil);
  MyDbf.FilePathFull := '';
  MyDbf.TableName := formulations_db;
  MyDbf.Open;
  MyDbf.Active := True;


  MyDbf.Filter := 'Name=' + QuotedStr(ComboBox1.Items[ComboBox1.ItemIndex]);

  MyDbf.Filtered := True;       // This selects the filtered set
  MyDbf.First;                  // moves the the first filtered data
  ComboBox1.Items.Delete(ComboBox1.ItemIndex);
  MyDbf.Delete;

  MyDbf.Close;

  MyDbf.Free;

  if ComboBox1.Items.Count = 0 then

  begin

    ComboBox1.Text  := 'انتخاب فرمول از پایگاه';
    Button6.Enabled := False;

  end;

end;

procedure TForm1.Button7Click(Sender: TObject);
var
  MyDbf: TDbf;
  i:     integer;
  j:     integer;
begin

  Form5.ComboBox4.Items.Clear;

  MyDbf := TDbf.Create(nil);
  MyDbf.FilePathFull := '';
  MyDbf.TableName := substances_db;
  MyDbf.Open;
  MyDbf.Active := True;

  MyDbf.First;                  // moves to the first data

  while not MyDbf.EOF do
  begin
    Form5.ComboBox4.Items.Add(MyDbf.FieldByName('Name').AsString);
    MyDbf.Next;                                     // use .next here NOT .findnext!
  end;

  MyDbf.Close;

  Form5.ComboBox4.Sorted := true ;
  hb_commercialnutrient.Form5.Visible := True;
end;

procedure TForm1.Button8Click(Sender: TObject);
begin

  hb_waterquality.Form6.Visible := True;

  hb_waterquality.Form6.UpdateComboBox;

  if hb_waterquality.Form6.ComboBox1.Items.Count = 0 then

  begin

    hb_waterquality.Form6.ComboBox1.Text  := 'انتخاب نمونهٔ آب از پایگاه';
    hb_waterquality.Form6.Button2.Enabled := False;

  end;

end;

procedure TForm1.Button9Click(Sender: TObject);
begin
  hb_insprecision.Form7.Show;
end;

procedure TForm1.Button21Click(Sender: TObject);
begin
  hb_tissue_analysis.Form16.UpdateTissueList;
  hb_tissue_analysis.Form16.Visible := True;
end;

procedure TForm1.CheckBox1Change(Sender: TObject);
begin

  if CheckBox1.Checked then
  begin

    Button3.Enabled := True;
    Button5.Enabled := True;

  end;

  if CheckBox1.Checked = False then
  begin

    Button3.Enabled := False;
    Button5.Enabled := False;

  end;

end;

procedure TForm1.setinivalues ;
var
  update_ini : TStringList ;
  answer : array of string ;
begin

  SetLength(answer, 3) ;

  if CheckBox3.Checked then
  answer[1] := 'POPUP = 1'
  else
  answer[1] := 'POPUP = 0' ;

  if CheckBox5.Checked then
  answer[2] := 'SMALLWINDOW = 1'
  else
  answer[2] := 'SMALLWINDOW = 0' ;

  update_ini :=  TStringList.Create;

  update_ini.Add(answer[0]) ;

  update_ini.Add(answer[1]) ;

  update_ini.Add(answer[2]) ;

  update_ini.SaveToFile('update.ini');

  update_ini.Free ;

end;

procedure TForm1.CheckBox3Change(Sender: TObject);
begin

  setinivalues;


end;


procedure TForm1.CheckBox4Change(Sender: TObject);
begin

  setinivalues ;

end;

procedure TForm1.CheckBox5Change(Sender: TObject);
begin

  setinivalues ;

end;

procedure TForm1.ComboBox1Change(Sender: TObject);
begin

end;


procedure TForm1.ComboBox1Select(Sender: TObject);
var
  i:     integer;
  selected_item: integer;
  MyDbf: TDbf;
  Units : string ;
begin

  MyDbf := TDbf.Create(nil);
  MyDbf.FilePathFull := '';
  MyDbf.TableName := formulations_db;
  MyDbf.Open;
  MyDbf.Active := True;

  MyDbf.Filter := 'Name=' + QuotedStr(ComboBox1.Items[ComboBox1.ItemIndex]);

  MyDbf.Filtered := True;       // This selects the filtered set
  MyDbf.First;                  // moves the the first filtered data

  Units := MyDbf.FieldByName('Units').AsString ;

  if Units = 'ppm' then
  RadioButton10.Checked := true ;

  if Units = 'M' then
  RadioButton11.Checked := true ;

  if Units = 'mM' then
  RadioButton12.Checked := true ;

  if Units = 'mN' then
  RadioButton13.Checked := true ;

  Edit19.Text := MyDbf.FieldByName('Name').AsString;
  Edit1.Text  := MyDbf.FieldByName('N (NO3-)').AsString;
  Edit2.Text := MyDbf.FieldByName('N (NH4+)').AsString;
  Edit3.Text  := MyDbf.FieldByName('P').AsString;
  Edit4.Text  := MyDbf.FieldByName('K').AsString;
  Edit5.Text  := MyDbf.FieldByName('Mg').AsString;
  Edit6.Text  := MyDbf.FieldByName('Ca').AsString;
  Edit7.Text  := MyDbf.FieldByName('S').AsString;
  Edit8.Text  := MyDbf.FieldByName('Fe').AsString;
  Edit9.Text := MyDbf.FieldByName('Mn').AsString;
  Edit10.Text  := MyDbf.FieldByName('Zn').AsString;
  Edit11.Text  := MyDbf.FieldByName('B').AsString;
  Edit12.Text := MyDbf.FieldByName('Cu').AsString;
  Edit13.Text := MyDbf.FieldByName('Si').AsString;
  Edit14.Text := MyDbf.FieldByName('Mo').AsString;
  Edit15.Text := MyDbf.FieldByName('Na').AsString;
  Edit16.Text := MyDbf.FieldByName('Cl').AsString;

  MyDbf.Close;

  MyDbf.Free;

  Button6.Enabled := True;

end;

procedure TForm1.ComboBox3Change(Sender: TObject);
begin

end;

procedure TForm1.FormClose(Sender: TObject; var CloseAction: TCloseAction);
var
    Sett : TIniFile;
    j: integer;
begin
    //save program variable states on exit
    Sett := TIniFile.Create(IniFile);
    for j := 1 to 19 do Sett.WriteString('Main', 'Form1.Edit' + IntToStr(j), (FindComponent('Edit' + IntToStr(j)) as TEdit).Text);
    for j := 1 to 16 do Sett.WriteString('Main', 'Form1.RLabel' + IntToStr(j), (FindComponent('RLabel' + IntToStr(j)) as TLabel).Caption);
    for j := 1 to 34 do Sett.WriteString('Main', 'Form1.Label' + IntToStr(j), (FindComponent('Label' + IntToStr(j)) as TLabel).Caption);
    for j := 1 to 15 do Sett.WriteBool('Main', 'Form1.RadioButton' + IntToStr(j), (FindComponent('RadioButton' + IntToStr(j)) as TRadioButton).Checked);

    Sett.WriteString('Main', 'version', VERSION);
    Sett.WriteString('Main', 'prev_conc', prev_conc);
    Sett.WriteString('Main', 'Form1.Label20', Label20.Caption);
    Sett.WriteString('Main', 'Form1.Label18', Label18.Caption);
    Sett.WriteString('Main', 'Form1.Panel6', Panel6.Caption);
    Sett.WriteBool('Main', 'Form1.Checkbox3', Checkbox3.Checked);
    Sett.WriteBool('Main', 'Form1.Checkbox5', Checkbox5.Checked);
    Sett.WriteInteger('Main', 'Form1.ComboBox3', ComboBox3.ItemIndex);
    Sett.WriteBool('Main', 'Form2.CheckBox1', hb_load_salts.Form2.Checkbox1.checked);

    hb_comparison.Form15.StringGrid1.SavetoCSVFile('hb_comparison.csv');
    hb_stockanalysis.Form8.StringGrid1.SavetoCSVFile('hb_stockanalysis.csv');
    hb_persubstance.Form9.StringGrid1.SavetoCSVFile('hb_persubstance.csv');
    hb_ratios.Form14.StringGrid1.SavetoCSVFile('hb_ratios.csv');
    StringGrid1.SavetoCSVFile('hb_ppm_results.csv');
    StringGrid2.SavetoCSVFile('hb_results.csv');

    if hb_comparison.Form15.StringGrid1.ColCount = 1 then  DeleteFile('hb_comparison.csv');
    Sett.Free;
end;

procedure TForm1.LoadValues;
var
    Sett : TIniFile;
    j: integer;
begin
    //load program variables
    Sett := TIniFile.Create(IniFile);

    // if the setting files are from an old version ignore them and stop loading
    if Sett.ReadString('Main', 'version', '-1') <> VERSION then exit;

    for j := 1 to 19 do (FindComponent('Edit' + IntToStr(j)) as TEdit).Text := Sett.ReadString('Main', 'Form1.Edit' + IntToStr(j), (FindComponent('Edit' + IntToStr(j)) as TEdit).Text);
    for j := 1 to 16 do (FindComponent('RLabel' + IntToStr(j)) as TLabel).Caption := Sett.ReadString('Main', 'Form1.RLabel' + IntToStr(j), '0');
    for j := 1 to 34 do (FindComponent('Label' + IntToStr(j)) as TLabel).Caption := Sett.ReadString('Main', 'Form1.Label' + IntToStr(j), (FindComponent('Label' + IntToStr(j)) as TLabel).Caption);

    prev_conc := Sett.ReadString('Main', 'prev_conc', prev_conc);
    for j := 1 to 15 do (FindComponent('RadioButton' + IntToStr(j)) as TRadioButton).Checked := Sett.ReadBool('Main', 'Form1.RadioButton' + IntToStr(j), (FindComponent('RadioButton' + IntToStr(j)) as TRadioButton).Checked);

    Label20.Caption := Sett.ReadString('Main', 'Form1.Label20', Label20.Caption);
    Label18.Caption := Sett.ReadString('Main', 'Form1.Label18', Label18.Caption);
    Panel6.Caption := Sett.ReadString('Main', 'Form1.Panel6', Panel6.Caption);
    Checkbox3.Checked := Sett.ReadBool('Main', 'Form1.Checkbox3', Checkbox3.Checked);
    Checkbox5.Checked := Sett.ReadBool('Main', 'Form1.Checkbox5', Checkbox3.Checked);
    ComboBox3.ItemIndex := Sett.ReadInteger('Main', 'Form1.ComboBox3', ComboBox3.ItemIndex);
    hb_load_salts.Form2.Checkbox1.checked := Sett.ReadBool('Main', 'Form2.CheckBox1', hb_load_salts.Form2.Checkbox1.checked);

    if FileExists('hb_comparison.csv') then hb_comparison.Form15.StringGrid1.LoadFromCSVFile('hb_comparison.csv');
    if FileExists('hb_stockanalysis.csv') then hb_stockanalysis.Form8.StringGrid1.LoadFromCSVFile('hb_stockanalysis.csv');
    if FileExists('hb_persubstance.csv') then hb_persubstance.Form9.StringGrid1.LoadFromCSVFile('hb_persubstance.csv');
    if FileExists('hb_ratios.csv') then hb_ratios.Form14.StringGrid1.LoadFromCSVFile('hb_ratios.csv');
    if FileExists('hb_ppm_results.csv') then StringGrid1.LoadFromCSVFile('hb_ppm_results.csv');
    if FileExists('hb_results.csv') then StringGrid2.LoadFromCSVFile('hb_results.csv');
    Sett.Free;
end;

{$I agriness_guide.inc}
{$I agriness_guide_en.inc}

procedure TForm1.GuideHomeClick(Sender:TObject);
begin
 if VisualShell<>nil then PageControl1.ActivePage:=VisualShell.HomeTab;
end;

procedure TForm1.GuideOverviewClick(Sender:TObject);
begin
 GuideDashboardMode:=True;
 GuideNavigation.ItemIndex:=0;
 GuideSelectionChange(GuideNavigation,False);
end;

procedure TForm1.GuideIconClick(Sender:TObject);
begin
 if not (Sender is TImage) then Exit;
 GuideDashboardMode:=False;
 GuideNavigation.ItemIndex:=TImage(Sender).Tag;
 GuideSelectionChange(GuideNavigation,True);
end;

procedure TForm1.GuideChapterClick(Sender:TObject);
begin
 if not (Sender is TButton) then Exit;
 GuideDashboardMode:=False;
 GuideNavigation.ItemIndex:=TButton(Sender).Tag;
 GuideSelectionChange(GuideNavigation,True);
end;

procedure TForm1.LayoutGuideDashboard(Sender:TObject);
var W,H,I,BW,HeroH,IntroH,QuickH,FooterTop,IconSize:Integer;
begin
 if (GuideDashboard=nil) or (GuideTip=nil) then Exit;
 W:=Max(1,GuideDashboard.ClientWidth-24);
 H:=Max(1,GuideDashboard.ClientHeight-24);
 HeroH:=Min(130,H div 4);
 IntroH:=Min(100,H div 4);
 FooterTop:=Max(0,H-36);
 QuickH:=Max(1,FooterTop-HeroH-IntroH-20);
 GuideBanner.SetBounds(12,8,W div 4,HeroH);
 GuideBannerTitle.SetBounds(12+W div 4,8,W-W div 4,HeroH*2 div 3);
 GuideBannerSub.SetBounds(12+W div 4,8+HeroH*2 div 3,W-W div 4,HeroH div 3);
 GuideIntroPanel.SetBounds(12,12+HeroH,W,IntroH);
 GuideIntroText.SetBounds(8,28,Max(1,W-16),Max(1,IntroH-30));
 GuideQuickPanel.SetBounds(12,18+HeroH+IntroH,W,QuickH);
 BW:=Max(1,(W-12) div 6);
 IconSize:=Max(0,Min(44,QuickH-74));
 for I:=0 to 5 do begin
   GuideQuickIcons[I].SetBounds(6+(5-I)*BW+(BW-IconSize) div 2,38,IconSize,IconSize);
   GuideQuickButtons[I].SetBounds(6+(5-I)*BW,40+IconSize,Max(1,BW-4),Max(1,Min(40,QuickH-42-IconSize)));
 end;
 GuidePageButton.SetBounds(12,12+FooterTop,Min(190,W div 3),34);
 GuideTip.SetBounds(16+GuidePageButton.Width,12+FooterTop,Max(1,W-GuidePageButton.Width-4),34);
end;

procedure TForm1.BuildGuideDashboard;
const QuickTags:array[0..5] of Integer=(1,6,4,2,3,8);
 QuickIcons:array[0..5] of String=('vector-calculator.png','vector-formula.png','vector-water.png','vector-stock.png','vector-settings.png','vector-growth.png');
var I:Integer; P:TPanel; AssetPath:String;
begin
 GuideHeader.Height:=48;
 GuideHeader.Color:=$00E8F3EB;
 GuideHeader.ParentBackground:=False;
 GuideLogo.Visible:=False;
 GuideHeading.Visible:=False;
 GuideNavigation.Visible:=False;
 GuideChapterPanel:=TPanel.Create(Self);
 GuideChapterPanel.Parent:=TabSheet4;
 GuideChapterPanel.Align:=alRight;
 GuideChapterPanel.Width:=220;
 GuideChapterPanel.BevelOuter:=bvNone;
 GuideChapterPanel.Color:=$00F4F7F3;
 GuideChapterPanel.ParentBackground:=False;
 GuideChapterPanel.ParentColor:=False;
 for I:=8 downto 0 do begin
   GuideChapterButtons[I]:=TButton.Create(Self);
   GuideChapterButtons[I].Parent:=GuideChapterPanel;
   GuideChapterButtons[I].Align:=alTop;
   GuideChapterButtons[I].Height:=36;
   GuideChapterButtons[I].Tag:=I;
   GuideChapterButtons[I].Font.Name:=AGRINEST_UI_FONT_NAME;
   GuideChapterButtons[I].Font.Size:=10;
   GuideChapterButtons[I].OnClick:=@GuideChapterClick;
 end;
 GuideDashboard:=TPanel.Create(Self);
 GuideDashboard.Parent:=TabSheet4;
 GuideDashboard.Align:=alClient;
 GuideDashboard.BevelOuter:=bvNone;
 GuideDashboard.Color:=$00F7FAF9;
 GuideDashboard.ParentBackground:=False;
 GuideDashboard.ParentColor:=False;
 GuideBanner:=TImage.Create(Self);
 GuideBanner.Parent:=GuideDashboard;
 GuideBanner.Stretch:=True; GuideBanner.Proportional:=True; GuideBanner.Center:=True;
 AssetPath:=ExtractFilePath(ParamStr(0))+'assets'+PathDelim+'ui'+PathDelim+'brand-logo.png';
 LoadAgrinestArtwork(GuideBanner.Picture,AssetPath);
 GuideBannerTitle:=TLabel.Create(GuideDashboard); GuideBannerTitle.Parent:=GuideDashboard;
 GuideBannerTitle.AutoSize:=False; GuideBannerTitle.WordWrap:=True;
 GuideBannerTitle.Alignment:=taCenter; GuideBannerTitle.Layout:=tlCenter;
 GuideBannerTitle.Font.Name:=AGRINEST_UI_FONT_NAME; GuideBannerTitle.Font.Size:=19; GuideBannerTitle.Font.Style:=[fsBold];
 GuideBannerSub:=TLabel.Create(GuideDashboard); GuideBannerSub.Parent:=GuideDashboard;
 GuideBannerSub.AutoSize:=False; GuideBannerSub.WordWrap:=True;
 GuideBannerSub.Alignment:=taCenter; GuideBannerSub.Layout:=tlCenter;
 GuideBannerSub.Font.Name:=AGRINEST_UI_FONT_NAME; GuideBannerSub.Font.Size:=12;
 GuideIntroPanel:=TPanel.Create(Self);
 GuideIntroPanel.Parent:=GuideDashboard;
 GuideIntroPanel.BevelOuter:=bvNone;
 GuideIntroPanel.Color:=$00E8F3EB;
 GuideIntroPanel.ParentBackground:=False; GuideIntroPanel.ParentColor:=False;
 GuideIntroPanel.Font.Name:=AGRINEST_UI_FONT_NAME;
 GuideIntroPanel.Font.Size:=12;
 GuideIntroPanel.Caption:='';
 P:=TPanel.Create(Self); P.Parent:=GuideIntroPanel; P.Align:=alTop; P.Height:=28;
 P.BevelOuter:=bvNone; P.ParentColor:=True; P.Caption:='AGRINEST | Nutrient Studio';
 P.Font.Name:=AGRINEST_UI_FONT_NAME; P.Font.Size:=13; P.Font.Style:=[fsBold];
 GuideIntroText:=TMemo.Create(Self); GuideIntroText.Parent:=GuideIntroPanel;
 GuideIntroText.ReadOnly:=True; GuideIntroText.BorderStyle:=bsNone;
 GuideIntroText.Color:=$00E8F3EB; GuideIntroText.WordWrap:=True;
 GuideIntroText.Font.Name:=AGRINEST_UI_FONT_NAME; GuideIntroText.Font.Size:=11;
 GuideIntroText.ScrollBars:=ssAutoVertical;
 GuideQuickPanel:=TPanel.Create(Self);
 GuideQuickPanel.Parent:=GuideDashboard;
 GuideQuickPanel.BevelOuter:=bvNone;
 GuideQuickPanel.Color:=$00E8F3EB;
 GuideQuickPanel.ParentBackground:=False; GuideQuickPanel.ParentColor:=False;
 P:=TPanel.Create(Self); P.Parent:=GuideQuickPanel; P.Align:=alTop; P.Height:=38;
 P.BevelOuter:=bvNone; P.ParentColor:=True; P.Caption:='راهنمای سریع بخش‌ها';
 P.Font.Name:=AGRINEST_UI_FONT_NAME; P.Font.Size:=13; P.Font.Style:=[fsBold];
 GuideQuickTitle:=P;
 for I:=0 to 5 do begin
   GuideQuickButtons[I]:=TButton.Create(Self);
   GuideQuickButtons[I].Parent:=GuideQuickPanel;
   GuideQuickButtons[I].Tag:=QuickTags[I];
   GuideQuickButtons[I].Font.Name:=AGRINEST_UI_FONT_NAME;
   GuideQuickButtons[I].OnClick:=@GuideChapterClick;
   GuideQuickIcons[I]:=TImage.Create(Self); GuideQuickIcons[I].Parent:=GuideQuickPanel;
   GuideQuickIcons[I].Stretch:=True; GuideQuickIcons[I].Proportional:=True;
   GuideQuickIcons[I].Tag:=QuickTags[I]; GuideQuickIcons[I].OnClick:=@GuideIconClick;
   AssetPath:=ExtractFilePath(ParamStr(0))+'assets'+PathDelim+'ui'+PathDelim+QuickIcons[I];
   LoadAgrinestArtwork(GuideQuickIcons[I].Picture,AssetPath);
 end;
 GuidePageButton:=TButton.Create(Self); GuidePageButton.Parent:=GuideDashboard;
 GuidePageButton.Tag:=0; GuidePageButton.OnClick:=@GuideChapterClick;
 GuideTip:=TPanel.Create(Self); GuideTip.Parent:=GuideDashboard;
 GuideTip.BevelOuter:=bvNone; GuideTip.Color:=$00E8F3EB;
 GuideTip.ParentBackground:=False; GuideTip.ParentColor:=False;
 GuideTip.Font.Name:=AGRINEST_UI_FONT_NAME; GuideTip.Font.Size:=10;
 GuideDashboard.OnResize:=@LayoutGuideDashboard;
 GuideDashboardMode:=True;
 LayoutGuideDashboard(GuideDashboard);
end;

procedure TForm1.GuideViewClick(Sender: TObject);
begin
 GuideShowText:=not GuideShowText;
 GuideVisualResize(Sender);
end;

procedure TForm1.GuideVisualResize(Sender: TObject);
var W,H,BarH:Integer; HasImage:Boolean;
begin
 if (GuideVisualScroll=nil) or (GuideVisualImage=nil) or (GuideViewButton=nil) then Exit;
 W:=Max(0,GuideVisualScroll.ClientWidth-16);
 H:=Max(0,GuideVisualScroll.ClientHeight-16);
 HasImage:=IsPersianUI and (GuideVisualImage.Picture.Graphic<>nil);
 GuideViewButton.Visible:=HasImage;
 BarH:=0;
 if HasImage then begin
   BarH:=Min(40,H);
   GuideViewButton.SetBounds(8+(W-Min(170,W)) div 2,8+H-BarH,Min(170,W),Max(0,BarH-4));
   if GuideShowText then GuideViewButton.Caption:='نمایش تصویر فصل'
   else GuideViewButton.Caption:='مطالعه متن فصل';
 end;
 GuideVisualImage.Visible:=HasImage and not GuideShowText;
 GuideMemo.Visible:=not GuideVisualImage.Visible;
 GuideVisualImage.SetBounds(8,8,W,Max(0,H-BarH));
 GuideMemo.SetBounds(8,8,W,Max(0,H-BarH));
end;

procedure TForm1.UpdateGuideVisual(const PageIndex: Integer);
var ImagePath:String;
begin
 if (GuideVisualImage=nil) or (PageIndex<0) or (PageIndex>=9) then Exit;
 ImagePath:=ExtractFilePath(ParamStr(0))+'assets'+PathDelim+'guide'+PathDelim+'fa'+PathDelim+
   'H'+IntToStr(PageIndex+1)+'.jpg';
 GuideShowText:=False;
 GuideVisualImage.Picture.Clear;
 GuideVisualImage.Visible:=IsPersianUI and (FileExists(ImagePath) or FileExists(ChangeFileExt(ImagePath,'.webp')));
 if GuideVisualImage.Visible then LoadAgrinestArtwork(GuideVisualImage.Picture,ImagePath);
 GuideVisualResize(GuideVisualScroll);
 GuideVisualScroll.VertScrollBar.Position:=0;
end;

procedure TForm1.GuideSelectionChange(Sender:TObject; User:Boolean);
var Index,I:Integer;
begin
 Index:=GuideNavigation.ItemIndex;
 if (Index<0) or (Index>=9) then Exit;
 if IsPersianUI then begin
   GuideHeading.Caption:=GuideTitles[Index];
   GuideMemo.Text:='‏'+StringReplace(GuideBodies[Index],LineEnding+LineEnding,
      LineEnding+LineEnding+'‏',[rfReplaceAll]);
 end else begin
   GuideHeading.Caption:=GuideTitlesEn[Index];
   GuideMemo.Text:=GuideBodiesEn[Index];
 end;
 if GuideDashboard<>nil then begin
   for I:=0 to 8 do begin
     if IsPersianUI then GuideChapterButtons[I].Caption:=IntToStr(I+1)+'. '+GuideTitles[I]
     else GuideChapterButtons[I].Caption:=IntToStr(I+1)+'. '+GuideTitlesEn[I];
     GuideChapterButtons[I].Font.Style:=[];
     if I=Index then GuideChapterButtons[I].Font.Style:=[fsBold];
   end;
   for I:=0 to 5 do
     if IsPersianUI then GuideQuickButtons[I].Caption:=GuideTitles[GuideQuickButtons[I].Tag]
     else GuideQuickButtons[I].Caption:=GuideTitlesEn[GuideQuickButtons[I].Tag];
   if IsPersianUI then begin
     GuideIntroText.BiDiMode:=bdRightToLeft; GuideIntroText.Alignment:=taRightJustify;
     GuideIntroText.Text:='اگرینست، ابزار محاسبه محلول غذایی، انتخاب مواد، غلظت هدف، کیفیت آب و تهیه محلول‌های مادر A و B است. برای مطالعه راهنمای هر بخش، فصل مربوط را از فهرست سمت راست انتخاب کنید.';
     GuideBannerTitle.Caption:='راهنمای استفاده از اگرینست';
     GuideBannerSub.Caption:='راهنمای کامل محاسبه و تهیه محلول غذایی';
     GuideQuickTitle.Caption:='راهنمای سریع بخش‌ها';
     GuideTip.Caption:='برای مطالعه کامل، یکی از ۹ فصل را انتخاب کنید.';
     GuidePageButton.Caption:='مطالعه فصل اول';
   end else begin
     GuideIntroText.BiDiMode:=bdLeftToRight; GuideIntroText.Alignment:=taLeftJustify;
     GuideIntroText.Text:='Agrinest helps calculate nutrient solutions, select substances, specify target concentrations and prepare A+B stock solutions. Select a chapter to read the guide.';
     GuideBannerTitle.Caption:='Agrinest user guide'; GuideBannerSub.Caption:='Nutrient solution preparation';
     GuideQuickTitle.Caption:='Quick guide'; GuideTip.Caption:='Select one of the nine chapters.';
     GuidePageButton.Caption:='Read chapter one';
   end;
   GuideDashboard.Visible:=GuideDashboardMode;
   GuideVisualScroll.Visible:=not GuideDashboardMode;
   if GuideDashboardMode then GuideDashboard.BringToFront
   else GuideVisualScroll.BringToFront;
 end;
 if GuidePrevButton<>nil then begin
   if GuidePageCounter<>nil then GuidePageCounter.Caption:=IntToStr(Index+1)+' / 9';
   GuidePrevButton.Enabled:=not GuideDashboardMode and (Index>0);
   GuideNextButton.Enabled:=not GuideDashboardMode and (Index<8);
   if IsPersianUI then begin
     GuidePrevButton.Caption:='قبلی'; GuideNextButton.Caption:='بعدی';
     GuideHomeButton.Caption:='صفحه اصلی';
   end else begin
     GuidePrevButton.Caption:='Previous'; GuideNextButton.Caption:='Next';
     GuideHomeButton.Caption:='Home';
   end;
 end;
 GuideMemo.SelStart:=0;
 if not GuideDashboardMode then UpdateGuideVisual(Index);
end;

procedure TForm1.PaintAboutBackdrop;
var B:TBitmap; W,H,I:Integer;
begin
 if AboutBackdrop=nil then Exit;
 W:=Max(1,AboutRoot.ClientWidth); H:=Max(1,AboutRoot.ClientHeight);
 B:=TBitmap.Create;
 try
   B.SetSize(W,H);
   with B.Canvas do begin
     Brush.Color:=$00F7FAF4; FillRect(Rect(0,0,W,H));
     Pen.Style:=psClear;
     Brush.Color:=$00E3F1D9; Ellipse(-W div 3,-H div 2,W div 2,H div 3);
     Brush.Color:=$006E9B36; Ellipse(-W div 3,-H div 2,W div 4,H div 7);
     Brush.Color:=$003D7020; Ellipse(-W div 4,-H div 2,W div 7,H div 10);
     Brush.Color:=$00E3F1D9; Ellipse(W*2 div 3,H*2 div 3,W+W div 3,H+H div 2);
     Brush.Color:=$006E9B36; Ellipse(W*4 div 5,H*4 div 5,W+W div 3,H+H div 2);
     Brush.Color:=$003D7020; Ellipse(W*9 div 10,H*9 div 10,W+W div 3,H+H div 2);
     Brush.Style:=bsClear; Pen.Style:=psSolid; Pen.Color:=$00D6E7C7;
     for I:=0 to 5 do
       Arc(W*3 div 4+I*12,0,W+180+I*12,H div 3, W*3 div 4+I*12,0,W+120,H div 4);
   end;
   AboutBackdrop.Picture.Assign(B);
 finally B.Free end;
end;

procedure TForm1.LayoutAboutDashboard(Sender:TObject);
var W,H,CW,CH,X,Y,I,CardW:Integer; S:Double;
  function PX(N:Integer):Integer;
  begin Result:=Round(N*S); end;
begin
 if AboutRoot=nil then Exit;
 if AboutContent=nil then Exit;
 W:=Max(1,AboutRoot.ClientWidth); H:=Max(1,AboutRoot.ClientHeight);
 S:=Min(1.25,Min(Max(1,W-24)/1360.0,Max(1,H-20)/650.0));
 CW:=PX(1080); CH:=PX(650); X:=(W-PX(1360)) div 2+PX(270); Y:=(H-CH) div 2;
 AboutPlant.SetBounds(Max(0,X-PX(270)),Y,PX(260),CH);
 AboutContent.SetBounds(X,Y,CW,CH);
 AboutLogo.SetBounds(PX(310),PX(12),PX(460),PX(105));
 AboutSubtitle.SetBounds(PX(100),PX(119),PX(880),PX(35));
 AboutTitleBand.SetBounds(PX(330),PX(164),PX(420),PX(47));
 AboutTitle.SetBounds(0,0,AboutTitleBand.ClientWidth,AboutTitleBand.ClientHeight);
 AboutIntro.SetBounds(PX(36),PX(220),PX(1008),PX(112));
 AboutCopy.SetBounds(PX(14),PX(8),PX(980),PX(96));
 AboutSoftware.SetBounds(PX(36),PX(341),PX(1008),PX(92));
 AboutSoftwareCopy.SetBounds(PX(14),PX(8),PX(980),PX(76));
 CardW:=PX(240);
 for I:=0 to 3 do begin
   AboutFeatureCards[I].SetBounds(PX(36+I*256),PX(445),CardW,PX(96));
   AboutFeatureIcons[I].SetBounds((CardW-PX(36)) div 2,PX(6),PX(36),PX(36));
   AboutFeatureText[I].SetBounds(PX(5),PX(45),CardW-PX(10),PX(44));
   AboutFeatureText[I].Font.Size:=Max(9,PX(11));
 end;
 WebsiteButton.SetBounds(PX(310),PX(552),PX(460),PX(47));
 AboutFooter.SetBounds(PX(30),PX(606),PX(1020),PX(32));
 AboutTitle.Font.Size:=Max(10,PX(19)); AboutSubtitle.Font.Size:=Max(9,PX(17));
 AboutCopy.Font.Size:=Max(9,PX(13)); AboutSoftwareCopy.Font.Size:=Max(9,PX(12));
 WebsiteButton.Font.Size:=Max(10,PX(17)); AboutFooter.Font.Size:=Max(9,PX(10));
 PaintAboutBackdrop;
end;

procedure TForm1.ApplyAboutLanguage;
const
 FA:array[0..3] of String=('مشاوره تخصصی کشت و تغذیه','فروش نهاده‌ها و کودها','آموزش و منابع علمی','ابزارهای کشاورزی مدرن');
 EN:array[0..3] of String=('Crop & nutrition advice','Agricultural supplies','Education & resources','Modern agricultural tools');
var I:Integer;
begin
 if AboutRoot=nil then Exit;
 if IsPersianUI then begin
   AboutTitle.Caption:='درباره اگرینست';
   AboutCopy.BiDiMode:=bdRightToLeft; AboutCopy.Alignment:=taCenter;
   AboutCopy.Caption:='اگرینست مجموعه‌ای تخصصی در حوزه کشاورزی نوین و تغذیه گیاه است که با هدف ارائه ابزارهای علمی، خدمات مشاوره‌ای و محصولات مورد نیاز کشاورزان و گلخانه‌داران فعالیت می‌کند. هدف ما کمک به تصمیم‌گیری دقیق‌تر، استفاده بهینه از نهاده‌ها و مدیریت حرفه‌ای تغذیه گیاه است.';
   AboutSoftwareCopy.BiDiMode:=bdRightToLeft; AboutSoftwareCopy.Alignment:=taCenter;
   AboutSoftwareCopy.Caption:='استودیو تغذیه گیاه اگرینست (Nutrient Studio)، ابزاری برای محاسبه و تهیه محلول‌های غذایی، بررسی ترکیب کودها و طراحی محلول‌های مادر A و B است. توسعه این نرم‌افزار بر پایه محاسبه‌گر متن‌باز HydroBuddy انجام شده است.';
   AboutFooter.Caption:='وب‌سایت رسمی اگرینست | فروش، مشاوره و آموزش تخصصی کشاورزی';
   for I:=0 to 3 do AboutFeatureText[I].Caption:=FA[I];
 end else begin
   AboutTitle.Caption:='About Agrinest';
   AboutCopy.BiDiMode:=bdLeftToRight; AboutCopy.Alignment:=taCenter;
   AboutCopy.Caption:='Agrinest focuses on modern agriculture and plant nutrition, providing scientific tools, advisory services and agricultural supplies for growers and greenhouse professionals. Our aim is to support informed decisions, efficient input use and professional nutrient management.';
   AboutSoftwareCopy.BiDiMode:=bdLeftToRight; AboutSoftwareCopy.Alignment:=taCenter;
   AboutSoftwareCopy.Caption:='Agrinest Nutrient Studio supports nutrient solution calculations, fertilizer composition review and A+B stock solution preparation. It is developed on the open-source HydroBuddy calculator.';
   AboutFooter.Caption:='Official Agrinest website | Agricultural supplies, advice and education';
   for I:=0 to 3 do AboutFeatureText[I].Caption:=EN[I];
 end;
 AboutSubtitle.Caption:='Nutrient Studio';
 WebsiteButton.Caption:='agrinest.ir';
end;

procedure TForm1.BuildAboutDashboard;
const Icons:array[0..3] of String=('vector-growth.png','vector-fertilizer.png','vector-formula.png','vector-lab.png');
var I:Integer; Path:String;
  function PanelOf(Parent:TWinControl; BG:TColor):TPanel;
  begin
    Result:=TPanel.Create(Self); Result.Parent:=Parent; Result.BevelOuter:=bvNone;
    Result.ParentBackground:=False; Result.ParentColor:=False; Result.Color:=BG;
    Result.ParentFont:=False; Result.Font.Name:=AGRINEST_UI_FONT_NAME;
    Result.Font.Color:=$00372412;
  end;
  function LabelOf(Parent:TWinControl; const AName:String):TLabel;
  begin
    // Owned by the about root rather than the form: legacy caption localization
    // cannot overwrite runtime bilingual labels with the empty unnamed caption.
    Result:=TLabel.Create(AboutRoot); Result.Name:=AName; Result.Parent:=Parent;
    Result.AutoSize:=False; Result.WordWrap:=True; Result.Transparent:=True;
    Result.Alignment:=taCenter; Result.Layout:=tlCenter;
    Result.ParentFont:=False; Result.ParentBiDiMode:=False;
    Result.Font.Name:=AGRINEST_UI_FONT_NAME; Result.Font.Color:=$00372412;
  end;
begin
 // Preserve streamed controls and handlers; only replace their visible presentation.
 View3.Visible:=False;
 AboutRoot:=PanelOf(TabSheet3,$00F7FAF4); AboutRoot.Align:=alClient;
 AboutBackdrop:=TImage.Create(Self); AboutBackdrop.Parent:=AboutRoot;
 AboutBackdrop.Align:=alClient; AboutBackdrop.Stretch:=True;
 AboutPlant:=TImage.Create(AboutRoot); AboutPlant.Parent:=AboutRoot;
 AboutPlant.Stretch:=True; AboutPlant.Proportional:=True; AboutPlant.Center:=True;
 Path:=ExtractFilePath(ParamStr(0))+'assets'+PathDelim+'ui'+PathDelim+'about-plant.jpg';
 if not FileExists(Path) then Path:=ExtractFilePath(ParamStr(0))+'assets'+PathDelim+'ui'+PathDelim+'home-about-photo.jpg';
 LoadAgrinestArtwork(AboutPlant.Picture,Path);
 AboutContent:=PanelOf(AboutRoot,$00F7FAF4);
 AboutLogo.Parent:=AboutContent; AboutLogo.Stretch:=True; AboutLogo.Proportional:=True;
 AboutLogo.Center:=True; AboutLogo.Visible:=True;
 AboutSubtitle:=LabelOf(AboutContent,'AboutSubtitleText');
 AboutSubtitle.Font.Style:=[fsBold];
 AboutTitleBand:=PanelOf(AboutContent,$003D7020);
 AboutTitle:=LabelOf(AboutTitleBand,'AboutTitleText');
 AboutTitle.Font.Color:=clWhite; AboutTitle.Font.Style:=[fsBold];
 AboutIntro:=PanelOf(AboutContent,$00F7FAF4);
 AboutCopy:=LabelOf(AboutIntro,'AboutIntroText');
 AboutSoftware:=PanelOf(AboutContent,$00E8F3EB);
 AboutSoftwareCopy:=LabelOf(AboutSoftware,'AboutSoftwareText');
 for I:=0 to 3 do begin
   AboutFeatureCards[I]:=PanelOf(AboutContent,$00E8F3EB);
   AboutFeatureIcons[I]:=TImage.Create(Self); AboutFeatureIcons[I].Parent:=AboutFeatureCards[I];
   AboutFeatureIcons[I].Stretch:=True; AboutFeatureIcons[I].Proportional:=True;
   Path:=ExtractFilePath(ParamStr(0))+'assets'+PathDelim+'ui'+PathDelim+Icons[I];
   LoadAgrinestArtwork(AboutFeatureIcons[I].Picture,Path);
   AboutFeatureText[I]:=LabelOf(AboutFeatureCards[I],'AboutFeatureText'+IntToStr(I));
   AboutFeatureText[I].Font.Style:=[fsBold];
 end;
 WebsiteButton.Parent:=AboutContent; WebsiteButton.Visible:=True;
 WebsiteButton.Font.Name:=AGRINEST_UI_FONT_NAME; WebsiteButton.Font.Style:=[fsBold];
 WebsiteButton.OnClick:=@WebsiteButtonClick;
 AboutFooter:=LabelOf(AboutContent,'AboutFooterText');
 AboutRoot.OnResize:=@LayoutAboutDashboard;
 ApplyAboutLanguage;
 LayoutAboutDashboard(AboutRoot);
end;

procedure TForm1.WebsiteButtonClick(Sender: TObject);
begin
  OpenURL('https://agrinest.ir');
end;

procedure TForm1.DashboardResize(Sender: TObject);
begin
  if DashboardCard=nil then Exit;
  DashboardCard.SetBounds(Max(8,(DashboardTab.ClientWidth-740) div 2),
    Max(20,(DashboardTab.ClientHeight-395) div 2),
    Min(740,Max(200,DashboardTab.ClientWidth-16)),395);
  DashboardLogo.SetBounds(Max(10,(DashboardCard.ClientWidth-400) div 2),24,400,100);
  DashboardTitle.SetBounds(20,135,DashboardCard.ClientWidth-40,46);
  DashboardSubTitle.SetBounds(20,188,DashboardCard.ClientWidth-40,64);
  DashboardStart.SetBounds(Max(15,(DashboardCard.ClientWidth-360) div 2),275,360,42);
  DashboardGuide.SetBounds(Max(15,(DashboardCard.ClientWidth-220) div 2),329,220,36);
end;
procedure TForm1.DashboardStartClick(Sender: TObject);
begin PageControl1.ActivePage:=TabSheet1; end;
procedure TForm1.DashboardGuideClick(Sender: TObject);
begin PageControl1.ActivePage:=TabSheet4; end;
procedure TForm1.ApplyDashboardLanguage;
begin
  Form1.Caption:='Agrinest Nutrient Studio';
  ProductName.Caption:='AGRINEST | Nutrient Studio';
  if IsPersianUI then begin
    DashboardTab.Caption:='صفحه اصلی';
    TabSheet1.Caption:='محاسبه';
    TabSheet2.Caption:='نتایج';
    TabSheet4.Caption:='راهنما';
    DashboardTitle.Caption:='اگرینست | استودیو تغذیه گیاه';
    DashboardSubTitle.Caption:='طراحی و محاسبه محلول غذایی برای کشت خاکی و هیدروپونیک';
    DashboardStart.Caption:='شروع محاسبه';
    DashboardGuide.Caption:='راهنمای استفاده';
    ProductArea.Caption:='محاسبه و تهیه محلول غذایی';
  end else begin
    DashboardTab.Caption:='Home';
    TabSheet1.Caption:='Calculator';
    TabSheet2.Caption:='Results';
    TabSheet4.Caption:='Help';
    DashboardTitle.Caption:='AGRINEST | Nutrient Studio';
    DashboardSubTitle.Caption:='Nutrient solution design for soil and hydroponics';
    DashboardStart.Caption:='Open calculator';
    DashboardGuide.Caption:='User guide';
    ProductArea.Caption:='Nutrient solution design';
  end;
end;
procedure TForm1.CreateDashboard;
var AssetDir: String;
begin
  AssetDir:=ExtractFilePath(ParamStr(0))+'assets'+PathDelim;
  DashboardTab:=TTabSheet.Create(Self);
  DashboardTab.PageControl:=PageControl1;
  DashboardTab.PageIndex:=0;
  DashboardBackground:=TImage.Create(Self);
  DashboardBackground.Parent:=DashboardTab;
  DashboardBackground.Align:=alClient;
  DashboardBackground.Stretch:=True;
  DashboardBackground.Proportional:=False;
  if FileExists(AssetDir+'hydroponic_background.jpg') then
    DashboardBackground.Picture.LoadFromFile(AssetDir+'hydroponic_background.jpg');
  DashboardCard:=TPanel.Create(Self);
  DashboardCard.Parent:=DashboardTab;
  DashboardCard.Color:=clWhite;
  DashboardCard.ParentColor:=False;
  DashboardCard.BevelOuter:=bvNone;
  DashboardLogo:=TImage.Create(Self);
  DashboardLogo.Parent:=DashboardCard;
  DashboardLogo.Stretch:=True;
  DashboardLogo.Proportional:=True;
  DashboardLogo.Center:=True;
  if FileExists(AssetDir+'agrinest-logo-official.png') then
    DashboardLogo.Picture.LoadFromFile(AssetDir+'agrinest-logo-official.png');
  DashboardTitle:=TLabel.Create(Self);
  DashboardTitle.Parent:=DashboardCard;
  DashboardTitle.Alignment:=taCenter;
  DashboardTitle.Font.Style:=[fsBold];
  DashboardTitle.Font.Size:=20;
  DashboardTitle.Font.Color:=$00305F27;
  DashboardSubTitle:=TLabel.Create(Self);
  DashboardSubTitle.Parent:=DashboardCard;
  DashboardSubTitle.Alignment:=taCenter;
  DashboardSubTitle.Font.Size:=12;
  DashboardSubTitle.WordWrap:=True;
  DashboardStart:=TButton.Create(Self);
  DashboardStart.Parent:=DashboardCard;
  DashboardStart.OnClick:=@DashboardStartClick;
  DashboardGuide:=TButton.Create(Self);
  DashboardGuide.Parent:=DashboardCard;
  DashboardGuide.OnClick:=@DashboardGuideClick;
  DashboardTab.OnResize:=@DashboardResize;
  DashboardResize(DashboardTab);
  ApplyDashboardLanguage;
end;

procedure TForm1.VisualTabChanged(Sender: TObject);
var I,NavCode:Integer; IsCurrentTab: Boolean;
begin
  if VisualShell=nil then Exit;
  VisualShell.RefreshLayout;
  // Settings owns its own header and return button; hide only the shared visual navigation.
  if VisualNavBar<>nil then
    VisualNavBar.Visible:=PageControl1.ActivePage<>VisualShell.SettingsTab;
  if PageControl1.ActivePage=VisualShell.ResultTab then
    VisualShell.RefreshResults;
  for I:=0 to 6 do
    if VisualNavButtons[I]<>nil then begin
      NavCode:=VisualNavButtons[I].Tag;
      IsCurrentTab:=((NavCode=1) and (PageControl1.ActivePage=VisualShell.HomeTab)) or
        ((NavCode=2) and (PageControl1.ActivePage=VisualShell.LaunchTab)) or
        ((NavCode=20) and (PageControl1.ActivePage=TabSheet1)) or
        ((NavCode=4) and (PageControl1.ActivePage=VisualShell.ResultTab)) or
        ((NavCode=6) and (PageControl1.ActivePage=TabSheet4)) or
        ((NavCode=10) and (PageControl1.ActivePage=VisualShell.SettingsTab)) or
        ((NavCode=16) and (PageControl1.ActivePage=TabSheet3));
      if IsCurrentTab then VisualNavButtons[I].Color:=$002D9E24
      else VisualNavButtons[I].Color:=$0043380A;
    end;
end;

procedure TForm1.GuidePrevClick(Sender: TObject);
begin
  if GuideNavigation.ItemIndex > 0 then begin
    GuideNavigation.ItemIndex := GuideNavigation.ItemIndex-1;
    GuideSelectionChange(GuideNavigation,False);
  end;
end;

procedure TForm1.GuideNextClick(Sender: TObject);
begin
  if GuideNavigation.ItemIndex < GuideNavigation.Items.Count-1 then begin
    GuideNavigation.ItemIndex := GuideNavigation.ItemIndex+1;
    GuideSelectionChange(GuideNavigation,False);
  end;
end;

procedure TForm1.VisualNavClick(Sender: TObject);
var NavCode: Integer;
begin
  if not (Sender is TComponent) then Exit;
  NavCode := TComponent(Sender).Tag;
  case NavCode of
    1: PageControl1.ActivePage := VisualShell.HomeTab;
    2: PageControl1.ActivePage := VisualShell.LaunchTab;
    3: PageControl1.ActivePage := TabSheet1;
    4: begin
         VisualShell.RefreshResults;
         PageControl1.ActivePage := VisualShell.ResultTab;
       end;
    5: PageControl1.ActivePage := TabSheet2;
   16: begin PageControl1.ActivePage := TabSheet3; ApplyAboutLanguage; LayoutAboutDashboard(AboutRoot); end;
    6: begin PageControl1.ActivePage := TabSheet4; GuideOverviewClick(Sender); end;
    7: Button1Click(Sender); // Real materials selection form
    8: Button8Click(Sender); // Real water-quality form
   18: hb_insprecision.Form7.Show; // Real instrument-precision form
   20: begin
         PageControl1.ActivePage := TabSheet1;
         if ComboBox1.CanFocus then ComboBox1.SetFocus;
       end;
   10: PageControl1.ActivePage := VisualShell.SettingsTab;
   15: OpenURL('https://agrinest.ir');
   17: VisualShell.RefreshResults;
   60: begin
         LanguageChoice.ItemIndex := TComboBox(Sender).ItemIndex;
         LanguageChoiceChanged(LanguageChoice);
       end;
  201..209: begin
         PageControl1.ActivePage := TabSheet4;
         GuideDashboardMode:=False;
         GuideNavigation.ItemIndex := NavCode-201;
         GuideSelectionChange(GuideNavigation,False);
       end;
  end;
  VisualTabChanged(PageControl1);
end;

procedure TForm1.ApplyVisualNavigationLanguage;
const
  Persian:array[0..6] of String=
    ('صفحه اصلی','فرمول‌ها','محاسبه','نتایج','راهنما','تنظیمات','درباره');
  English:array[0..6] of String=
    ('Home','Formulas','Calculate','Results','Guide','Settings','About');
var I:Integer;
begin
  for I:=0 to 6 do
    if VisualNavCaptions[I]<>nil then begin
      if IsPersianUI then VisualNavCaptions[I].Caption:=Persian[I]
      else VisualNavCaptions[I].Caption:=English[I];
    end;
  if VisualNavTitle<>nil then begin
    if IsPersianUI then VisualNavTitle.Caption:='استودیو تغذیه گیاه'
    else VisualNavTitle.Caption:='Nutrient Studio';
  end;
end;

procedure TForm1.LayoutVisualNavigation(Sender:TObject);
var I, W, LogoW, LangW, LeftEdge, RightEdge, ButtonW, X:Integer;
begin
  if VisualNavBar=nil then Exit;
  W:=VisualNavBar.ClientWidth;
  if W<1190 then LogoW:=128 else LogoW:=190;
  if W<1100 then LangW:=105 else LangW:=132;
  if VisualNavLogo<>nil then
    if W<1530 then VisualNavLogo.SetBounds(12,4,LogoW,34)
    else VisualNavLogo.SetBounds(12,11,LogoW,48);
  LeftEdge:=12+LogoW+9;
  if W>=1530 then LeftEdge:=Max(LeftEdge,420); // Reserve title area.
  RightEdge:=W-LangW-19;
  ButtonW:=Max(58,(RightEdge-LeftEdge-24) div 7);
  for I:=0 to 6 do begin
    if VisualNavButtons[I]<>nil then begin
      X:=RightEdge-(I+1)*ButtonW-I*4;
      VisualNavButtons[I].SetBounds(X,6,ButtonW,59);
      if VisualNavIcons[I]<>nil then
        VisualNavIcons[I].SetBounds((ButtonW-29) div 2,3,29,29);
      if VisualNavCaptions[I]<>nil then
        VisualNavCaptions[I].SetBounds(1,34,ButtonW-2,22);
    end;
  end;
  if LanguageChoice<>nil then
    LanguageChoice.SetBounds(W-LangW-9,19,LangW,32);
  if VisualNavTitle<>nil then begin
    VisualNavTitle.AutoSize:=False;
    VisualNavTitle.Visible:=True;
    VisualNavTitle.Alignment:=taCenter;
    if W<1530 then begin
      VisualNavTitle.Font.Size:=9;
      VisualNavTitle.SetBounds(4,40,LogoW+16,25);
    end else begin
      VisualNavTitle.Font.Size:=14;
      VisualNavTitle.SetBounds(204,20,205,32);
    end;
  end;
end;

procedure TForm1.CreateVisualNavigation;
var I:Integer; LogoPath, IconPath:String;
const
  Actions:array[0..6] of Integer=(1,20,2,4,6,10,16);
  IconNames:array[0..6] of String=
    ('home-nav-home.png','home-nav-formulas.png','home-nav-calculator.png',
     'home-nav-results.png','home-nav-guide.png','home-nav-settings.png','home-nav-about.png');
begin
  // One owner-drawn navigation strip replaces the blank buttons and duplicate native tabs.
  VisualNavBar:=TPanel.Create(Self);
  VisualNavBar.Parent:=Self;
  VisualNavBar.Align:=alTop;
  VisualNavBar.Height:=72;
  VisualNavBar.BevelOuter:=bvNone;
  VisualNavBar.Color:=$00372D06;
  VisualNavBar.ParentColor:=False;

  VisualNavLogo:=TImage.Create(Self);
  VisualNavLogo.Parent:=VisualNavBar;
  VisualNavLogo.SetBounds(14,12,186,49);
  VisualNavLogo.Proportional:=True;
  VisualNavLogo.Stretch:=True;
  VisualNavLogo.Center:=True;
  LogoPath:=ExtractFilePath(ParamStr(0))+'assets'+PathDelim+'ui'+PathDelim+'agrinest-logo-on-dark.png';
  if FileExists(LogoPath) then VisualNavLogo.Picture.LoadFromFile(LogoPath);

  VisualNavTitle:=TLabel.Create(Self);
  VisualNavTitle.Name:='HomeNavigationTitle';
  VisualNavTitle.Parent:=VisualNavBar;
  VisualNavTitle.SetBounds(207,19,215,37);
  VisualNavTitle.Font.Name:=AGRINEST_UI_FONT_NAME;
  VisualNavTitle.Font.Size:=14;
  VisualNavTitle.Font.Style:=[fsBold];
  VisualNavTitle.Font.Color:=clWhite;
  VisualNavTitle.ParentFont:=False;
  VisualNavTitle.Layout:=tlCenter;

  for I:=0 to 6 do begin
    VisualNavButtons[I]:=TPanel.Create(Self);
    VisualNavButtons[I].Parent:=VisualNavBar;
    VisualNavButtons[I].SetBounds(450+I*101,10,96,51);
    VisualNavButtons[I].Tag:=Actions[I];
    VisualNavButtons[I].BevelOuter:=bvNone;
    VisualNavButtons[I].Color:=$0043380A;
    VisualNavButtons[I].ParentColor:=False;
    VisualNavButtons[I].ParentFont:=False;
    VisualNavButtons[I].Font.Name:=AGRINEST_UI_FONT_NAME;
    VisualNavButtons[I].Font.Size:=10;
    VisualNavButtons[I].Font.Style:=[fsBold];
    VisualNavButtons[I].Font.Color:=clWhite;
    VisualNavButtons[I].Cursor:=crHandPoint;
    VisualNavButtons[I].OnClick:=@VisualNavClick;

    VisualNavIcons[I]:=TImage.Create(Self);
    VisualNavIcons[I].Parent:=VisualNavButtons[I];
    VisualNavIcons[I].Tag:=Actions[I];
    VisualNavIcons[I].SetBounds(33,3,29,29);
    VisualNavIcons[I].Proportional:=True;
    VisualNavIcons[I].Stretch:=True;
    VisualNavIcons[I].Center:=True;
    VisualNavIcons[I].Cursor:=crHandPoint;
    VisualNavIcons[I].OnClick:=@VisualNavClick;
    IconPath:=ExtractFilePath(ParamStr(0))+'assets'+PathDelim+
      'ui'+PathDelim+IconNames[I];
    if FileExists(IconPath) then VisualNavIcons[I].Picture.LoadFromFile(IconPath);

    VisualNavCaptions[I]:=TPanel.Create(Self);
    VisualNavCaptions[I].Name:='HomeNavigationCaption'+IntToStr(I);
    VisualNavCaptions[I].Parent:=VisualNavButtons[I];
    VisualNavCaptions[I].AutoSize:=False;
    VisualNavCaptions[I].SetBounds(1,34,94,22);
    VisualNavCaptions[I].Font.Name:=AGRINEST_UI_FONT_NAME;
    VisualNavCaptions[I].Font.Size:=10;
    VisualNavCaptions[I].Font.Color:=clWhite;
    VisualNavCaptions[I].Font.Style:=[fsBold];
    VisualNavCaptions[I].ParentFont:=False;
    VisualNavCaptions[I].Alignment:=taCenter;
    VisualNavCaptions[I].BevelOuter:=bvNone;
    VisualNavCaptions[I].ParentColor:=True;
    VisualNavCaptions[I].Cursor:=crHandPoint;
    VisualNavCaptions[I].Tag:=Actions[I];
    VisualNavCaptions[I].OnClick:=@VisualNavClick;
  end;
  VisualNavButtons[0].Color:=$002D9E24;

  // Preserve the existing real language switcher by moving it into this header.
  LanguageChoice.Parent:=VisualNavBar;
  LanguageChoice.Font.Name:=AGRINEST_UI_FONT_NAME;
  LanguageChoice.Font.Size:=10;
  VisualNavBar.OnResize:=@LayoutVisualNavigation;
  ApplyVisualNavigationLanguage;
  LayoutVisualNavigation(VisualNavBar);

  GuidePrevButton:=TButton.Create(Self);
  GuidePrevButton.Parent:=GuideHeader;
  GuidePrevButton.SetBounds(12,6,86,34);
  GuidePrevButton.Caption:='قبلی';
  GuidePrevButton.OnClick:=@GuidePrevClick;
  GuideNextButton:=TButton.Create(Self);
  GuideNextButton.Parent:=GuideHeader;
  GuideNextButton.SetBounds(104,6,86,34);
  GuideNextButton.Caption:='بعدی';
  GuideNextButton.OnClick:=@GuideNextClick;
  GuideHomeButton:=TButton.Create(Self); GuideHomeButton.Parent:=GuideHeader;
  GuideHomeButton.SetBounds(300,6,100,34); GuideHomeButton.Caption:='صفحه اصلی';
  GuideHomeButton.OnClick:=@GuideHomeClick;
  GuidePageCounter:=TPanel.Create(Self); GuidePageCounter.Parent:=GuideHeader;
  GuidePageCounter.SetBounds(410,6,90,34); GuidePageCounter.BevelOuter:=bvNone;
  GuidePageCounter.ParentColor:=True; GuidePageCounter.Caption:='1 / 9';
  with TButton.Create(Self) do begin
    Parent:=GuideHeader; SetBounds(196,6,98,34); Caption:='فهرست راهنما';
    OnClick:=@GuideOverviewClick;
  end;
  BrandBar.Visible:=False;
  VisualNavBar.BringToFront;
end;

procedure TForm1.LanguageChoiceChanged(Sender: TObject);
var NewLang, SavedVolume, SavedCost, DisplayUnitText: String; ActiveIndex: Integer;
  function SwapDisplay(const Value, FA, EN: String): String;
  begin
    if IsPersianUI then Result:=StringReplace(Value,EN,FA,[rfReplaceAll])
    else Result:=StringReplace(Value,FA,EN,[rfReplaceAll]);
  end;
  function ResultVolumeText(const Value: String): String;
  begin
    Result:=SwapDisplay(Value,'مقادیر محاسبه‌شده برای تهیهٔ ','Calculated quantities to prepare ');
    Result:=SwapDisplay(Result,' از محلول A و ',' of stock A and ');
    Result:=SwapDisplay(Result,' از محلول B. استفاده کنید از ',' of stock B. Use ');
    Result:=SwapDisplay(Result,'mL از هر یک از محلول‌های A و B در هر لیتر محلول نهایی',' mL of each stock A and B per liter of final solution');
    Result:=SwapDisplay(Result,'گالن','gallons');
    Result:=SwapDisplay(Result,'متر مکعب','cubic meters');
    Result:=SwapDisplay(Result,'لیتر','liters');
  end;
begin
  if LanguageChoice.ItemIndex=0 then NewLang:='fa' else NewLang:='en';
  if NewLang=UILanguage then Exit;
  ActiveIndex:=GuideNavigation.ItemIndex;
  SavedVolume:=Label20.Caption;
  SavedCost:=Label18.Caption;
  SetUILanguage(NewLang);
  LocalizeRunningForms;
  Label20.Caption:=ResultVolumeText(SavedVolume);
  Label18.Caption:=SwapDisplay(SavedCost,'هزینهٔ کل: ','Total cost: ');
  if RadioButton11.Checked then DisplayUnitText:='mol/L'
  else if RadioButton12.Checked then DisplayUnitText:='mmol/L'
  else if RadioButton13.Checked then DisplayUnitText:='meq/L'
  else DisplayUnitText:='ppm';
  Label29.Caption:=UIText('غلظت','Concentration')+' ('+DisplayUnitText+')';
  StringGrid1.Cells[1,0]:=UIText('نتیجه','Result')+' ('+DisplayUnitText+')';
  if Assigned(hb_persubstance.Form9) then hb_persubstance.Form9.StringGrid1.Cells[2,0]:=UIText('سهم','Contribution')+' ('+DisplayUnitText+')';
  if Assigned(hb_ratios.Form14) then hb_ratios.Form14.StringGrid1.Cells[1,0]:=UIText('نسبت','Ratio')+' ('+DisplayUnitText+': '+DisplayUnitText+')';
  if RadioButton6.Checked then Label17.Caption:=UIText('حجم محلول مادر','Stock solution volume')
  else Label17.Caption:=UIText('حجم','Volume');
  if RadioButton4.Checked then Button10.Caption:=UIText('ذخیرهٔ وزن‌های محاسبه‌شده','Save calculated weights')
  else Button10.Caption:=UIText('انتقال غلظت‌های محاسبه‌شده به فرمول','Copy calculated concentrations to formula');
  if RadioButton9.Checked then DisplayUnitText:='oz' else DisplayUnitText:='g';
  StringGrid2.Cells[AMOUNT_IDX,0]:=UIText('جرم','Mass')+' ('+DisplayUnitText+')';
  if Assigned(hb_addweight.Form4) then hb_addweight.Form4.Label1.Caption:=UIText('جرم مادهٔ مصرفی','Material mass')+' ('+DisplayUnitText+')';
  GuideNavigation.Items.BeginUpdate;
  try
    GuideNavigation.Items.Clear;
    if IsPersianUI then GuideNavigation.Items.AddStrings(GuideTitles)
    else GuideNavigation.Items.AddStrings(GuideTitlesEn);
    if ActiveIndex<0 then ActiveIndex:=0;
    GuideNavigation.ItemIndex:=Min(ActiveIndex,GuideNavigation.Items.Count-1);
  finally GuideNavigation.Items.EndUpdate; end;
  GuideMemo.ParentBiDiMode:=False;
  if IsPersianUI then begin
    GuideMemo.BiDiMode:=bdRightToLeft;
    GuideMemo.Alignment:=taRightJustify;
  end else begin
    GuideMemo.BiDiMode:=bdLeftToRight;
    GuideMemo.Alignment:=taLeftJustify;
  end;
  GuideSelectionChange(GuideNavigation,False);
  if VisualShell <> nil then VisualShell.ApplyLanguage;
  ApplyVisualNavigationLanguage;
  ApplyAboutLanguage;
  hb_load_salts.Form2.ListBox1.Invalidate;
  hb_load_salts.Form2.ListBox2.Invalidate;
end;

procedure TForm1.FormCreate(Sender: TObject);
var I:Integer;
begin
  // UI-only language switcher; calculating engine and persisted DBF names stay intact.
  LanguageChoice := TComboBox.Create(Self);
  LanguageChoice.Name := 'LanguageChoice';
  LanguageChoice.Parent := BrandBar;
  LanguageChoice.Style := csDropDownList;
  LanguageChoice.Items.Add('فارسی');
  LanguageChoice.Items.Add('English');
  LanguageChoice.SetBounds(Max(240,(BrandBar.ClientWidth-160) div 2),
    Max(2,(BrandBar.ClientHeight-27) div 2), 160, 27);
  if UILanguage = 'fa' then LanguageChoice.ItemIndex := 0
  else LanguageChoice.ItemIndex := 1;
  LanguageChoice.OnChange := @LanguageChoiceChanged;
  // Mount a scrollable chapter illustration *inside* the actual guide tab.
  // The existing text stays accessible beneath the image.
  GuideVisualScroll := TScrollBox.Create(Self);
  GuideVisualScroll.Name := 'GuideVisualScroll';
  GuideVisualScroll.Parent := TabSheet4;
  GuideVisualScroll.Align := alClient;
  GuideVisualScroll.BorderStyle := bsNone;
  GuideVisualScroll.Color := clWhite;
  GuideVisualScroll.ParentColor := False;
  GuideVisualScroll.AutoScroll := False;
  GuideVisualScroll.VertScrollBar.Visible := False;
  GuideVisualScroll.HorzScrollBar.Visible := False;
  GuideVisualScroll.OnResize := @GuideVisualResize;
  GuideVisualImage := TImage.Create(Self);
  GuideVisualImage.Parent := GuideVisualScroll;
  GuideVisualImage.Proportional := True;
  GuideVisualImage.Stretch := True;
  GuideVisualImage.Center := True;
  GuideViewButton:=TButton.Create(Self);
  GuideViewButton.Parent:=GuideVisualScroll;
  GuideViewButton.OnClick:=@GuideViewClick;
  GuideMemo.Align := alNone;
  GuideMemo.Parent := GuideVisualScroll;
  GuideMemo.ScrollBars := ssAutoVertical;
  GuideMemo.Color := clWhite;
  GuideMemo.BorderStyle := bsNone;
  if IsPersianUI then GuideNavigation.Items.AddStrings(GuideTitles)
  else GuideNavigation.Items.AddStrings(GuideTitlesEn);
  GuideNavigation.ItemIndex := 0;
  BuildGuideDashboard;
  GuideSelectionChange(GuideNavigation, False);
  if FileExists(ExtractFilePath(ParamStr(0))+'assets'+PathDelim+'agrinest-logo-official.png') then begin
    GuideLogo.Picture.LoadFromFile(ExtractFilePath(ParamStr(0))+'assets'+PathDelim+'agrinest-logo-official.png');
    AboutLogo.Picture.LoadFromFile(ExtractFilePath(ParamStr(0))+'assets'+PathDelim+'agrinest-logo-official.png');
    CalculatorLogo.Picture.LoadFromFile(ExtractFilePath(ParamStr(0))+'assets'+PathDelim+'agrinest-logo-official.png');
    ResultsLogo.Picture.LoadFromFile(ExtractFilePath(ParamStr(0))+'assets'+PathDelim+'agrinest-logo-official.png');
  end;
  BuildAboutDashboard;
  // All pages remain accessible via navigation; only the native tab strip is hidden.
  VisualShell:=TVisualShell.Create(Self);
  VisualShell.Build(PageControl1,StringGrid1,StringGrid2,@VisualNavClick);
  VisualShell.RegisterExternal(TabSheet1);
  VisualShell.RegisterExternal(TabSheet2);
  VisualShell.RegisterExternal(TabSheet3);
  VisualShell.RegisterExternal(TabSheet4);
  CreateVisualNavigation;
  GuideSelectionChange(GuideNavigation,False);
  // Remove the duplicated generic tab row; all seven pages remain accessible via real navigation.
  PageControl1.ShowTabs:=False; // Keep every internal page reachable.
  PageControl1.OnChange:=@VisualTabChanged;
  VisualTabChanged(PageControl1);
  StringGrid1.ShowHint:=True;
  StringGrid1.OnShowHint:=@GridShowHint;
end;

procedure TForm1.GridShowHint(Sender: TObject; HintInfo: PHintInfo);
var
  col: integer = -1;
  row: integer = -1;
  grid: TStringGrid absolute Sender;
begin
  grid.MouseToCell(HintInfo^.CursorPos.X, HintInfo^.CursorPos.Y, col, row);
  if col = 1 then HintInfo^.HintStr:=UIText('غلظت نهایی محلول (ppm)', 'Final solution concentration (ppm)');
  if col = 2 then HintInfo^.HintStr:=UIText('خطای کلی', 'Total error');
  if col = 3 then HintInfo^.HintStr:=UIText('خطای ابزار', 'Instrument error');
  if col = 4 then HintInfo^.HintStr:=UIText('سهم آب ورودی (ppm)', 'Source water contribution (ppm)');
  HintInfo^.HideTimeout:=5000; // long-lasting hint
end;


procedure TForm1.PageViewportResize(Sender: TObject);
var
  View: TScrollBox;
  Surface: TControl;
begin
  View := TScrollBox(Sender);
  if View.ControlCount = 0 then Exit;
  Surface := View.Controls[0];
  Surface.Left := Max(0, (View.ClientWidth - Surface.Width) div 2) - View.HorzScrollBar.Position;
  Surface.Top := Max(0, (View.ClientHeight - Surface.Height) div 2) - View.VertScrollBar.Position;
end;

procedure TForm1.MenuItem2Click(Sender: TObject);
begin

  StringGrid2.CopyToClipboard(true);
  StringGrid2.CopyToClipboard ;

end;

procedure TForm1.PageControl1Exit(Sender: TObject);
begin

end;

procedure TForm1.Panel6Click(Sender: TObject);
begin

end;

procedure TForm1.cleanresults;
var
  i: integer ;
begin

StringGrid1.Clean ;
StringGrid2.Clean ;
{
hb_ratios.Form14.StringGrid1.Clean;
hb_persubstance.Form9.StringGrid1.Clean;
hb_stockanalysis.Form8.StringGrid1.Clean;
}

for i := 1 to 16 do
(FindComponent('RLabel' + IntToStr(i)) as TLabel).Caption := '0' ;

end;

procedure TForm1.RadioButton10Change(Sender: TObject);
var
  i: integer ;
  molar_masses : array[0..15] of double ;
  equivalents :  array[0..15] of integer ;
  prev_value : double ;
begin

  Label29.Caption := UIText('غلظت (ppm)', 'Concentration (ppm)') ;
  Label32.Caption := '(ppm)' ;
  StringGrid1.Cells[1,0] := UIText('نتیجه (ppm)', 'Result (ppm)') ;
  hb_persubstance.Form9.StringGrid1.Cells[2, 0] := UIText('سهم (ppm)', 'Contribution (ppm)') ;
  hb_ratios.Form14.StringGrid1.Cells[1, 0] := UIText('نسبت (ppm: ppm)', 'Ratio (ppm: ppm)') ;

  getmolarmasses(molar_masses) ;
  getequivalents(equivalents) ;

  ///////

  if prev_conc = 'mol/L' then

  begin

  for i := 1 to 16 do

  begin

  prev_value := StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text)  ;

  (FindComponent('Edit' + IntToStr(i)) as TEdit).Text  := FloatToStrF(prev_value*molar_masses[i-1]*1000, ffGeneral, 4, 2)

  end ;

  end;

  /////

  if prev_conc = 'mmol/L' then

  begin

  for i := 1 to 16 do

  begin

  prev_value := StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text)  ;

  (FindComponent('Edit' + IntToStr(i)) as TEdit).Text  := FloatToStrF(prev_value*molar_masses[i-1], ffGeneral, 4, 2)

  end ;

  end;

   ///////

  if prev_conc = 'meq/L' then

  begin

  for i := 1 to 16 do

  begin

  prev_value := StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text)  ;

  (FindComponent('Edit' + IntToStr(i)) as TEdit).Text  := FloatToStrF(prev_value*molar_masses[i-1]/equivalents[i-1], ffGeneral, 4, 2)

  end ;


  end;

  prev_conc := 'ppm' ;
  cleanresults ;

end;

procedure TForm1.RadioButton11Change(Sender: TObject);
var
 i: integer ;
  molar_masses : array[0..15] of double ;
  equivalents :  array[0..15] of integer ;
  prev_value : double ;
begin

  Label29.Caption := UIText('غلظت (mol/L)', 'Concentration (mol/L)') ;
  Label32.Caption := '(mol/L)' ;
  StringGrid1.Cells[1,0] := UIText('نتیجه (mol/L)', 'Result (mol/L)') ;
  hb_persubstance.Form9.StringGrid1.Cells[2, 0] := UIText('سهم (mol/L)', 'Contribution (mol/L)') ;
  hb_ratios.Form14.StringGrid1.Cells[1, 0] := UIText('نسبت (mol/L: mol/L)', 'Ratio (mol/L: mol/L)') ;

  getmolarmasses(molar_masses) ;
  getequivalents(equivalents)  ;

   ///////

  if prev_conc = 'ppm' then

  begin

  for i := 1 to 16 do

  begin

  prev_value := StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text)  ;

  (FindComponent('Edit' + IntToStr(i)) as TEdit).Text  := FloatToStrF((prev_value/molar_masses[i-1])/1000, ffExponent, 4, 2)

  end ;

  end;

  /////

  if prev_conc = 'mmol/L' then

  begin

  for i := 1 to 16 do

  begin

  prev_value := StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text)  ;

  (FindComponent('Edit' + IntToStr(i)) as TEdit).Text  := FloatToStrF(prev_value/1000, ffExponent, 4, 2)

  end ;

  end;

   ///////

  if prev_conc = 'meq/L' then

  begin

  for i := 1 to 16 do

  begin

  prev_value := StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text)  ;

  (FindComponent('Edit' + IntToStr(i)) as TEdit).Text  := FloatToStrF(0.001*prev_value/equivalents[i-1], ffExponent, 4, 2)

  end ;


  end;

  prev_conc := 'mol/L' ;
  cleanresults ;

end;

procedure TForm1.RadioButton12Change(Sender: TObject);
var
   i: integer ;
  molar_masses : array[0..15] of double ;
  equivalents :  array[0..15] of integer ;
  prev_value : double ;
begin

  Label29.Caption := UIText('غلظت (mmol/L)', 'Concentration (mmol/L)') ;
  Label32.Caption := '(mmol/L)' ;
  StringGrid1.Cells[1,0] := UIText('نتیجه (mmol/L)', 'Result (mmol/L)') ;
  hb_persubstance.Form9.StringGrid1.Cells[2, 0] := UIText('سهم (mmol/L)', 'Contribution (mmol/L)') ;
  hb_ratios.Form14.StringGrid1.Cells[1, 0]  := UIText('نسبت (mmol/L: mmol/L)', 'Ratio (mmol/L: mmol/L)') ;

  getmolarmasses(molar_masses) ;
  getequivalents(equivalents) ;

   ///////

  if prev_conc = 'ppm' then

  begin

  for i := 1 to 16 do

  begin

  prev_value := StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text)  ;

  (FindComponent('Edit' + IntToStr(i)) as TEdit).Text  := FloatToStrF(prev_value/molar_masses[i-1], ffExponent, 4, 2)

  end ;

  end;

  /////

  if prev_conc = 'mol/L' then

  begin

  for i := 1 to 16 do

  begin

  prev_value := StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text)  ;

  (FindComponent('Edit' + IntToStr(i)) as TEdit).Text  := FloatToStrF(prev_value*1000, ffExponent, 4, 2)

  end ;

  end;

   ///////

  if prev_conc = 'meq/L' then

  begin

  for i := 1 to 16 do

  begin

  prev_value := StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text)  ;

  (FindComponent('Edit' + IntToStr(i)) as TEdit).Text  := FloatToStrF(prev_value/equivalents[i-1], ffExponent, 4, 2)

  end ;


  end;

  prev_conc := 'mmol/L' ;
  cleanresults ;

end;

procedure TForm1.RadioButton13Change(Sender: TObject);
var
   i: integer ;
  molar_masses : array[0..15] of double ;
  equivalents :  array[0..15] of integer ;
  prev_value : double ;
begin

  Label29.Caption := UIText('غلظت (meq/L)', 'Concentration (meq/L)') ;
  Label32.Caption := '(meq/L)' ;
  StringGrid1.Cells[1,0] := UIText('نتیجه (meq/L)', 'Result (meq/L)') ;
  hb_persubstance.Form9.StringGrid1.Cells[2, 0] := UIText('سهم (meq/L)', 'Contribution (meq/L)') ;
  hb_ratios.Form14.StringGrid1.Cells[1, 0] := UIText('نسبت (meq/L: meq/L)', 'Ratio (meq/L: meq/L)') ;

  getmolarmasses(molar_masses) ;
  getequivalents(equivalents)  ;

   ///////

  if prev_conc = 'ppm' then

  begin

  for i := 1 to 16 do

  begin

  prev_value := StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text)  ;

  (FindComponent('Edit' + IntToStr(i)) as TEdit).Text  := FloatToStrF(prev_value*equivalents[i-1]/molar_masses[i-1], ffExponent, 4, 2)

  end ;

  end;

  /////

  if prev_conc = 'mmol/L' then

  begin

  for i := 1 to 16 do

  begin

  prev_value := StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text)  ;

  (FindComponent('Edit' + IntToStr(i)) as TEdit).Text  := FloatToStrF(prev_value*equivalents[i-1], ffExponent, 4, 2)

  end ;

  end;

   ///////

  if prev_conc = 'mol/L' then

  begin

  for i := 1 to 16 do

  begin

  prev_value := StrtoFloat((FindComponent('Edit' + IntToStr(i)) as TEdit).Text)  ;

  (FindComponent('Edit' + IntToStr(i)) as TEdit).Text  := FloatToStrF(prev_value*equivalents[i-1]*1000, ffExponent, 4, 2)

  end ;


  end;

  prev_conc := 'meq/L' ;
  cleanresults ;

end;

procedure TForm1.RadioButton1Change(Sender: TObject);
begin
  cleanresults;
end;

procedure TForm1.RadioButton2Change(Sender: TObject);
begin
  cleanresults;
end;

procedure TForm1.RadioButton3Change(Sender: TObject);
begin
  cleanresults;
end;

procedure TForm1.RadioButton4Change(Sender: TObject);
var
  i: integer;
begin

  if RadioButton4.Checked then

  begin

    Button10.Caption := UIText('ذخیرهٔ وزن‌های محاسبه‌شده', 'Save calculated weights');
    Button10.Enabled   := False;
    Button12.Enabled   := False;

    for i := 1 to 16 do

    begin

      (FindComponent('Edit' + IntToStr(i)) as TEdit).Enabled := True;
      Panel2.Enabled := True;

    end;

  end;

  cleanresults;

end;

procedure TForm1.RadioButton5Change(Sender: TObject);
var
  i: integer;
begin

  if RadioButton5.Checked then

  begin

    Button10.Caption := UIText('انتقال غلظت‌های محاسبه‌شده به فرمول', 'Copy calculated concentrations to formula');
    Button10.Enabled := False;
    Button12.Enabled := False;

    for i := 1 to 16 do

    begin

      (FindComponent('Edit' + IntToStr(i)) as TEdit).Enabled := False;
      RadioButton7.Checked := True;
      Panel2.Enabled := False;

    end;

  end;

  cleanresults;

end;

procedure TForm1.RadioButton6Change(Sender: TObject);
begin

  Label17.Caption := UIText('حجم محلول مادر', 'Stock solution volume');
  Edit17.Enabled  := True;
  cleanresults;

end;

procedure TForm1.RadioButton7Change(Sender: TObject);
begin

  Label17.Caption := UIText('حجم', 'Volume');
  Edit17.Enabled  := False;
  cleanresults;

end;

procedure TForm1.RadioButton8Change(Sender: TObject);
begin

  StringGrid2.Cells[AMOUNT_IDX,0]  := UIText('جرم (g)', 'Mass (g)');
  hb_addweight.Form4.Label1.Caption := UIText('جرم مادهٔ مصرفی (g)', 'Material mass (g)');
  cleanresults;

end;

procedure TForm1.RadioButton9Change(Sender: TObject);
begin

  StringGrid2.Cells[AMOUNT_IDX,0]  := UIText('جرم (oz)', 'Mass (oz)');
  hb_addweight.Form4.Label1.Caption := UIText('جرم مادهٔ مصرفی (oz)', 'Material mass (oz)');
  cleanresults;

end;

procedure TForm1.StringGrid2DrawCell(Sender: TObject; aCol, aRow: Integer;
  aRect: TRect; aState: TGridDrawState);
begin

end;

procedure TForm1.StringGrid2EditButtonClick(Sender: TObject);
var
  i, j: integer;
begin

     i := StringGrid2.Row;
     j := StringGrid2.Col;

     if StringGrid2.Cells[SOURCE_IDX,i] <> '' then
     begin
         OpenURL(StringGrid2.Cells[SOURCE_IDX,i]);
     end;

end;

procedure TForm1.StringGrid2EditingDone(Sender: TObject);
begin
  weightFineTunning;
end;

procedure TForm1.TabSheet1ContextPopup(Sender: TObject; MousePos: TPoint;
  var Handled: Boolean);
begin

end;

procedure TForm1.ToggleBox1Change(Sender: TObject);
begin
  hb_datasetname.Form10.Visible := true;
end;





{$R *.lfm}

end.

