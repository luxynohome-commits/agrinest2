unit agriness_i18n;
{$mode objfpc}{$H+}
{$codepage utf8}
interface
uses Classes, SysUtils, Forms, Controls, StdCtrls, TypInfo;
function IsPersianUI: Boolean;
function UILanguage: String;
function UIText(const FA, EN: String): String;
procedure SaveUILanguage(const Language: String);
procedure SetUILanguage(const NewLanguage: String);
function MaterialDisplayName(const OriginalName: String): String;
procedure LocalizeRunningForms;
implementation
uses IniFiles;
var
  Language: String = 'fa';
  MaterialDictionary: TStringList = nil;
  OriginalCaptions: TStringList = nil;

function LanguageSettingsFile: String;
begin
  // Dedicated UI settings, separate from HydroBuddy's scientific settings.ini.
  Result := GetAppConfigDir(False) + 'agriness-ui.ini';
end;

function IsPersianUI: Boolean;
begin Result := Language = 'fa'; end;
function UILanguage: String;
begin Result := Language; end;

function UIText(const FA, EN: String): String;
begin
  if IsPersianUI then Result:=FA else Result:=EN;
end;

procedure SaveUILanguage(const Language: String);
var Ini: TIniFile; Dir: String;
begin
  Dir := ExtractFileDir(LanguageSettingsFile);
  if not DirectoryExists(Dir) then ForceDirectories(Dir);
  Ini := TIniFile.Create(LanguageSettingsFile);
  try Ini.WriteString('Appearance', 'Language', Language);
  finally Ini.Free; end;
end;

procedure SetUILanguage(const NewLanguage: String);
begin
  if (NewLanguage <> 'fa') and (NewLanguage <> 'en') then Exit;
  Language := NewLanguage;
  SaveUILanguage(Language);
end;

procedure LoadLanguage;
var Ini: TIniFile;
begin
  Ini := TIniFile.Create(LanguageSettingsFile);
  try Language := LowerCase(Ini.ReadString('Appearance','Language','fa'));
  finally Ini.Free; end;
  if (Language <> 'fa') and (Language <> 'en') then Language := 'fa';
end;

procedure LoadMaterials;
var Fn: String;
begin
  if MaterialDictionary <> nil then Exit;
  MaterialDictionary := TStringList.Create;
  MaterialDictionary.NameValueSeparator := '=';
  MaterialDictionary.CaseSensitive := True; // database keys must match exactly
  Fn := ExtractFilePath(ParamStr(0)) + 'locales' + PathDelim + 'materials_fa.txt';
  if FileExists(Fn) then MaterialDictionary.LoadFromFile(Fn);
end;

function MaterialDisplayName(const OriginalName: String): String;
var i: Integer;
begin
  Result := OriginalName;
  if not IsPersianUI then Exit;
  LoadMaterials;
  i := MaterialDictionary.IndexOfName(OriginalName);
  if (i >= 0) and (Trim(MaterialDictionary.ValueFromIndex[i]) <> '') then
    Result := MaterialDictionary.ValueFromIndex[i];
end;

procedure LocalizeRunningForms;
var
  Captions: TStringList;
  Form: TCustomForm;
  Comp: TComponent;
  i,j,Idx: Integer;
  Key,FontFace,Fn: String;
  Prop: PPropInfo;
  procedure ApplyCaption(C: TComponent; const CaptionKey: String);
  begin
    // Only registered static captions belong to this catalog. Dynamic results
    // and unnamed controls are managed by their owning screen.
    if (C.Name = '') or (Captions.IndexOfName(CaptionKey) < 0) then Exit;
    Prop := GetPropInfo(C,'Caption');
    if Prop = nil then Exit;
    if OriginalCaptions.IndexOfName(CaptionKey) < 0 then
      OriginalCaptions.Add(CaptionKey+'='+GetStrProp(C,Prop));
    if IsPersianUI then begin
      Idx := OriginalCaptions.IndexOfName(CaptionKey);
      if Idx >= 0 then SetStrProp(C,Prop,OriginalCaptions.ValueFromIndex[Idx]);
    end else begin
      Idx := Captions.IndexOfName(CaptionKey);
      if Idx >= 0 then SetStrProp(C,Prop,Captions.ValueFromIndex[Idx]);
    end;
  end;
begin
  // Only application startup loads INI. Never override a live language choice.
  LoadMaterials;
  if OriginalCaptions=nil then begin
    OriginalCaptions:=TStringList.Create;
    OriginalCaptions.NameValueSeparator:='=';
  end;
  Captions:=TStringList.Create;
  try
    Captions.NameValueSeparator:='=';
    Fn:=ExtractFilePath(ParamStr(0))+'locales'+PathDelim+'en_captions.txt';
    if FileExists(Fn) then Captions.LoadFromFile(Fn);
    FontFace:='Segoe UI';
    if IsPersianUI then begin
      FontFace:='Tahoma';
      if Screen.Fonts.IndexOf('Vazirmatn')>=0 then FontFace:='Vazirmatn';
    end;
    for i:=0 to Screen.FormCount-1 do begin
      Form:=Screen.Forms[i];
      Form.Font.Name:=FontFace;
      ApplyCaption(Form,Form.Name+'.'+Form.Name);
      for j:=0 to Form.ComponentCount-1 do begin
        Comp:=Form.Components[j];
        Key:=Form.Name+'.'+Comp.Name;
        if Comp is TControl then begin
          TControl(Comp).Font.Name:=FontFace;
          if Comp is TLabel then begin
            TLabel(Comp).ParentBiDiMode:=False;
            if IsPersianUI then TLabel(Comp).BiDiMode:=bdRightToLeft
            else TLabel(Comp).BiDiMode:=bdLeftToRight;
          end;
        end;
        // Unnamed runtime controls own their captions; never share a blank key.
        if Comp.Name<>'' then ApplyCaption(Comp,Key);
      end;
    end;
  finally Captions.Free; end;
end;

initialization
  LoadLanguage;
finalization
  MaterialDictionary.Free;
  OriginalCaptions.Free;
end.
