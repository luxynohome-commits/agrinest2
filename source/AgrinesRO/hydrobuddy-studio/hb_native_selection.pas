unit hb_native_selection;
{$mode objfpc}{$H+}
interface
procedure BuildNativeSelection(const MasterName, TemplateName, NamesName, OutputName: String);
implementation
uses Classes, SysUtils;
type
  TFieldSpec = record Name: String; Offset, Width: Integer; end;
  TTableSpec = record Data: TBytes; Count, Header, Width: Integer; Fields: array of TFieldSpec; end;
const CP850: array[128..255] of Word = (199,252,233,226,228,224,229,231,234,235,232,239,238,236,196,197,201,230,198,244,246,242,251,249,255,214,220,248,163,216,215,402,225,237,243,250,241,209,170,186,191,174,172,189,188,161,171,187,9617,9618,9619,9474,9508,193,194,192,169,9571,9553,9559,9565,162,165,9488,9492,9524,9516,9500,9472,9532,227,195,9562,9556,9577,9574,9568,9552,9580,164,240,208,202,203,200,305,205,206,207,9496,9484,9608,9604,166,204,9600,211,223,212,210,245,213,181,254,222,218,219,217,253,221,175,180,173,177,8215,190,182,167,247,184,176,168,183,185,179,178,9632,160);

function U16(const B:TBytes; P:Integer): Integer;
begin Result:=Integer(B[P]) or (Integer(B[P+1]) shl 8); end;
function U32(const B:TBytes; P:Integer): QWord;
begin Result:=QWord(B[P]) or (QWord(B[P+1]) shl 8) or (QWord(B[P+2]) shl 16) or (QWord(B[P+3]) shl 24); end;
function DecodeName(const B:TBytes; P,N:Integer): String;
var I:Integer; S:UnicodeString; C:Byte;
begin
  S:='';
  for I:=P to P+N-1 do begin
    C:=B[I]; if C<128 then S:=S+WideChar(C) else S:=S+WideChar(CP850[C]);
  end;
  Result:=Trim(UTF8Encode(S));
end;
procedure LoadTable(const FileName:String; out T:TTableSpec);
var F:TFileStream; P,I,O,N:Integer; C:QWord; S:String;
begin
  F:=TFileStream.Create(FileName,fmOpenRead or fmShareDenyWrite);
  try
    if (F.Size<69) or (F.Size>64*1024*1024) then raise Exception.Create('Invalid native DBF size');
    SetLength(T.Data,F.Size); F.ReadBuffer(T.Data[0],Length(T.Data));
  finally F.Free; end;
  if T.Data[0]<>4 then raise Exception.Create('Invalid dBASE VII table');
  C:=U32(T.Data,4); T.Header:=U16(T.Data,8); T.Width:=U16(T.Data,10);
  if (T.Header<69) or (T.Header>Length(T.Data)) or (T.Width<1) or
    (C>QWord((Length(T.Data)-T.Header) div T.Width)) then
    raise Exception.Create('Invalid native DBF record dimensions');
  T.Count:=Integer(C); P:=68; O:=1;
  SetLength(T.Fields,0);
  while P<T.Header-1 do begin
    if P+48>Length(T.Data) then raise Exception.Create('Invalid native DBF descriptor');
    S:=''; I:=0;
    while (I<32) and (T.Data[P+I]<>0) do begin S:=S+Char(T.Data[P+I]); Inc(I); end;
    N:=Length(T.Fields); SetLength(T.Fields,N+1);
    T.Fields[N].Name:=S; T.Fields[N].Offset:=O; T.Fields[N].Width:=T.Data[P+33];
    Inc(O,T.Fields[N].Width); Inc(P,48);
  end;
  if O<>T.Width then raise Exception.Create('Invalid DBF record width');
end;
function FindField(const T:TTableSpec; const Name:String):Integer;
var I:Integer;
begin
  for I:=0 to High(T.Fields) do if T.Fields[I].Name=Name then Exit(I);
  Result:=-1;
end;

procedure BuildNativeSelection(const MasterName, TemplateName, NamesName, OutputName: String);
var Master, Template:TTableSpec; Names, Index:TStringList; I,J,K,R,P,Ofs,NameField,Extra:Integer;
    B:TBytes; F:TFileStream; Name,ZeroText:String;
begin
  LoadTable(MasterName,Master); LoadTable(TemplateName,Template);
  Names:=TStringList.Create; Index:=TStringList.Create;
  try
    Names.CaseSensitive:=True; Index.CaseSensitive:=True;
    Index.Sorted:=True; Index.Duplicates:=dupError;
    Names.LoadFromFile(NamesName);
    if (Names.Count<1) or (Names.Count>200) then raise Exception.Create('Select unique native fertilizers');
    NameField:=FindField(Master,'NAME');
    if NameField<0 then raise Exception.Create('Missing native material identity field');
    for I:=0 to Master.Count-1 do begin
      P:=Master.Header+I*Master.Width;
      if Master.Data[P]<>32 then Continue;
      Name:=DecodeName(Master.Data,P+Master.Fields[NameField].Offset,Master.Fields[NameField].Width);
      Index.AddObject(Name,TObject(PtrInt(P)));
    end;
    Extra:=0;
    for I:=0 to High(Template.Fields) do begin
      J:=FindField(Master,Template.Fields[I].Name);
      if J<0 then begin
        if Template.Fields[I].Name<>'WEIGHT' then raise Exception.Create('Incompatible native DBF schemas');
        Inc(Extra);
      end else if Master.Fields[J].Width<>Template.Fields[I].Width then
        raise Exception.Create('Incompatible DBF width');
    end;
    if Extra<>1 then raise Exception.Create('Incompatible native DBF schemas');
    SetLength(B,Template.Header+Names.Count*Template.Width+1);
    Move(Template.Data[0],B[0],Template.Header);
    for I:=0 to 3 do B[4+I]:=Byte((LongWord(Names.Count) shr (8*I)) and 255);
    for I:=0 to Names.Count-1 do begin
      Name:=Names[I];
      if (Name='') or (Names.IndexOf(Name)<>I) then raise Exception.Create('Select unique native fertilizers');
      K:=Index.IndexOf(Name);
      if K<0 then raise Exception.Create('Unknown native fertilizer: '+Name);
      R:=PtrInt(Index.Objects[K]); P:=Template.Header+I*Template.Width; B[P]:=32;
      for J:=0 to High(Template.Fields) do begin
        Ofs:=P+Template.Fields[J].Offset;
        if Template.Fields[J].Name='WEIGHT' then begin
          ZeroText:='0.00000000';
          if Length(ZeroText)>Template.Fields[J].Width then raise Exception.Create('Incompatible DBF weight width');
          ZeroText:=StringOfChar(' ',Template.Fields[J].Width-Length(ZeroText))+ZeroText;
          Move(ZeroText[1],B[Ofs],Length(ZeroText));
        end else begin
          K:=FindField(Master,Template.Fields[J].Name);
          Move(Master.Data[R+Master.Fields[K].Offset],B[Ofs],Template.Fields[J].Width);
        end;
      end;
    end;
    B[High(B)]:=$1A;
    F:=TFileStream.Create(OutputName,fmCreate);
    try F.WriteBuffer(B[0],Length(B)); finally F.Free; end;
  finally Index.Free; Names.Free; end;
end;
end.
